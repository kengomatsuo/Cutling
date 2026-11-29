// Takes the menu bar evidence: this Mac's real bar as it is, then with the new symbol put in it as a live status item
// (bar-live.swift: AppKit's own status bar button, the image and configuration MenuBarPopover.swift uses), measures
// every glyph in the captures, and writes the strips the pictures show and bar.data.js with every number.
//   bun bar-shoot.mjs            shoots and measures (adds status items to the bar for about two seconds, four times)
//   bun bar-shoot.mjs --again    measures the captures already in real/ again, without touching the bar
// Which run of ink is which glyph is found by drawing the candidates through AppKit at 2 pixels per point and comparing
// pixels: Control Centre is the run that is Apple's switch.2 at some point size and weight (that match is how the
// bar's own size and weight are known); today's Cutling is the run that is the shipped cutling.fill at 13 pt Medium.
import { loadPng, writePng, crop, findGlyphs, cutGlyph, measureGlyph, paintOut, drawGlyph, inkColour, redraw, clone, removeColumns, PX } from "./bar.mjs";
import { render } from "./fit.mjs";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, cpSync, existsSync, statSync, rmSync, readdirSync } from "node:fs";
import { tmpdir, homedir } from "node:os";
import { join } from "node:path";
const here = import.meta.dir, root = join(here, ".."), repo = join(root, "..", "..", ".."), real = join(here, "real");
const sh = (cmd, args, opt = {}) => { const r = spawnSync(cmd, args, { encoding: "utf8", ...opt }); if (r.status) throw new Error(`${cmd} ${args.join(" ")}\n${r.stderr}`); return r.stdout; };
const SHIPPED = "2b23780b8";                              // the commit whose symbol the app was running when the captures were taken
const tmp = mkdtempSync(join(tmpdir(), "cutling-bar-"));
const compile = (name, sets) => { const cat = join(tmp, name + ".xcassets"), out = join(tmp, name); mkdirSync(cat); mkdirSync(out); writeFileSync(join(cat, "Contents.json"), `{"info":{"author":"xcode","version":1}}`); sets(cat);
  sh("xcrun", ["actool", "--compile", out, "--platform", "macosx", "--minimum-deployment-target", "14.0", cat]); return join(out, "Assets.car"); };
// the new symbol (this folder's Symbols/) and the one the app ships today (commit SHIPPED)
const carNew = compile("new", (cat) => { for (const d of readdirSync(join(root, "Symbols")).filter((d) => d.endsWith(".symbolset"))) cpSync(join(root, "Symbols", d), join(cat, d), { recursive: true }); });
const carHead = compile("head", (cat) => { const d = join(cat, "cutling.fill.symbolset"); mkdirSync(d); for (const f of ["Contents.json", "cutling.fill.svg"]) writeFileSync(join(d, f), sh("git", ["-C", repo, "show", `${SHIPPED}:Cutling/Assets.xcassets/cutling.fill.symbolset/${f}`], { maxBuffer: 1 << 26 })); });

const CAP = { x: 860, w: 610 };                       // the status-item end of the bar, in points from the screen's left
const live = join(tmpdir(), "cutling-symbol", "bar-live");
if (!process.argv.includes("--again")) {
  mkdirSync(join(tmpdir(), "cutling-symbol"), { recursive: true });
  if (!existsSync(live) || statSync(live).mtimeMs < statSync(join(here, "bar-live.swift")).mtimeMs) sh("swiftc", ["-O", join(here, "bar-live.swift"), "-o", live]);
  mkdirSync(real, { recursive: true });
  const shoot = (car, file, ...items) => sh(live, [car, join(real, file), String(CAP.x), String(CAP.w), ...items]);
  shoot("-", "shot-today.png");
  shoot(carNew, "shot-new14.png", "car:cutling.fill:14:medium:hier");
  shoot(carNew, "shot-new13.png", "car:cutling.fill:13:medium:hier");
  shoot(carHead, "shot-shipped13.png", "car:cutling.fill:13:medium:hier");
  shoot("-", "shot-rulers.png", "sys:tag.fill:14:medium:plain", "sys:switch.2:14:medium:plain", "sys:switch.2:0:medium:plain");
}

