// Solves the tag's size at each weight and scale so the fan's ink box has the diagonal of Apple's tag.fill
// (APPLE_TAG in params.mjs), and prints the table to paste into params.mjs as SIZE, with each variant's ink box.
//   bun solve-size.mjs
import { fan, bounds } from "./geom.mjs";
import { params, WEIGHTS, SCALES, APPLE_TAG } from "./params.mjs";
const diag = (w, s, k) => { const b = bounds(fan(params(w, s, k), "fill")); return [Math.hypot(b.width, b.height), b.width, b.height]; };
const out = {};
for (const s of SCALES) out[s] = WEIGHTS.map((w, i) => { const want = Math.hypot(...APPLE_TAG[s][i]); let lo = 0.5, hi = 1.8;
  for (let n = 0; n < 40; n++) { const mid = (lo + hi) / 2; if (diag(w, s, mid)[0] < want) lo = mid; else hi = mid; } return +((lo + hi) / 2).toFixed(4); });
console.log("export const SIZE = {\n" + SCALES.map((s) => `  ${s}: [${out[s].join(", ")}],`).join("\n") + "\n};");
let worst = 0;
for (const s of SCALES) console.log(s, WEIGHTS.map((w, i) => { const [d, bw, bh] = diag(w, s, out[s][i]), e = d / Math.hypot(...APPLE_TAG[s][i]) - 1; worst = Math.max(worst, Math.abs(e)); return `${bw.toFixed(1)}x${bh.toFixed(1)}`; }).join("  "));
console.log(`worst diagonal against Apple's tag.fill: ${(worst * 100).toFixed(2)}%`);
process.exit(0);
