// Checks the delivered symbol files against spec.json and against Xcode. Exits 1 on any miss.
//   bun check.mjs            templates, symbolsets, picture data, the menu bar and window evidence, Xcode's asset compiler
//   bun check.mjs --system   also draws the compiled symbols through AppKit: sizes against spec.json, edges, layers, and
//                            every measure against Apple's own symbols (match.mjs; add --all for all 27 variants)
import { paper } from "./geom.mjs";
import { WEIGHTS, SCALES, CAP } from "./params.mjs";
import { match, report } from "./match.mjs";
import { readFileSync, existsSync, mkdtempSync, mkdirSync, cpSync, writeFileSync, rmSync, readdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import { statSync, writeSync } from "node:fs";
// every line is written at once: the long, blocking steps below would otherwise leave lines unwritten when the output is a file
console.log = (...a) => writeSync(1, a.join(" ") + "\n");
import { join } from "node:path";
const here = import.meta.dir, root = join(here, "..");
/** A Swift tool of this folder, compiled once (optimised) into the system's temporary folder; returns its path. */
function tool(name) { const dir = join(tmpdir(), "cutling-symbol"), bin = join(dir, name), src = join(here, `${name}.swift`); mkdirSync(dir, { recursive: true });
  if (!existsSync(bin) || statSync(bin).mtimeMs < statSync(src).mtimeMs) { const c = spawnSync("swiftc", ["-O", src, "-o", bin], { encoding: "utf8" }); if (c.status) throw new Error(`${name}.swift did not compile: ${c.stderr}`); }
  return bin; }
const spec = JSON.parse(readFileSync(join(here, "spec.json"), "utf8"));
const FAMILY = Object.keys(spec.symbols);
let miss = 0, checked = 0, flatMax = 0, corners = 0;
const fail = (m) => { miss++; console.log("MISS  " + m); };
const near = (a, b, e = 0.02) => Math.abs(a - b) <= e;

for (const name of FAMILY) {
  const file = join(root, "templates", `${name}.svg`), svg = readFileSync(file, "utf8");
  const set = join(root, "Symbols", `${name}.symbolset`);
  if (readFileSync(join(set, `${name}.svg`), "utf8") !== svg) fail(`${name}: the symbolset's svg differs from templates/${name}.svg`);
  const c = JSON.parse(readFileSync(join(set, "Contents.json"), "utf8"));
  if (c.symbols?.[0]?.filename !== `${name}.svg`) fail(`${name}: Contents.json does not name ${name}.svg`);
  if (c.properties?.["symbol-rendering-intent"] !== "hierarchical") fail(`${name}: the symbolset does not ask for hierarchical rendering`);
  for (const lv of [`hierarchical-0:${spec.levels.backTag}`, `hierarchical-1:${spec.levels.middleTag}`, `hierarchical-2:${spec.levels.frontTag}`]) if (!svg.includes(lv)) fail(`${name}: layer annotation ${lv} missing`);
  if (svg.includes("tertiary") !== Object.values(spec.levels).includes("tertiary")) fail(`${name}: a layer is annotated tertiary, which spec.json's levels do not name`);
  for (const s of SCALES) for (const id of [`Baseline-${s}`, `Capline-${s}`]) if (!svg.includes(`id="${id}"`)) fail(`${name}: guide ${id} missing`);
  for (const s of SCALES) for (const w of WEIGHTS) {
    const key = `${w}-${s}`, want = spec.symbols[name][key]; checked++;
    const g = svg.match(new RegExp(`<g id="${key}" transform="matrix\\(1 0 0 1 ([\\d.]+) ([\\d.]+)\\)">([\\s\\S]*?)</g>`));
    if (!g) { fail(`${name} ${key}: variant missing from the template`); continue; }
    const ds = [...g[3].matchAll(/ d="([^"]+)"/g)].map((m) => m[1]);
    if (ds.length !== want.layers) fail(`${name} ${key}: ${ds.length} layers drawn, spec says ${want.layers}`);
    let b = null; for (const d of ds) { const p = new paper.CompoundPath({ pathData: d, insert: false }); b = b ? b.unite(p.bounds) : p.bounds.clone(); }
    if (!near(b.width, want.ink[0]) || !near(b.height, want.ink[1])) fail(`${name} ${key}: ink ${b.width.toFixed(3)} x ${b.height.toFixed(3)}, spec ${want.ink}`);
    if (!near(b.x, want.margin)) fail(`${name} ${key}: ink starts ${b.x.toFixed(3)} from the left margin, spec ${want.margin}`);
    if (!near(b.center.y, -CAP / 2)) fail(`${name} ${key}: ink centre ${b.center.y.toFixed(3)}, cap-height centre ${(-CAP / 2).toFixed(3)}`);
    // no edge of a tag lies along the ink box, where it would read as cut off: the ink within 0.5 units of each side spans little of it
    { const pts = []; for (const d of ds) { const q = new paper.CompoundPath({ pathData: d, insert: false }); for (const ch of (q.children.length ? q.children : [q])) { for (let o = 0; o <= ch.length; o += 0.5) pts.push(ch.getPointAt(o)); } }
      const lim = 0.14 * Math.max(b.width, b.height), span = (near, along) => { const v = pts.filter(near).map(along).sort((p, q) => p - q); let best = 0, s = 0; for (let i = 1; i <= v.length; i++) if (i === v.length || v[i] - v[i - 1] > 2) { best = Math.max(best, v[i - 1] - v[s]); s = i; } return best; };   // the longest unbroken run
      const sides = { left: span((q) => q.x - b.left < 0.5, (q) => q.y), right: span((q) => b.right - q.x < 0.5, (q) => q.y), top: span((q) => q.y - b.top < 0.5, (q) => q.x), bottom: span((q) => b.bottom - q.y < 0.5, (q) => q.x) };
      for (const [side, len] of Object.entries(sides)) { flatMax = Math.max(flatMax, len / Math.max(b.width, b.height)); if (len > lim) fail(`${name} ${key}: ${len.toFixed(1)} units of ink lie flat along the ${side} of the ink box (limit ${lim.toFixed(1)}): it reads as cut off`); } }
    // the front tag's four corners are Apple's card corner: each corner arc of its outline, read from the path, has the spec's radius
    if (!name.endsWith("badge.plus")) { const q = new paper.CompoundPath({ pathData: ds[2], insert: false }), outer = (q.children.length ? q.children : [q]).reduce((a, c) => (Math.abs(c.area) > Math.abs(a.area) ? c : a));
      const arcs = outer.curves.filter((cv) => !cv.isStraight()).map((cv) => { const A = cv.point1, B = cv.point2, ch = A.getDistance(B), sag = cv.getPointAtTime(0.5).getDistance(A.add(B).divide(2)); return ch * ch / (8 * sag) + sag / 2; });
      corners += arcs.length;
      if (arcs.length !== 4 || arcs.some((r) => Math.abs(r / want.tag.cornerRadius - 1) > 0.005)) fail(`${name} ${key}: the front tag's corners are ${arcs.map((r) => r.toFixed(2)).join(", ")}, spec ${want.tag.cornerRadius}`);
      if (Math.abs(want.tag.cornerRadius / want.stroke - want.tag.cornerPerStroke) > 0.002) fail(`${name} ${key}: corner over stroke is not ${want.tag.cornerPerStroke}`); }
    // every layer inside the margins and the canvas: ink starts at the left margin, ends at the right margin's inside, and the guides exist
    if (b.right > want.advance - want.margin + 0.02) fail(`${name} ${key}: ink runs past the right margin`);
    for (const side of ["left", "right"]) if (!svg.includes(`id="${side}-margin-${key}"`)) fail(`${name} ${key}: ${side} margin guide missing`);
    const lm = +svg.match(new RegExp(`id="left-margin-${key}"[^>]*x1="([\\d.]+)"`))[1], rm = +svg.match(new RegExp(`id="right-margin-${key}"[^>]*x1="([\\d.]+)"`))[1];
    if (!near(rm - lm, want.advance) || !near(lm, +g[1])) fail(`${name} ${key}: margins ${lm}..${rm}, spec advance ${want.advance}`);
  }
}
console.log(`templates: ${FAMILY.length} symbols, ${checked} variants checked against spec.json`);
console.log(`corners, drawn: ${corners} corner arcs of the front tag read from the paths, every one the spec's radius (Apple's card corner at that weight and scale)`);
console.log(`edges, drawn: every layer inside its margins; the longest flat run of ink along the ink box is ${(flatMax * 100).toFixed(0)}% of the box (limit 14%)`);

// every glyph the pictures name exists
{ const ctx = { window: {} }; for (const f of ["glyphs.js", "glyphs.shipped.js", "sf.js", "places.data.js"]) new Function("window", readFileSync(join(here, f), "utf8"))(ctx.window);
  const { GLYPHS, GLYPHS_SHIPPED, SF, PLACES } = ctx.window; let n = 0;
  const walk = (v) => { if (typeof v === "string") { if (v.startsWith("sf:")) { n++; if (!SF[v.slice(3)]) fail(`pictures: no Apple symbol tile ${v}`); } else if (v.startsWith("shipped:")) { n++; if (!Object.keys(GLYPHS_SHIPPED).some((k) => k.startsWith(v.slice(8) + "@"))) fail(`pictures: no shipped glyph ${v}`); } else if (/^(cutling|tag)[\w.]*$/.test(v)) { n++; if (!Object.keys(GLYPHS).some((k) => k.startsWith(v + "@"))) fail(`pictures: no glyph ${v}`); } } else if (v && typeof v === "object") Object.values(v).forEach(walk); };
  walk(PLACES);
  for (const g of [...PLACES.shortcuts.tiles.map((t) => t[1]), ...Object.values(PLACES.shortcuts.after)]) { n++; if (!SF[g]) fail(`pictures: no Apple symbol tile ${g}`); }
  console.log(`pictures: ${n} glyph names resolved`);
  // every size a picture draws a glyph at comes from places.data.js: no glyph call in places.js carries a number of its own
  const js = readFileSync(join(here, "places.js"), "utf8").split("\n").filter((l) => !/^\s*(\/\/|\*|function |const (ours|sf|any) )/.test(l)).join("\n");
  const calls = [...js.matchAll(/\b(ours|sf|any)\(([^()]*(?:\([^()]*\)[^()]*)*)\)/g)]; let lits = 0;
  for (const c of calls) { const size = c[2].split(",")[1] ?? ""; if (/(^|[^\w.$\]])\d/.test(size)) { lits++; fail(`pictures: a size written in the drawing code, not in places.data.js: ${c[0].slice(0, 70)}`); } }
  console.log(`pictures: ${calls.length} glyph calls in places.js, ${lits} with a size not from places.data.js`); }

