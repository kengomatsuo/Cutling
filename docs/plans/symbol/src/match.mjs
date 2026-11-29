// Measures Cutling's compiled symbols and Apple's own through AppKit, the same way (600 pt at this Mac's 2 pixels per
// point; the gap at 300 pt), and sets them side by side:
// stroke, gap between layers, corner radius, corner radius over stroke, pin, ink-box diagonal, the plus badge (disc,
// plus, arm, the gap round it), and the opacity of each hierarchical level. Prints the table and exits 1 if any value of ours is more than 2 % from Apple's.
//   bun match.mjs [Assets.car] [--all] [--data]     default: the nine weights at medium scale; --all: 27 variants;
//                                                   --data: also writes match.data.js for the pictures and README
// With no catalog named, ../Symbols is compiled first.
// Apple's neighbour for each value: stroke, rectangle.portrait; gap, rectangle.portrait.on.rectangle.portrait.angled.fill;
// corner, rectangle.portrait.fill; pin, the hole of tag.fill and the dot of tag; diagonal, tag.fill; badge, photo.badge.plus
// (its gap, folder.fill.badge.plus); levels, person.3.fill.
import { render, layer, rectFit, box, island, levels, counter, gapBetween } from "./fit.mjs";
import { badgeOf, only, without } from "./apple-badge.mjs";
import { WEIGHTS, SCALES, FAN } from "./params.mjs";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, cpSync, readdirSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
/** Compiles ../Symbols into a catalog and returns [Assets.car, a function that removes it]. */
export function compileSymbols() { const here = import.meta.dir, tmp = mkdtempSync(join(tmpdir(), "cutling-match-")), cat = join(tmp, "T.xcassets"); mkdirSync(cat); mkdirSync(join(tmp, "out"));
  writeFileSync(join(cat, "Contents.json"), `{"info":{"author":"xcode","version":1}}`);
  for (const d of readdirSync(join(here, "..", "Symbols")).filter((d) => d.endsWith(".symbolset"))) cpSync(join(here, "..", "Symbols", d), join(cat, d), { recursive: true });
  const r = spawnSync("xcrun", ["actool", "--compile", join(tmp, "out"), "--platform", "macosx", "--minimum-deployment-target", "14.0", cat], { encoding: "utf8" }); if (r.status) throw new Error(r.stderr || r.stdout);
  return [join(tmp, "out", "Assets.car"), () => rmSync(tmp, { recursive: true, force: true })]; }