// what AppKit draws, at 2 pixels per point, to tell the runs apart
const R = {}; const want = [["cc14", "sys", "switch.2", 14, "Medium", "mono"], ["tag14", "sys", "tag.fill", 14, "Medium", "mono"], ["cc13", "sys", "switch.2", 13, "Medium", "mono"]];
for (const pt of [12, 13, 13.5, 14, 14.5, 15, 16]) for (const w of ["Regular", "Medium", "Semibold"]) want.push([`cc_${pt}_${w}`, "sys", "switch.2", pt, w, "mono"]);
for (const m of render(want.map(([id, src, name, pt, weight, mode]) => ({ id, src, name, pt, weight, mode, inPoints: true })))) R[m.id] = m;
for (const m of render([{ id: "new14", src: "car", name: "cutling.fill", pt: 14, weight: "Medium", mode: "hier", inPoints: true }, { id: "new13", src: "car", name: "cutling.fill", pt: 13, weight: "Medium", mode: "hier", inPoints: true }], carNew)) R[m.id] = m;
for (const m of render([{ id: "head13", src: "car", name: "cutling.fill", pt: 13, weight: "Medium", mode: "hier", inPoints: true }], carHead)) R[m.id] = m;
/** Mean difference between a cut glyph and an AppKit render, both set on their ink boxes; null when the boxes differ by more than a pixel. */
function differs(g, m) { const full = measureGlyph(g).full, th = 0.25; let gx0 = g.w, gx1 = -1, gy0 = g.h, gy1 = -1, rx0 = m.w, rx1 = -1, ry0 = m.h, ry1 = -1;
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) if (g.cov[y * g.w + x] > th * full) { gx0 = Math.min(gx0, x); gx1 = Math.max(gx1, x); gy0 = Math.min(gy0, y); gy1 = Math.max(gy1, y); }
  for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) if (m.a[y * m.w + x] > th * 255) { rx0 = Math.min(rx0, x); rx1 = Math.max(rx1, x); ry0 = Math.min(ry0, y); ry1 = Math.max(ry1, y); }
  if (Math.abs((gx1 - gx0) - (rx1 - rx0)) > 1 || Math.abs((gy1 - gy0) - (ry1 - ry0)) > 1) return null;
  let d = 0, n = 0, worst = 0; for (let y = -1; y <= ry1 - ry0 + 1; y++) for (let x = -1; x <= rx1 - rx0 + 1; x++) { const X = gx0 + x, Y = gy0 + y, U = rx0 + x, V = ry0 + y;
      const a = (X >= 0 && Y >= 0 && X < g.w && Y < g.h) ? g.cov[Y * g.w + X] / full : 0, b = (U >= 0 && V >= 0 && U < m.w && V < m.h) ? m.a[V * m.w + U] / 255 : 0; d += Math.abs(a - b); worst = Math.max(worst, Math.abs(a - b)); n++; }
  return { mean: d / n, worst }; }
const is = (g, id, tol = 0.035) => { const d = differs(g, R[id]); return d && d.mean < tol ? d : null; };

