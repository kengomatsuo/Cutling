// Measures what AppKit drew: reads the raw alpha symraw.swift wrote and gives back ink boxes, opacity levels, corner
// radii, hole sizes. Every "measured" number in README.md and check.mjs comes through here.
import { readFileSync, mkdirSync, existsSync, statSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { join } from "node:path";
import { tmpdir } from "node:os";
// the compiled render tool and the raw renders (tens of megabytes each) live outside the repository
const here = import.meta.dir, cache = join(tmpdir(), "cutling-symbol"), tool = join(cache, "symraw");

/** Renders jobs ([{ id, src: "sys" | "car", name, pt, weight, scale, mode, px }]) and returns each as { ...facts, a: alpha,
 *  p, s, t: layers when mode is "pal" }. `px` is pixels per point and stays 2, this Mac's screen: into a bitmap of any
 *  other density AppKit fits a symbol's box to whole points, stretching it by up to a point either way (measured: at 2
 *  it never does, and the live menu bar agrees). Precision comes from the point size instead: 500 pt at 2 px per point
 *  is 10 px per template unit. Every measure below is in template units (hundredths of the point size); `inPoints`
 *  turns a job into one measured in points. */
export function render(jobs, car = null, dir = join(cache, "raw")) {
  if (!jobs.length) return [];
  mkdirSync(dir, { recursive: true });
  if (!existsSync(tool) || statSync(tool).mtimeMs < statSync(join(here, "symraw.swift")).mtimeMs) { const c = spawnSync("swiftc", ["-O", join(here, "symraw.swift"), "-o", tool], { encoding: "utf8" }); if (c.status) throw new Error("symraw.swift did not compile: " + c.stderr); }
  const lines = jobs.map((j) => `${j.id} ${j.src ?? "sys"} ${j.name} ${j.pt ?? 500} ${(j.weight ?? "regular").toLowerCase()} ${j.scale ?? "M"} ${j.mode ?? "mono"} ${j.px ?? 2}`).join("\n") + "\n";
  const r = spawnSync(tool, car ? [dir, car] : [dir], { input: lines, encoding: "utf8", maxBuffer: 1 << 28 });
  if (r.status) throw new Error("symraw failed: " + r.stderr);
  const want = Object.fromEntries(jobs.map((j) => [j.id, j]));
  return r.stdout.trim().split("\n").map((l) => { const m = JSON.parse(l); if (m.missing) return m;
    m.px = m.k; m.k = want[m.id].inPoints ? m.px : m.px * m.pt / 100;      // k: pixels per unit of measure
    m.a = new Uint8Array(readFileSync(`${dir}/${m.id}.raw`));
    if (m.mode === "pal") for (const c of ["p", "s", "t"]) m[c] = new Uint8Array(readFileSync(`${dir}/${m.id}.${c}.raw`));
    return m; });
}
/** One layer of a "pal" render as an image of its own. */
export const layer = (m, c) => ({ ...m, a: m[c] });

/** Edge points at half coverage, in pixels (sub-pixel along each row and column). `ink` maps a byte to 0..1. */
export function edgePoints(g, ink = (v) => v / 255) { const pts = []; const { w, h, a } = g; const I = (x, y) => (x < 0 || y < 0 || x >= w || y >= h) ? 0 : ink(a[y * w + x]);
  for (let y = 0; y < h; y++) for (let x = -1; x < w; x++) { const p = I(x, y), q = I(x + 1, y); if ((p - 0.5) * (q - 0.5) < 0) pts.push([x + 0.5 + (0.5 - p) / (q - p), y + 0.5]); }
  for (let x = 0; x < w; x++) for (let y = -1; y < h; y++) { const p = I(x, y), q = I(x, y + 1); if ((p - 0.5) * (q - 0.5) < 0) pts.push([x + 0.5, y + 0.5 + (0.5 - p) / (q - p)]); }
  return pts; }
/** Ink box, edges at half coverage. */
export function box(g, ink) { const pts = edgePoints(g, ink); if (!pts.length) return null; let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; for (const p of pts) { if (p[0] < x0) x0 = p[0]; if (p[0] > x1) x1 = p[0]; if (p[1] < y0) y0 = p[1]; if (p[1] > y1) y1 = p[1]; }
  return { x: x0 / g.k, y: y0 / g.k, w: (x1 - x0) / g.k, h: (y1 - y0) / g.k, pts }; }
export const area = (g) => { let s = 0; for (let i = 0; i < g.a.length; i++) s += g.a[i]; return s / 255 / g.k / g.k; };
/** Flat opacity levels, strongest first: [[level, share of the flat pixels]]. A pixel is flat when its four neighbours agree with it. */
export function levels(g, tol = 5) { const bins = new Array(256).fill(0); let flat = 0; const { w, h, a } = g;
  for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const v = a[y * w + x]; if (v < 16) continue; if (Math.abs(a[y * w + x - 1] - v) < tol && Math.abs(a[y * w + x + 1] - v) < tol && Math.abs(a[(y - 1) * w + x] - v) < tol && Math.abs(a[(y + 1) * w + x] - v) < tol) { bins[v]++; flat++; } }
  const big = (n) => n >= Math.max(3, 0.01 * flat), out = []; let b = 255;
  while (b >= 16) { if (big(bins[b])) { let n = 0, sum = 0, e = b; while (e >= 16 && (big(bins[e]) || big(bins[e - 1]))) { n += bins[e]; sum += bins[e] * e; e--; } out.push([+(sum / n / 255).toFixed(3), +(n / flat).toFixed(2)]); b = e; } else b--; }
  return out; }