// the finished pictures, not the symbol files: (1) structure, recorded when each picture was rendered: no glyph sits in a box that can cut it;
// (2) pixels of the finished PNG: no glyph has ink on the rim of its own box (picture-proof.swift)
{ const { homedir } = await import("node:os"); const pics = join(homedir(), "Downloads/Claude/cutling-symbol/v4"); let n = 0, glyphs = 0;
  for (const f of existsSync(join(here, "out")) ? readdirSync(join(here, "out")).filter((f) => f.endsWith(".glyphs.json")).sort() : []) { const name = f.replace(".glyphs.json", ""), png = join(pics, name + ".png"); if (!existsSync(png)) { fail(`pictures: ${png} is missing`); continue; }
    const clip = JSON.parse(readFileSync(join(here, "out", name + ".clip.json"), "utf8")); for (const [i, why] of clip) fail(`pictures ${name}: glyph ${i} ${why}`);
    const count = JSON.parse(readFileSync(join(here, "out", f), "utf8")).length; glyphs += count; if (!count) { n++; continue; }
    const r = spawnSync(tool("picture-proof"), [png, join(here, "out", f)], { encoding: "utf8" }); n++;
    for (const l of r.stdout.split("\n")) { if (l.startsWith("CUT")) fail(`pictures ${name}: ${l}`); else if (/glyphs, \d+ with ink/.test(l)) console.log("pictures " + l); }
    if (!/glyphs, \d+ with ink/.test(r.stdout)) fail(`pictures: ${f} could not be checked`); }
  if (!n) fail("pictures: none rendered yet (bun pictures.mjs)"); else console.log(`pictures: ${glyphs} glyphs in ${n} pictures, none in a box that can cut it (clipping ancestor, see-through layer, tight viewport)`); }

