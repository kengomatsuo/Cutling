// Measures Apple's plus badge through AppKit (photo.badge.plus, text.badge.plus, folder.fill.badge.plus: one badge in
// all three): the disc's diameter, the plus's length and arm thickness, how round the arm's end is, and the clear gap
// the badge keeps from the shape behind it, per weight at each scale. Compares them with BADGE in params.mjs.
//   bun apple-badge.mjs [--json]
import { render, layer, gapBetween } from "./fit.mjs";
import { WEIGHTS, SCALES, BADGE } from "./params.mjs";
/** The badge in a layer: its island that is square and sits lowest and rightmost. Returns disc diameter, plus length, arm thickness, end roundness (the arm's width a fifth of its thickness in from the end, over its thickness: 0.80 for a half-circle end, 1 for a square one). */
export function badgeOf(g) { const { w, h, a, k } = g, lab = new Int32Array(w * h); let best = null, id = 0;
  for (let i = 0; i < w * h; i++) if (!lab[i] && a[i] >= 128) { id++; let x0 = w, x1 = -1, y0 = h, y1 = -1, n = 0; const q = [i]; lab[i] = id; while (q.length) { const c = q.pop(), x = c % w, y = (c - x) / w; n++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
      if (x > 0 && !lab[c - 1] && a[c - 1] >= 128) { lab[c - 1] = id; q.push(c - 1); } if (x < w - 1 && !lab[c + 1] && a[c + 1] >= 128) { lab[c + 1] = id; q.push(c + 1); } if (y > 0 && !lab[c - w] && a[c - w] >= 128) { lab[c - w] = id; q.push(c - w); } if (y < h - 1 && !lab[c + w] && a[c + w] >= 128) { lab[c + w] = id; q.push(c + w); } }
    if (n > 400 && Math.abs((x1 - x0) - (y1 - y0)) / (x1 - x0) < 0.04 && (!best || x1 + y1 > best.x1 + best.y1)) best = { x0, x1, y0, y1 }; }
  if (!best) return null; const my = Math.round((best.y0 + best.y1) / 2), mx = Math.round((best.x0 + best.x1) / 2);
  const clearRow = (y) => { let f = best.x0, l = best.x1; while (f < l && a[y * w + f] < 128) f++; while (l > f && a[y * w + l] < 128) l--; let n = 0, s = -1, e = -1; for (let x = f; x <= l; x++) if (a[y * w + x] < 128) { n++; if (s < 0) s = x; e = x; } return { n, s, e }; };
  const clearCol = (x) => { let f = best.y0, l = best.y1; while (f < l && a[f * w + x] < 128) f++; while (l > f && a[l * w + x] < 128) l--; let n = 0; for (let y = f; y <= l; y++) if (a[y * w + x] < 128) n++; return n; };
  const row = clearRow(my), plus = row.n, arm = clearCol(Math.round(mx + plus / 4)), near = clearCol(Math.round(row.e - arm / 5));
  return { d: ((best.x1 - best.x0 + 1) + (best.y1 - best.y0 + 1)) / 2 / k, plus: plus / k, arm: arm / k, end: near / arm, box: best }; }
/** Only the badge of a layer, as an image of its own; and an image with the badge taken out. The badge is the disc inside its box. */
const inDisc = (b, x, y) => { const cx = (b.x0 + b.x1) / 2, cy = (b.y0 + b.y1) / 2, r = (b.x1 - b.x0 + b.y1 - b.y0) / 4 + 1.5; return (x - cx) ** 2 + (y - cy) ** 2 <= r * r; };
export const without = (g, b) => { const m = new Uint8Array(g.a); for (let y = b.y0 - 2; y <= b.y1 + 2; y++) for (let x = b.x0 - 2; x <= b.x1 + 2; x++) if (inDisc(b, x, y)) m[y * g.w + x] = 0; return { ...g, a: m }; };
export const only = (g, b) => { const m = new Uint8Array(g.w * g.h); for (let y = b.y0 - 2; y <= b.y1 + 2; y++) for (let x = b.x0 - 2; x <= b.x1 + 2; x++) if (inDisc(b, x, y)) m[y * g.w + x] = g.a[y * g.w + x]; return { ...g, a: m }; };
export function measureBadge() { const jobs = [];
  for (const s of SCALES) for (const w of WEIGHTS) { jobs.push({ id: `b_${w}_${s}`, name: "photo.badge.plus", weight: w, scale: s, mode: "pal", pt: 600 }, { id: `g_${w}_${s}`, name: "folder.fill.badge.plus", weight: w, scale: s, mode: "pal", pt: 300 }); }
  const T = () => ({ S: [], M: [], L: [] }), out = { d: T(), plus: T(), arm: T(), end: T(), gap: T() }, r2 = (v) => +v.toFixed(2);
  for (const m of render(jobs)) { const p = layer(m, "p"), b = badgeOf(p);
    if (m.id.startsWith("b_")) { out.d[m.scale].push(r2(b.d)); out.plus[m.scale].push(r2(b.plus)); out.arm[m.scale].push(r2(b.arm)); out.end[m.scale].push(r2(b.end)); }
    else out.gap[m.scale].push(r2(gapBetween(only(p, b.box), layer(m, "s")))); }
  return out; }
if (import.meta.main) { const A = measureBadge();
  if (process.argv.includes("--json")) { console.log(JSON.stringify(A)); process.exit(0); }
  let miss = 0; for (const k of ["d", "plus", "arm", "gap"]) for (const s of SCALES) { const e = Math.max(...A[k][s].map((v, i) => Math.abs(v / BADGE[k][s][i] - 1))); if (e > 0.015) { miss++; console.log(`MISS  badge ${k}, ${s}: measured ${A[k][s].join(" ")}, params.mjs has ${BADGE[k][s].join(" ")}`); } }
  console.log(`Apple's plus badge, measured now: ${miss ? miss + " tables differ from params.mjs" : "disc, plus, arm and gap within 1.5% of params.mjs at 27 variants"}; arm end roundness ${A.end.M.join(" ")}`);
  process.exit(miss ? 1 : 0); }
