// Checks the delivered symbol files against spec.json and against Xcode. Exits 1 on any miss.
//   bun check.mjs            templates, symbolsets, picture data, Xcode's asset compiler
//   bun check.mjs --system   also draws the compiled symbols through AppKit and compares their size with spec.json
import { paper } from "./geom.mjs";
import { WEIGHTS, SCALES, CAP } from "./params.mjs";
import { readFileSync, existsSync, mkdtempSync, mkdirSync, cpSync, writeFileSync, rmSync, readdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join } from "node:path";
const here = import.meta.dir, root = join(here, "..");
const spec = JSON.parse(readFileSync(join(here, "spec.json"), "utf8"));
const FAMILY = Object.keys(spec.symbols);
let miss = 0, checked = 0;
const fail = (m) => { miss++; console.log("MISS  " + m); };
const near = (a, b, e = 0.02) => Math.abs(a - b) <= e;

for (const name of FAMILY) {
  const file = join(root, "templates", `${name}.svg`), svg = readFileSync(file, "utf8");
  const set = join(root, "Symbols", `${name}.symbolset`);
  if (readFileSync(join(set, `${name}.svg`), "utf8") !== svg) fail(`${name}: the symbolset's svg differs from templates/${name}.svg`);
  const c = JSON.parse(readFileSync(join(set, "Contents.json"), "utf8"));
  if (c.symbols?.[0]?.filename !== `${name}.svg`) fail(`${name}: Contents.json does not name ${name}.svg`);
  if (c.properties?.["symbol-rendering-intent"] !== "hierarchical") fail(`${name}: the symbolset does not ask for hierarchical rendering`);
  for (const lv of ["hierarchical-0:tertiary", "hierarchical-1:secondary", "hierarchical-2:primary"]) if (!svg.includes(lv)) fail(`${name}: layer annotation ${lv} missing`);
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
    for (const side of ["left", "right"]) if (!svg.includes(`id="${side}-margin-${key}"`)) fail(`${name} ${key}: ${side} margin guide missing`);
    const lm = +svg.match(new RegExp(`id="left-margin-${key}"[^>]*x1="([\\d.]+)"`))[1], rm = +svg.match(new RegExp(`id="right-margin-${key}"[^>]*x1="([\\d.]+)"`))[1];
    if (!near(rm - lm, want.advance) || !near(lm, +g[1])) fail(`${name} ${key}: margins ${lm}..${rm}, spec advance ${want.advance}`);
  }
}
console.log(`templates: ${FAMILY.length} symbols, ${checked} variants checked against spec.json`);

// every glyph the pictures name exists
{ const ctx = { window: {} }; for (const f of ["glyphs.js", "sf.js", "places.data.js"]) new Function("window", readFileSync(join(here, f), "utf8"))(ctx.window);
  const { GLYPHS, SF, PLACES } = ctx.window; let n = 0;
  const walk = (v) => { if (typeof v === "string") { if (v.startsWith("sf:")) { n++; if (!SF[v.slice(3)]) fail(`pictures: no Apple symbol tile ${v}`); } else if (/^(cutling|tag)[\w.]*$/.test(v)) { n++; if (!Object.keys(GLYPHS).some((k) => k.startsWith(v + "@"))) fail(`pictures: no glyph ${v}`); } } else if (v && typeof v === "object") Object.values(v).forEach(walk); };
  walk(PLACES);
  for (const g of [...PLACES.shortcuts.tiles.map((t) => t[1]), ...Object.values(PLACES.shortcuts.after)]) { n++; if (!SF[g]) fail(`pictures: no Apple symbol tile ${g}`); }
  console.log(`pictures: ${n} glyph names resolved`);
  // every size a picture draws a glyph at comes from places.data.js: no glyph call in places.js carries a number of its own
  const js = readFileSync(join(here, "places.js"), "utf8").split("\n").filter((l) => !/^\s*(\/\/|\*|function |const (ours|sf|any) )/.test(l)).join("\n");
  const calls = [...js.matchAll(/\b(ours|sf|any)\(([^()]*(?:\([^()]*\)[^()]*)*)\)/g)]; let lits = 0;
  for (const c of calls) { const size = c[2].split(",")[1] ?? ""; if (/(^|[^\w.$\]])\d/.test(size)) { lits++; fail(`pictures: a size written in the drawing code, not in places.data.js: ${c[0].slice(0, 70)}`); } }
  console.log(`pictures: ${calls.length} glyph calls in places.js, ${lits} with a size not from places.data.js`); }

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
    const r = spawnSync("swift", [join(here, "system-render.swift"), join(tmp, "out", "Assets.car"), join(here, "out", "sys")], { encoding: "utf8" });
    let name = "", n = 0;
    for (const line of r.stdout.split("\n")) {
      const h = line.match(/^(\S+) template: (\w+)/); if (h) { name = h[1]; if (h[2] !== "true") fail(`${name}: AppKit does not load it as a template image`); continue; }
      if (/MISSING/.test(line)) fail(`AppKit: ${line.trim()}`);
      const m = line.match(/units (\w+) (\w) ink ([\d.]+)x([\d.]+)/); if (!m) continue; n++;
      const want = spec.symbols[name][`${m[1]}-${m[2]}`].ink;
      if (Math.abs(+m[3] - want[0]) > 0.4 || Math.abs(+m[4] - want[1]) > 0.4) fail(`${name} ${m[1]}-${m[2]}: AppKit draws ${m[3]} x ${m[4]}, spec ${want}`);
    }
    // the layers as AppKit draws them: three opacity levels by default (the asset's intent) and at 13 to 16 pt, one when monochrome is asked for
    const hp = spawnSync("swift", [join(here, "hier-proof.swift"), join(tmp, "out", "Assets.car"), join(here, "real")], { encoding: "utf8" });
    const hl = hp.stdout.split("\n").filter((l) => /default:|pt: image/.test(l)); let hn = 0;
    for (const l of hl) { hn++;
      const d = l.match(/default: ([\d. \/]+) \| preferringHierarchical: ([\d. \/]+) \| preferringMonochrome: ([\d. \/]+)/);
      if (d) { if (d[1].trim() !== "1.00 / 0.50 / 0.30" || d[2].trim() !== d[1].trim() || d[3].trim() !== "1.00") fail(`AppKit layers: ${l.trim()}`); }
      else if (!/levels at 2x: 1\.00 \/ 0\.50 \/ 0\.30/.test(l)) fail(`AppKit layers: ${l.trim()}`); }
    if (hn !== FAMILY.length + 4) fail(`AppKit layers: ${hn} lines read, expected ${FAMILY.length + 4}`); else console.log(`AppKit layers: ${FAMILY.length} symbols draw 1.00 / 0.50 / 0.30 by default and 1.00 in monochrome; cutling.fill keeps all three levels at 13, 14, 15 and 16 pt`);
    if (!n) fail("AppKit: nothing was drawn"); else console.log(`AppKit: ${n} weight and scale renders match spec.json within 0.4 units (drawn at 400 pt); hierarchical and 13 pt renders written to src/out/sys`);
  }
} finally { rmSync(tmp, { recursive: true, force: true }); }
console.log(miss ? `${miss} MISSES` : "all checks pass");
process.exit(miss ? 1 : 0);