// what the app ships is this folder's: the symbolsets in the asset catalogs and the action icon are byte for byte the ones here
{ const repo = join(root, "..", "..", ".."), same = (a, b) => existsSync(a) && existsSync(b) && readFileSync(a).equals(readFileSync(b)); let n = 0;
  for (const [name, cat] of [["cutling", "Cutling/Assets.xcassets"], ["cutling.fill", "Cutling/Assets.xcassets"], ["cutling.badge.plus", "CutlingWidgets/Assets.xcassets"], ["cutling.badge.plus", "CutlingKeyboard/Assets.xcassets"]]) for (const f of [`${name}.svg`, "Contents.json"]) { n++; if (!same(join(root, "Symbols", `${name}.symbolset`, f), join(repo, cat, `${name}.symbolset`, f))) fail(`catalogs: ${cat}/${name}.symbolset/${f} is not Symbols/${name}.symbolset/${f}`); }
  n++; if (!same(join(root, "action-icon", "AppIcon.png"), join(repo, "CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png"))) fail("catalogs: the action extension's AppIcon.png is not action-icon/AppIcon.png");
  // the action icon is the outline at Regular drawn from the template now in Symbols/ (its svg is written by build.mjs; the png is that svg at 1024)
  console.log(`catalogs: ${n} shipped files (three symbolsets, the action icon) are byte for byte this folder's`); }