const support = (pts, u) => { let m = -Infinity; for (const p of pts) { const d = p[0] * u[0] + p[1] * u[1]; if (d > m) m = d; } return m; };
/** Radius of the convex corner between two edges whose outward normals are u1 and u2 (perpendicular unit vectors):
 *  how far the corner is cut back along its bisector, over (sqrt 2 - 1). Exact for a circular arc. Pixels. */
export function cornerRadius(pts, u1, u2) { const ub = [(u1[0] + u2[0]) / Math.SQRT2, (u1[1] + u2[1]) / Math.SQRT2]; return ((support(pts, u1) + support(pts, u2)) / Math.SQRT2 - support(pts, ub)) / (Math.SQRT2 - 1); }
/** A rounded rectangle whose long side is turned `deg` from the x axis (y down): its two sides and four corner radii. */
export function rectFit(g, deg, ink) { const pts = edgePoints(g, ink), t = deg * Math.PI / 180, a = [Math.cos(t), Math.sin(t)], b = [-Math.sin(t), Math.cos(t)], na = [-a[0], -a[1]], nb = [-b[0], -b[1]], k = g.k;
  return { along: (support(pts, a) + support(pts, na)) / k, across: (support(pts, b) + support(pts, nb)) / k, r: [cornerRadius(pts, a, b), cornerRadius(pts, a, nb), cornerRadius(pts, na, b), cornerRadius(pts, na, nb)].map((v) => v / k) }; }
/** The smallest island of the given kind (true: ink, false: clear space wholly enclosed by ink): its diameter as a disc of the same area. */
export function island(g, ink = true) { const { w, h, a, k } = g, is = (i) => ink ? a[i] >= 128 : a[i] < 128; const lab = new Uint8Array(w * h); let best = null;
  const flood = (i, keep) => { let n = 0, sx = 0, sy = 0, edge = false; const q = [i]; lab[i] = 1; while (q.length) { const c = q.pop(), x = c % w, y = (c - x) / w; n += ink ? a[c] / 255 : 1 - a[c] / 255; sx += x; sy += y; if (x === 0 || y === 0 || x === w - 1 || y === h - 1) edge = true;
      if (x > 0 && !lab[c - 1] && is(c - 1)) { lab[c - 1] = 1; q.push(c - 1); } if (x < w - 1 && !lab[c + 1] && is(c + 1)) { lab[c + 1] = 1; q.push(c + 1); } if (y > 0 && !lab[c - w] && is(c - w)) { lab[c - w] = 1; q.push(c - w); } if (y < h - 1 && !lab[c + w] && is(c + w)) { lab[c + w] = 1; q.push(c + w); } }
    return { n, cx: sx / Math.max(1, n) , cy: sy / Math.max(1, n), edge }; };
  for (let i = 0; i < w * h; i++) if (!lab[i] && is(i)) { const r = flood(i); if (!ink && r.edge) continue; if (r.n > 12 && (!best || r.n < best.n)) best = r; }
  return best && { diameter: 2 * Math.sqrt(best.n / Math.PI) / k, area: best.n / k / k }; }
/** The largest clear space wholly enclosed by ink (an outline's counter), as an image of its own: ink where the space is. */
export function counter(g) { const { w, h, a } = g, lab = new Int32Array(w * h); let best = 0, bestN = 0, id = 0;
  for (let i = 0; i < w * h; i++) if (!lab[i] && a[i] < 128) { id++; let n = 0, edge = false; const q = [i]; lab[i] = id; while (q.length) { const c = q.pop(), x = c % w, y = (c - x) / w; n++; if (x === 0 || y === 0 || x === w - 1 || y === h - 1) edge = true;
      if (x > 0 && !lab[c - 1] && a[c - 1] < 128) { lab[c - 1] = id; q.push(c - 1); } if (x < w - 1 && !lab[c + 1] && a[c + 1] < 128) { lab[c + 1] = id; q.push(c + 1); } if (y > 0 && !lab[c - w] && a[c - w] < 128) { lab[c - w] = id; q.push(c - w); } if (y < h - 1 && !lab[c + w] && a[c + w] < 128) { lab[c + w] = id; q.push(c + w); } }
    if (!edge && n > bestN) { bestN = n; best = id; } }
  if (!best) return null; const m = new Uint8Array(w * h);
  for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const i = y * w + x; if (lab[i] === best || lab[i - 1] === best || lab[i + 1] === best || lab[i - w] === best || lab[i + w] === best) m[i] = 255 - a[i]; }
  return { ...g, a: m }; }
/** The least distance between the edges of two images of the same render (two layers). */
export function gapBetween(g1, g2) { const A = edgePoints(g1), B = edgePoints(g2); let best = Infinity; for (const p of A) for (const q of B) { const d = (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2; if (d < best) best = d; } return Math.sqrt(best) / g1.k; }