export function match(car, scales = ["M"]) {
  const mean = (v) => v.reduce((a, c) => a + c, 0) / v.length, turn = 90 - FAN.front;       // the front tag's long side, from the x axis, y down
  const strokeOf = (g, deg) => { const c = counter(g); return c ? (rectFit(g, deg).across - rectFit(c, deg).across) / 2 : null; };
  const ours = [], apple = [];
  for (const s of scales) for (const w of WEIGHTS) { const id = `${w}_${s}`;
    ours.push({ id: `f_${id}`, src: "car", name: "cutling.fill", weight: w, scale: s, mode: "pal", pt: 600 }, { id: `g_${id}`, src: "car", name: "cutling.fill", weight: w, scale: s, mode: "pal", pt: 300 }, { id: `o_${id}`, src: "car", name: "cutling", weight: w, scale: s, mode: "pal", pt: 600 }, { id: `b_${id}`, src: "car", name: "cutling.badge.plus", weight: w, scale: s, mode: "pal", pt: 600 }, { id: `bg_${id}`, src: "car", name: "cutling.badge.plus", weight: w, scale: s, mode: "pal", pt: 300 });
    apple.push({ id: `rf_${id}`, name: "rectangle.portrait.fill", weight: w, scale: s, pt: 600 }, { id: `ro_${id}`, name: "rectangle.portrait", weight: w, scale: s, pt: 600 }, { id: `tf_${id}`, name: "tag.fill", weight: w, scale: s, pt: 600 }, { id: `to_${id}`, name: "tag", weight: w, scale: s, pt: 600 }, { id: `ap_${id}`, name: "rectangle.portrait.on.rectangle.portrait.angled.fill", weight: w, scale: s, mode: "pal", pt: 300 }, { id: `ab_${id}`, name: "photo.badge.plus", weight: w, scale: s, mode: "pal", pt: 600 }, { id: `abg_${id}`, name: "folder.fill.badge.plus", weight: w, scale: s, mode: "pal", pt: 300 }); }
  ours.push({ id: "lv_ours", src: "car", name: "cutling.fill", weight: "Medium", mode: "hier", pt: 100 }, { id: "lv_ours_mono", src: "car", name: "cutling.fill", weight: "Medium", mode: "mono", pt: 100 }, { id: "lv_ours_default", src: "car", name: "cutling.fill", weight: "Medium", mode: "default", pt: 100 });
  apple.push({ id: "lv_apple", name: "person.3.fill", weight: "Medium", mode: "hier", pt: 100 }, { id: "lv_apple2", name: "square.stack.3d.up.fill", weight: "Medium", mode: "hier", pt: 100 });
  const O = Object.fromEntries(render(ours, car).map((m) => [m.id, m])), A = Object.fromEntries(render(apple).map((m) => [m.id, m]));
  const rows = [];
  for (const s of scales) for (const w of WEIGHTS) { const id = `${w}_${s}`, f = O[`f_${id}`], o = O[`o_${id}`], g = O[`g_${id}`], fp = layer(f, "p"), op = layer(o, "p");
    const ob = box(f), ab = box(A[`tf_${id}`]), ap = A[`ap_${id}`];
    const mine = { stroke: strokeOf(op, turn), gap: gapBetween(layer(g, "p"), layer(g, "s")), corner: mean(rectFit(fp, turn).r), pin: island(fp, false).diameter, dot: island(op, true).diameter, diagonal: Math.hypot(ob.w, ob.h), box: [ob.w, ob.h] };
    const theirs = { stroke: strokeOf(A[`ro_${id}`], 0), gap: gapBetween(layer(ap, "p"), layer(ap, "s")), corner: mean(rectFit(A[`rf_${id}`], 0).r), pin: island(A[`tf_${id}`], false).diameter, dot: island(A[`to_${id}`], true).diameter, diagonal: Math.hypot(ab.w, ab.h), box: [ab.w, ab.h] };
    mine.cornerPerStroke = mine.corner / mine.stroke; theirs.cornerPerStroke = theirs.corner / theirs.stroke;
    // the plus badge: the lowest, rightmost square island of the primary layer; its gap is to everything else of the symbol
    const badge = (hi, lo) => { const b = badgeOf(layer(hi, "p")), lb = badgeOf(layer(lo, "p")); return { badgeDisc: b.d, badgePlus: b.plus, badgeArm: b.arm, badgeGap: gapBetween(only(layer(lo, "p"), lb.box), without(lo, lb.box)) }; };
    Object.assign(mine, badge(O[`b_${id}`], O[`bg_${id}`])); Object.assign(theirs, badge(A[`ab_${id}`], A[`abg_${id}`]));
    rows.push({ weight: w, scale: s, ours: mine, apple: theirs }); }
  const lv = { ours: levels(O.lv_ours).map((l) => l[0]), oursMonochrome: levels(O.lv_ours_mono).map((l) => l[0]), oursDefault: levels(O.lv_ours_default).map((l) => l[0]), apple: levels(A.lv_apple).map((l) => l[0]), apple2: levels(A.lv_apple2).map((l) => l[0]) };
  return { rows, levels: lv };
}
export const KEYS = [["stroke", "stroke"], ["gap", "gap"], ["corner", "corner radius"], ["cornerPerStroke", "corner / stroke"], ["pin", "pin hole"], ["dot", "pin dot"], ["diagonal", "ink-box diagonal"], ["badgeDisc", "badge disc"], ["badgePlus", "badge plus"], ["badgeArm", "plus arm"], ["badgeGap", "badge gap"]];
/** Prints the table; returns how many values are more than 2 % from Apple's, and the worst of each kind. */
export function report(R, log = console.log) { let miss = 0; const worst = {};
  const cell = (o, a, d = 2) => `${o.toFixed(d).padStart(7)} ${a.toFixed(d).padStart(7)} ${((o / a - 1) * 100).toFixed(1).padStart(5)}%`;
  log("                 " + KEYS.map(([, n]) => n.padEnd(22)).join("") + "\n                 " + KEYS.map(() => "   ours   Apple  diff  ").join(""));
  for (const r of R.rows) { log(`${(r.weight + "-" + r.scale).padEnd(16)} ` + KEYS.map(([k]) => cell(r.ours[k], r.apple[k], k === "cornerPerStroke" ? 3 : 2)).join(" "));
    for (const [k, n] of KEYS) { const e = Math.abs(r.ours[k] / r.apple[k] - 1); worst[k] = Math.max(worst[k] ?? 0, e); if (e > 0.02) { miss++; log(`MISS  ${r.weight}-${r.scale} ${n}: ours ${r.ours[k].toFixed(3)}, Apple's ${r.apple[k].toFixed(3)}`); } } }
  const f = (v) => v.map((x) => x.toFixed(3)).join(" / ");
  log(`levels: cutling.fill hierarchical ${f(R.levels.ours)} | by default ${f(R.levels.oursDefault)} | monochrome ${f(R.levels.oursMonochrome)} | Apple's person.3.fill ${f(R.levels.apple)}, square.stack.3d.up.fill ${f(R.levels.apple2)}`);
  if (R.levels.ours.length !== R.levels.apple.length || R.levels.ours.some((v, i) => Math.abs(v / R.levels.apple[i] - 1) > 0.02)) { miss++; log("MISS  the hierarchical levels are not Apple's"); }
  if (R.levels.oursDefault.join() !== R.levels.ours.join()) { miss++; log("MISS  with no mode asked for, the symbol is not drawn hierarchical (the symbolset's rendering intent)"); }
  if (R.levels.oursMonochrome.length !== 1) { miss++; log("MISS  monochrome draws more than one level"); }
  const summary = `against Apple over ${R.rows.length} variants, worst: ` + KEYS.map(([k, n]) => `${n} ${(worst[k] * 100).toFixed(1)}%`).join(", ");
  log(summary); return { miss, worst, summary }; }
if (import.meta.main) {
  const named = process.argv.slice(2).find((a) => !a.startsWith("--")), [car, done] = named ? [named, () => {}] : compileSymbols();
  const R = match(car, process.argv.includes("--all") ? SCALES : ["M"]); done();
  const { miss, worst } = report(R);
  if (process.argv.includes("--data")) { const r3 = (v) => +v.toFixed(3), slim = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, Array.isArray(v) ? v.map(r3) : r3(v)]));
    writeFileSync(join(import.meta.dir, "match.data.js"), "// Written by match.mjs (bun match.mjs --all --data): Cutling's compiled symbol and Apple's own, measured through AppKit. Do not edit.\nwindow.MATCH = " + JSON.stringify({ keys: KEYS, rows: R.rows.map((r) => ({ weight: r.weight, scale: r.scale, ours: slim(r.ours), apple: slim(r.apple) })), levels: R.levels, worst: slim(worst) }, null, 1) + ";\n"); }
  process.exit(miss ? 1 : 0);
}