// the action extension's icon: black ink on clear, its longest side 800 px of 1024, centred, with clear room on every side
{ const { loadPng } = await import("./bar.mjs"); const c = loadPng(join(root, "action-icon", "AppIcon.png")); let x0 = c.W, x1 = -1, y0 = c.H, y1 = -1, coloured = 0;
  for (let y = 0; y < c.H; y++) for (let x = 0; x < c.W; x++) { const i = (y * c.W + x) * 4; if (c.d[i + 3] > 127) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; if (c.d[i] + c.d[i + 1] + c.d[i + 2] > 24) coloured++; } }
  const w = x1 - x0 + 1, h = y1 - y0 + 1, clear = [x0, y0, c.W - 1 - x1, c.H - 1 - y1];
  if (c.W !== 1024 || c.H !== 1024) fail(`action icon: ${c.W} x ${c.H} px, not 1024`);
  if (Math.abs(Math.max(w, h) - 800) > 2) fail(`action icon: its ink's longest side is ${Math.max(w, h)} px, not 800`);
  if (Math.min(...clear) < 100 || Math.abs(clear[0] - clear[2]) > 2 || Math.abs(clear[1] - clear[3]) > 2) fail(`action icon: clear room left ${clear[0]}, top ${clear[1]}, right ${clear[2]}, bottom ${clear[3]} px: not centred, or under 100`);
  if (coloured) fail(`action icon: ${coloured} inked pixels are not black`);
  console.log(`action icon: 1024 px, black on clear, ink ${w} by ${h} px, clear room ${clear.join(", ")} px (left, top, right, bottom)`); }

