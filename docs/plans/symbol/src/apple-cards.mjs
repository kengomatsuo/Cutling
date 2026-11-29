// Measures, through AppKit, the numbers of Apple's own symbols that Cutling's is drawn from, and compares them with the
// tables in params.mjs: stroke (rectangle.portrait), the gap between two shapes (rectangle.portrait.on.rectangle.
// portrait.angled.fill), the card corner (rectangle.portrait.fill), the pin (the hole of tag.fill and the dot of tag),
// the ink box of tag.fill, and the opacity AppKit gives each hierarchical level. Exits 1 if any has moved by more than 1 %.
//   bun apple-cards.mjs          prints the comparison
//   bun apple-cards.mjs --json   prints the measured tables
import { render, layer, rectFit, box, island, levels, counter, gapBetween } from "./fit.mjs";
import { WEIGHTS, SCALES, STROKE, GAP, CORNER, PIN, APPLE_TAG, LEVEL_OPACITY } from "./params.mjs";
export function measureApple() {
  const jobs = [];
  for (const s of SCALES) for (const w of WEIGHTS) { for (const n of ["rectangle.portrait.fill", "rectangle.portrait", "tag.fill", "tag"]) jobs.push({ id: `${n}_${w}_${s}`, name: n, weight: w, scale: s, pt: 1000 });
    jobs.push({ id: `pair_${w}_${s}`, name: "rectangle.portrait.on.rectangle.portrait.angled.fill", weight: w, scale: s, mode: "pal", pt: 400 }); }
  for (const n of ["person.3.fill", "square.stack.3d.up.fill", "swatchpalette.fill", "battery.50percent"]) jobs.push({ id: `${n}_hier`, name: n, weight: "Medium", mode: "hier", pt: 100 });
  const T = () => ({ S: [], M: [], L: [] }), out = { stroke: T(), gap: T(), corner: T(), pin: T(), dot: T(), tagBox: T(), levels: {} }, r2 = (v) => +v.toFixed(2);
  for (const m of render(jobs)) {
    if (m.mode === "hier") out.levels[m.name] = levels(m).map((l) => l[0]);
    else if (m.mode === "pal") out.gap[m.scale].push(r2(gapBetween(layer(m, "p"), layer(m, "s"))));
    else if (m.name === "rectangle.portrait.fill") out.corner[m.scale].push(r2(rectFit(m, 0).r.reduce((a, c) => a + c, 0) / 4));
    else if (m.name === "rectangle.portrait") out.stroke[m.scale].push(r2((rectFit(m, 0).across - rectFit(counter(m), 0).across) / 2));
    else if (m.name === "tag.fill") { out.pin[m.scale].push(r2(island(m, false).diameter)); const b = box(m); out.tagBox[m.scale].push([r2(b.w), r2(b.h)]); }
    else out.dot[m.scale].push(r2(island(m, true).diameter));
  }
  return out;
}
if (import.meta.main) {
  const A = measureApple();
  if (process.argv.includes("--json")) { console.log(JSON.stringify(A)); process.exit(0); }
  let miss = 0; const worst = {};
  const cmp = (what, key, got, want, tol = 0.01) => { const e = Math.max(...got.map((g, i) => Math.abs(g / want[i] - 1))); worst[key] = Math.max(worst[key] ?? 0, e); if (e > tol) { miss++; console.log(`MISS  ${what}: measured ${got.join(" ")}, params.mjs has ${want.map((v) => +v.toFixed(2)).join(" ")}`); } };
  for (const s of SCALES) { cmp(`stroke, ${s}`, "stroke", A.stroke[s], STROKE[s]); cmp(`gap, ${s}`, "gap", A.gap[s], GAP[s]);
    cmp(`card corner, ${s}`, "card corner", A.corner[s], CORNER[s]); cmp(`tag.fill hole, ${s}`, "tag.fill hole", A.pin[s], PIN[s]); cmp(`tag dot, ${s}`, "tag dot", A.dot[s], PIN[s]); cmp(`tag.fill ink box, ${s}`, "tag.fill ink box", A.tagBox[s].flat(), APPLE_TAG[s].flat()); }
  console.log(`Apple, measured now against params.mjs (27 variants each): ` + Object.entries(worst).map(([k, v]) => `${k} within ${(v * 100).toFixed(1)}%`).join(", "));
  for (const [n, v] of Object.entries(A.levels)) console.log(`Apple, hierarchical levels of ${n}: ${v.map((x) => x.toFixed(3)).join(" / ")}`);
  const two = A.levels["person.3.fill"]; if (Math.abs(two[0] - LEVEL_OPACITY.primary) > 0.01 || Math.abs(two[1] - LEVEL_OPACITY.secondary) > 0.01) { miss++; console.log("MISS  AppKit's primary and secondary opacity are not what params.mjs says"); }
  process.exit(miss ? 1 : 0);
}