const scan = (c) => { const f = findGlyphs(c), cut = f.runs.map((r) => cutGlyph(c, r, f.ink)); return { c, f, cut, runs: f.runs }; };
const read = (file) => scan(loadPng(join(real, file)));
let T = read("shot-today.png"); const N = read("shot-new14.png"), N13 = read("shot-new13.png"), H13 = read("shot-shipped13.png"), RU = read("shot-rulers.png");
// today's bar: other sessions' test runs can leave more than one Cutling in it; the strip keeps the one nearest the input source
const isToday = (g) => !!is(g, "head13", 0.05);
const inBar = T.cut.filter(isToday).length;
for (let n = inBar; n > 1; n--) { const i = T.cut.findIndex(isToday), cx = Math.round((T.cut[i].x0 + T.cut[i].x1 + 1) / 2); T = scan(removeColumns(T.c, cx - 17 * PX, cx + 17 * PX - 1)); }      // a status item with an 18 pt image is 34 pt wide
const iCC = T.cut.findIndex((g) => is(g, "cc14")); if (iCC < 0) throw new Error("Control Centre was not found in today's bar (no run is switch.2 at 14 pt Medium)");
const fit = []; for (const [id, , , pt, w] of want.filter((v) => v[0].startsWith("cc_"))) { const d = differs(T.cut[iCC], R[id]); fit.push({ pointSize: pt, weight: w, mean: d ? +d.mean.toFixed(4) : null }); }
fit.sort((a, b) => (a.mean ?? 9) - (b.mean ?? 9));
const todays = T.cut.map((g, i) => isToday(g) ? i : -1).filter((i) => i >= 0);
const names = T.cut.map(() => null); names[iCC] = "Control Centre (Apple)"; names[iCC - 1] = "Wi-Fi (Apple)"; names[iCC - 2] = "Battery (Apple)"; names[iCC - 3] = "Input source (Apple)";
for (const i of todays) names[i] = "Cutling today (13 pt Medium)";
const first = todays.length ? todays[0] : iCC - 3; names[first - 1] ??= "Third-party app (rounded square)"; names[first - 2] ??= "Third-party app (burst)";
const glyph = (g, name, kind, layers = [1]) => ({ name, kind, ...measureGlyph(g, layers) });
const table = []; for (let i = first - 2; i <= iCC; i++) if (i >= 0 && names[i]) table.push(glyph(T.cut[i], names[i], names[i].includes("Apple") ? "apple" : names[i].startsWith("Cutling") ? "today" : "third", names[i].startsWith("Cutling") ? [1, 0.502, 0.302] : [1]));
// the new glyph, live: the leftmost run of the capture taken with it in the bar
const iNew = N.cut.findIndex((g) => is(g, "new14", 0.05)), iNew13 = N13.cut.findIndex((g) => is(g, "new13", 0.05)), iHead = H13.cut.findIndex((g) => is(g, "head13", 0.05));
if (iNew < 0) throw new Error("the new glyph was not found in the live capture");
const gNew = N.cut[iNew], gNew13 = iNew13 >= 0 ? N13.cut[iNew13] : null, mNew = glyph(gNew, "Cutling, new (14 pt Medium)", "new", [1, 0.502]), mNew13 = gNew13 && glyph(gNew13, "Cutling, new, if the code stays at 13 pt", "new13", [1, 0.502]);
const iTag = RU.cut.findIndex((g) => is(g, "tag14")), iCCr = RU.cut.findIndex((g) => is(g, "cc14")), iDef = RU.cut.findIndex((g) => is(g, "cc13"));
const mTag = iTag >= 0 ? glyph(RU.cut[iTag], "Apple's tag.fill as a status item at 14 pt Medium", "ruler") : null;
const liveVsReal = iCCr >= 0 ? differs(RU.cut[iCCr], R.cc14) : null, ccRealVsLive = (() => { const a = RU.cut[iCCr], b = RU.cut.findLastIndex((g) => is(g, "cc14")); if (b === iCCr) return null; let d = 0, n = 0, w = 0; const A = RU.cut[iCCr], B = RU.cut[b]; if (A.w !== B.w) return null; for (let i = 0; i < A.cov.length; i++) { const e = Math.abs(A.cov[i] - B.cov[i]); d += e; n++; w = Math.max(w, e); } return { mean: +(d / n).toFixed(4), worst: +w.toFixed(3) }; })();

// the strips: today's bar, from the first third-party glyph to Control Centre; the same with today's glyph replaced
const padL = 26, padR = 22, s0 = Math.max(0, T.runs[first - 2][0] - padL), s1 = Math.min(T.c.W, T.runs[iCC][1] + padR);
const ink = inkColour(T.c, T.runs[iCC], T.f.light);
const today = crop(T.c, s0, s1);
const left25 = (cov, w, h, full) => { for (let x = 0; x < w; x++) for (let y = 0; y < h; y++) if (cov[y * w + x] > 0.25 * full) return x; return 0; };
const inkLeft = (g) => left25(g.cov, g.w, g.h, measureGlyph(g).full), inkLeftOf = (m) => left25(m.a, m.w, m.h, 255);
/** Today's strip with today's glyph painted out and `g` set in its place as AppKit lays a status item out: the image
 *  is `img` points wide where today's is 18, the item keeps its right edge, so the glyph and everything to its left
 *  move over by the difference. `m` is AppKit's render of the same image, for where the ink sits inside it. */
function replaced(g, m, img) { let out = clone(T.c); const i = todays[0], shift = (img - 18) * PX, [a, b] = T.runs[i];
  paintOut(out, a - 3, b + 3);
  if (shift > 0) { const edge = a - 6, o2 = clone(out); for (let y = 0; y < out.H; y++) for (let x = 0; x < edge - shift; x++) for (let ch = 0; ch < 4; ch++) o2.d[(y * out.W + x) * 4 + ch] = out.d[(y * out.W + x + shift) * 4 + ch]; out = o2; }
  const imageLeft = T.cut[i].x0 + inkLeft(T.cut[i]) - inkLeftOf(R.head13) - shift;
  // drawn in the glyph's own colour as captured, so its coverage is taken against its own full level (the bar draws its glyphs a little under pure ink)
  const full = measureGlyph(g).full, own = { ...g, cov: g.cov.map((v) => Math.min(1, v / full)) };
  drawGlyph(out, own, imageLeft + inkLeftOf(m) - inkLeft(g), inkColour(N.c, N.runs[iNew], N.f.light));
  return crop(out, s0, s1); }