// the menu bar evidence (bar.data.js, from bar-shoot.mjs) and the window evidence (win.data.js, from window-shoot.mjs)
{ const ctx = { window: {} }; for (const f of ["places.data.js", "bar.data.js", "win.data.js"]) { if (!existsSync(join(here, f))) { fail(`${f} is missing (bun bar-shoot.mjs, bun window-shoot.mjs)`); continue; } new Function("window", readFileSync(join(here, f), "utf8"))(ctx.window); }
  const { PLACES, BAR, WIN } = ctx.window;
  if (BAR) { const M = PLACES.menuBar, N = BAR.cutling.new, find = (s) => BAR.neighbours.find((g) => g.name.startsWith(s)), inp = find("Input source"), tag = BAR.cutling.ruler;
    if (BAR.system.pointSize !== M.pointSize || BAR.system.weight !== M.weight) fail(`menu bar: the bar draws its own glyphs at ${BAR.system.pointSize} pt ${BAR.system.weight}, places.data.js sets Cutling's at ${M.pointSize} pt ${M.weight}`);
    if (BAR.system.meanDifference > 0.02) fail(`menu bar: Control Centre is not Apple's ${BAR.system.symbol} at ${BAR.system.pointSize} pt ${BAR.system.weight} (mean pixel difference ${BAR.system.meanDifference})`);
    const dH = Math.abs(N.box[1] - inp.box[1]), dW = Math.abs(N.box[0] - tag.box[0]), dD = Math.hypot(...N.box) / Math.hypot(...tag.box) - 1;
    if (dH > 1) fail(`menu bar: the glyph is ${N.box[1]} pt tall, the input source frame ${inp.box[1]}`);
    if (dW > 1) fail(`menu bar: the glyph is ${N.box[0]} pt wide, Apple's tag at the bar's size ${tag.box[0]}`);
    if (Math.abs(dD) > 0.02) fail(`menu bar: the glyph's ink-box diagonal is ${(dD * 100).toFixed(1)}% off Apple's tag at the bar's size`);
    if (N.top < inp.top - 0.5 || N.bottom > inp.bottom + 0.5) fail(`menu bar: the glyph runs from ${N.top} to ${N.bottom} pt, outside the rows the input source frame takes (${inp.top} to ${inp.bottom})`);
    const lv = N.levels.map((l) => l[0]); if (lv.length !== 2 || Math.abs(lv[1] - 0.5) > 0.03) fail(`menu bar: the live glyph's levels are ${lv.join(" / ")}, not 1.00 / 0.50`);
    for (const f of Object.values(BAR.strips)) if (!existsSync(join(here, f.file))) fail(`menu bar: ${f.file} is missing`);
    console.log(`menu bar, this Mac's (captured ${BAR.when}): the bar draws its Control Centre glyph at ${BAR.system.pointSize} pt ${BAR.system.weight} (Apple's ${BAR.system.symbol} at that size, mean pixel difference ${BAR.system.meanDifference}); the new glyph live in it is ${N.box[0].toFixed(2)} x ${N.box[1].toFixed(2)} pt, ${dH.toFixed(2)} pt from the input source frame's height, ${dW.toFixed(2)} pt from the width of Apple's tag at that size, diagonal ${(dD * 100).toFixed(1)}%, levels ${lv.map((v) => v.toFixed(2)).join(" / ")}`); }
  if (WIN) { let least = 9; for (const [where, T] of [["welcome", WIN.welcome], ["hint", WIN.hint]]) for (const [theme, v] of Object.entries(T)) { least = Math.min(least, ...v.clear); if (Math.min(...v.clear) < 1) fail(`${where}, ${theme}: the glyph is ${Math.min(...v.clear)} pt from its frame's edge`); if (!existsSync(join(here, v.after))) fail(`${v.after} is missing`); }
    const w = WIN.welcome.light, tray = w.neighbours[1]; if (Math.abs(w.glyph[3] - tray.captured[1]) > 1) fail(`welcome: the glyph is ${w.glyph[3]} pt tall, Apple's ${tray.name} below it ${tray.captured[1]}`);
    console.log(`windows: in the real welcome row the glyph is ${w.glyph[2]} x ${w.glyph[3]} pt beside Apple's ${w.neighbours.map((n) => `${n.name} (${n.captured.join(" x ")})`).join(" and ")}; in the hint tile ${WIN.hint.light.glyph[2]} x ${WIN.hint.light.glyph[3]} pt; least clear room to a frame ${least} pt`); } }

// Xcode's asset compiler accepts the symbolsets
const tmp = mkdtempSync(join(tmpdir(), "cutling-symbol-"));
try {
  mkdirSync(join(tmp, "T.xcassets")); mkdirSync(join(tmp, "out"));
  writeFileSync(join(tmp, "T.xcassets", "Contents.json"), `{"info":{"author":"xcode","version":1}}`);
  for (const d of readdirSync(join(root, "Symbols")).filter((d) => d.endsWith(".symbolset"))) cpSync(join(root, "Symbols", d), join(tmp, "T.xcassets", d), { recursive: true });
  for (const platform of ["macosx", "iphoneos"]) {
    const r = spawnSync("xcrun", ["actool", "--compile", join(tmp, "out"), "--platform", platform, "--minimum-deployment-target", platform === "macosx" ? "14.0" : "17.0", "--output-format", "human-readable-text", "--warnings", "--errors", "--notices", join(tmp, "T.xcassets")], { encoding: "utf8" });
    const said = (r.stdout + r.stderr).split("\n").filter((l) => /warning|error|notice/i.test(l));
    if (r.status !== 0 || said.length || !existsSync(join(tmp, "out", "Assets.car"))) fail(`actool ${platform}: ${said.join(" | ") || "exit " + r.status}`);
    else console.log(`actool ${platform}: compiled, 0 warnings, 0 errors`);
  }
  if (process.argv.includes("--system")) {
    spawnSync("xcrun", ["actool", "--compile", join(tmp, "out"), "--platform", "macosx", "--minimum-deployment-target", "14.0", join(tmp, "T.xcassets")]);
    mkdirSync(join(here, "out", "sys"), { recursive: true });
    const r = spawnSync(tool("system-render"), [join(tmp, "out", "Assets.car"), join(here, "out", "sys")], { encoding: "utf8" });
    let name = "", n = 0;
    for (const line of r.stdout.split("\n")) {
      const h = line.match(/^(\S+) template: (\w+)/); if (h) { name = h[1]; if (h[2] !== "true") fail(`${name}: AppKit does not load it as a template image`); continue; }
      if (/MISSING/.test(line)) fail(`AppKit: ${line.trim()}`);
      const m = line.match(/units (\w+) (\w) ink ([\d.]+)x([\d.]+)/); if (!m) continue; n++;
      const want = spec.symbols[name][`${m[1]}-${m[2]}`].ink;
      if (Math.abs(+m[3] - want[0]) > 0.4 || Math.abs(+m[4] - want[1]) > 0.4) fail(`${name} ${m[1]}-${m[2]}: AppKit draws ${m[3]} x ${m[4]}, spec ${want}`);
    }
    // no render is cut by its canvas: AppKit, 12 to 16, 22, 25 and 400 pt, every weight and scale, monochrome and hierarchical
    const ep = spawnSync(tool("edge-proof"), [join(tmp, "out", "Assets.car")], { encoding: "utf8", maxBuffer: 1 << 26 });
    const cuts = ep.stdout.split("\n").filter((l) => l.startsWith("CUT")), sum = ep.stdout.split("\n").find((l) => l.startsWith("edges:"));
    for (const l of cuts.slice(0, 8)) fail(`AppKit ${l}`);
    if (cuts.length > 8) fail(`AppKit: ${cuts.length - 8} more renders cut`);
    if (!sum) fail("AppKit edges: nothing was drawn"); else console.log(`AppKit ${sum}`);
    // the layers as AppKit draws them: three opacity levels by default (the asset's intent) and at 13 to 16 pt, one when monochrome is asked for
    const hp = spawnSync(tool("hier-proof"), [join(tmp, "out", "Assets.car"), join(here, "out")], { encoding: "utf8" });
    const LV = [...new Set([spec.levels.frontTag, spec.levels.middleTag, spec.levels.backTag])].map((l) => spec.measuredFromApple.levelOpacity[l].toFixed(2)).join(" / ");
    const hl = hp.stdout.split("\n").filter((l) => /default:|pt: image/.test(l)); let hn = 0;
    for (const l of hl) { hn++;
      const d = l.match(/default: ([\d. \/]+) \| preferringHierarchical: ([\d. \/]+) \| preferringMonochrome: ([\d. \/]+)/);
      if (d) { if (d[1].trim() !== LV || d[2].trim() !== d[1].trim() || d[3].trim() !== "1.00") fail(`AppKit layers: ${l.trim()}`); }
      else if (!l.trim().endsWith(`levels at 2x: ${LV}`)) fail(`AppKit layers: ${l.trim()}`); }
    if (hn !== FAMILY.length + 4) fail(`AppKit layers: ${hn} lines read, expected ${FAMILY.length + 4}`); else console.log(`AppKit layers: ${FAMILY.length} symbols draw ${LV} by default and 1.00 in monochrome; cutling.fill keeps both levels at 13, 14, 15 and 16 pt`);
    if (!n) fail("AppKit: nothing was drawn"); else console.log(`AppKit: ${n} weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys`);
    // every measure of the compiled symbol against Apple's own symbols, drawn and measured the same way
    { const all = process.argv.includes("--all"), R = match(join(tmp, "out", "Assets.car"), all ? SCALES : ["M"]), lines = []; const r = report(R, (l) => lines.push(l));
      for (const l of lines.filter((l) => l.startsWith("MISS"))) fail(`against Apple: ${l.slice(6)}`);
      console.log(`AppKit, ${r.summary}${all ? "" : " (medium scale; --all measures the three scales)"}`); console.log(`AppKit ${lines.find((l) => l.startsWith("levels:"))}`); }
  }
} finally { rmSync(tmp, { recursive: true, force: true }); }
console.log(miss ? `${miss} MISSES` : "all checks pass");
process.exit(miss ? 1 : 0);