const after = replaced(gNew, R.new14, 19), after13 = gNew13 ? replaced(gNew13, R.new13, 18) : null;
const liveStrip = crop(N.c, Math.max(0, N.runs[iNew][0] - padL), Math.min(N.c.W, N.runs[N.cut.findIndex((g) => is(g, "cc14"))][1] + padR));
const cutAll = (strip) => { const f = findGlyphs(strip); return f.runs.map((r) => cutGlyph(strip, r, f.ink)); };
const GROUND = { light: { ground: [233, 233, 235], ink: [34, 34, 36] }, dark: { ground: [38, 38, 41], ink: [238, 238, 240] } };
const files = {}; const save = (name, c) => { writePng(join(real, name + ".png"), c.W, c.H, c.d); files[name] = { file: `real/${name}.png`, width: c.W / PX, height: c.H / PX }; };
save("bar-today", today); save("bar-after", after); if (after13) save("bar-after13", after13); save("bar-live", liveStrip);
for (const [k, v] of Object.entries(GROUND)) { save(`bar-today-${k}`, redraw(today, cutAll(today), v.ground, v.ink)); save(`bar-after-${k}`, redraw(after, cutAll(after), v.ground, v.ink)); }
// where Cutling's glyph is in each strip, for the enlarged views
const centreIn = (strip, id, layers) => { const S = scan(strip), i = S.cut.findIndex((g) => !!is(g, id, 0.06)); return i < 0 ? null : measureGlyph(S.cut[i], layers).centre; };
const D = { when: (() => { const t = statSync(join(real, "shot-today.png")).mtime, p = (n) => String(n).padStart(2, "0"); return `${t.getFullYear()}-${p(t.getMonth() + 1)}-${p(t.getDate())} ${p(t.getHours())}:${p(t.getMinutes())}`; })(), os: sh("sw_vers", ["-productVersion"]).trim(), pixelsPerPoint: PX, barHeight: T.c.H / PX,
  system: { symbol: "switch.2", pointSize: fit[0].pointSize, weight: fit[0].weight, meanDifference: fit[0].mean, next: fit.slice(1, 4), liveItemAgainstReal: ccRealVsLive, defaultPointSize: iDef >= 0 ? 13 : null },
  todayIs: todays.length ? { symbol: "cutling.fill as shipped", pointSize: 13, weight: "Medium", itemsInTheBar: inBar, meanDifference: +differs(T.cut[todays[todays.length - 1]], R.head13).mean.toFixed(4) } : null,
  liveToday: N.cut.filter(isToday).length, liveShipped: iHead >= 0 ? { pointSize: 13, weight: "Medium", meanDifference: +differs(H13.cut[iHead], R.head13).mean.toFixed(4) } : null, neighbours: table, cutling: { new: mNew, new13: mNew13, ruler: mTag }, ink, ground: GROUND, strips: files,
  marks: { today: centreIn(today, "head13", [1, 0.502, 0.302]), after: centreIn(after, "new14", [1, 0.502]), after13: after13 && centreIn(after13, "new13", [1, 0.502]), live: centreIn(liveStrip, "new14", [1, 0.502]) } };
writeFileSync(join(here, "bar.data.js"), "// Written by bar-shoot.mjs from the captures in real/: do not edit.\nwindow.BAR = " + JSON.stringify(D, null, 1) + ";\n");
console.log(`the bar draws its own glyphs at ${D.system.pointSize} pt ${D.system.weight}: Control Centre is switch.2 there, mean pixel difference ${D.system.meanDifference}` + (ccRealVsLive ? `; a live status item with switch.2 at that size is the real one within ${ccRealVsLive.mean} (worst pixel ${ccRealVsLive.worst})` : ""));
console.log(`a status item whose symbol has no configuration is drawn at ${D.system.defaultPointSize ?? "?"} pt`);
if (D.liveShipped) console.log(`a live status item with the shipped symbol at 13 pt Medium is AppKit's render of it within ${D.liveShipped.meanDifference}, as the app's own item is: the live item stands in for the app's`);
if (D.todayIs) console.log(`today's Cutling item is the shipped cutling.fill at 13 pt Medium (mean pixel difference ${D.todayIs.meanDifference}); ${inBar} in the bar when it was captured${inBar > 1 ? ", the strip keeps one" : ""}`);
for (const g of [...table, mNew, mNew13, mTag].filter(Boolean)) console.log(`${g.name.padEnd(50)} ink ${g.box[0].toFixed(2)} x ${g.box[1].toFixed(2)} pt  full-level ink ${g.primary[0].toFixed(2)} x ${g.primary[1].toFixed(2)}  rows ${g.top.toFixed(2)} to ${g.bottom.toFixed(2)}  mass ${String(g.mass).padStart(6)}  full level ${g.full.toFixed(2)}  levels ${g.levels.map((l) => l[0].toFixed(2)).join(" / ")}`);
rmSync(tmp, { recursive: true, force: true });
