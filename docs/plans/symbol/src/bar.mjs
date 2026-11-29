// Reads a capture of the real menu bar: finds each glyph, how much of each pixel it covers, its ink box, mass and
// opacity levels, and can paint a glyph out, move one in, or redraw the whole strip on another ground.
// The bar's ground under a glyph is taken from the clear columns beside it, row by row, so the wallpaper's tint and
// the bar's own shading do not count as ink. Sizes are in points (the capture is 2 pixels per point).
import { readFileSync, writeFileSync, mkdirSync, existsSync, statSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { deflateSync } from "node:zlib";
import { join } from "node:path";
import { tmpdir } from "node:os";
const here = import.meta.dir, cache = join(tmpdir(), "cutling-symbol");      // compiled helpers and raw pixels, outside the repository
export const PX = 2;

export function loadPng(png) { const tool = join(cache, "png-raw"); mkdirSync(cache, { recursive: true });
  if (!existsSync(tool) || statSync(tool).mtimeMs < statSync(join(here, "png-raw.swift")).mtimeMs) { const c = spawnSync("swiftc", ["-O", join(here, "png-raw.swift"), "-o", tool], { encoding: "utf8" }); if (c.status) throw new Error(c.stderr); }
  const raw = join(cache, "capture.raw"), r = spawnSync(tool, [png, raw], { encoding: "utf8" }); if (r.status) throw new Error(r.stderr);
  const [W, H] = r.stdout.trim().split(" ").map(Number), d = new Uint8Array(readFileSync(raw)); return { W, H, d }; }
export function writePng(file, W, H, d) { const crc = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return (b) => { let c = 0xffffffff; for (const v of b) c = t[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }; })();
  const chunk = (type, data) => { const b = Buffer.alloc(12 + data.length); b.writeUInt32BE(data.length, 0); b.write(type, 4, "latin1"); Buffer.from(data).copy(b, 8); b.writeUInt32BE(crc(b.subarray(4, 8 + data.length)), 8 + data.length); return b; };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 6;
  const rows = Buffer.alloc((W * 4 + 1) * H); for (let y = 0; y < H; y++) Buffer.from(d.buffer, d.byteOffset + y * W * 4, W * 4).copy(rows, y * (W * 4 + 1) + 1);
  const phys = Buffer.alloc(9); phys.writeUInt32BE(5669, 0); phys.writeUInt32BE(5669, 4); phys[8] = 1;      // 144 dpi: 2 pixels per point
  writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", ihdr), chunk("sRGB", Buffer.from([0])), chunk("pHYs", phys), chunk("IDAT", deflateSync(rows)), chunk("IEND", Buffer.alloc(0))])); }
export const crop = (c, x0, x1) => { const W = x1 - x0, d = new Uint8Array(W * c.H * 4); for (let y = 0; y < c.H; y++) d.set(c.d.subarray((y * c.W + x0) * 4, (y * c.W + x1) * 4), y * W * 4); return { W, H: c.H, d }; };
const lum = (c, x, y) => { const i = (y * c.W + x) * 4; return 0.2126 * c.d[i] + 0.7152 * c.d[i + 1] + 0.0722 * c.d[i + 2]; };

/** Finds the glyphs: runs of columns with ink, at least `gap` clear pixels apart. Light glyphs on a darker bar, or the reverse. */
export function findGlyphs(c, { gap = 9, top = 8, bottom = null, min = 4 } = {}) { const { W, H } = c; bottom ??= H - 8;
  const med = (x, a, b) => { const v = []; for (let y = a; y < b; y++) v.push(lum(c, x, y)); v.sort((p, q) => p - q); return v[v.length >> 1]; };
  let hi = 0, lo = 255; const ground = []; for (let x = 0; x < W; x++) { ground.push((med(x, 3, 8) + med(x, H - 10, H - 6)) / 2); for (let y = top; y < bottom; y++) { const l = lum(c, x, y); if (l > hi) hi = l; if (l < lo) lo = l; } }
  const g0 = ground.slice().sort((p, q) => p - q)[W >> 1], light = hi - g0 > g0 - lo, ink = light ? hi : lo;
  const cols = []; for (let x = 0; x < W; x++) { let m = 0; for (let y = top; y < bottom; y++) m = Math.max(m, (lum(c, x, y) - ground[x]) / (ink - ground[x])); cols.push(m > 0.3); }
  const runs = []; let s = -1, last = -100; cols.forEach((v, x) => { if (v) { if (s < 0) s = x; else if (x - last > gap) { runs.push([s, last]); s = x; } last = x; } }); if (s >= 0) runs.push([s, last]);
  return { light, ink, runs: runs.filter(([a, b]) => b - a + 1 >= min) }; }

/** The bar's ground under columns x0..x1, from the clear columns beside them (three each side, averaged), per row and channel. */
export function groundUnder(c, x0, x1) { const { H } = c, n = x1 - x0 + 1, g = new Float32Array(n * H * 3);
  for (let y = 0; y < H; y++) for (let ch = 0; ch < 3; ch++) { let l = 0, r = 0; for (let k = 1; k <= 3; k++) { l += c.d[(y * c.W + Math.max(0, x0 - k)) * 4 + ch]; r += c.d[(y * c.W + Math.min(c.W - 1, x1 + k)) * 4 + ch]; } l /= 3; r /= 3;
      for (let x = 0; x < n; x++) g[(y * n + x) * 3 + ch] = l + (r - l) * (x + 1) / (n + 1); }
  return g; }
/** One glyph cut out of the bar: how much of each pixel it covers (0..1 of the ink colour), with `pad` clear pixels round its columns. */
export function cutGlyph(c, [a, b], inkLum, pad = 4) { const x0 = Math.max(0, a - pad), x1 = Math.min(c.W - 1, b + pad), n = x1 - x0 + 1, g = groundUnder(c, x0, x1), cov = new Float32Array(n * c.H);
  for (let y = 0; y < c.H; y++) for (let x = 0; x < n; x++) { const gl = 0.2126 * g[(y * n + x) * 3] + 0.7152 * g[(y * n + x) * 3 + 1] + 0.0722 * g[(y * n + x) * 3 + 2]; cov[y * n + x] = Math.max(0, Math.min(1, (lum(c, x0 + x, y) - gl) / (inkLum - gl))); }
  return { x0, x1, w: n, h: c.H, cov, ground: g }; }

/** What a cut glyph measures: its own full level; its ink box in points; the box of its full-level ink alone
 *  (`primary`); its mass (points squared of ink at its own full level, so a layer at half level counts half); and its
 *  flat levels as shares of the full level.
 *  An edge is where coverage crosses half of the layer that ends there: `layers` lists the glyph's layer levels
 *  ([1] for one level, [1, 0.502] where a secondary layer may form an edge, [1, 0.502, 0.302] with a tertiary one),
 *  and each side of the box takes the level its ink reaches within a pixel and a half of the edge. */
export function measureGlyph(g, layers = [1]) { const { w, h, cov } = g, bins = new Array(101).fill(0); let flat = 0;
  for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const v = cov[y * w + x]; if (v < 0.12) continue; if ([cov[y * w + x - 1], cov[y * w + x + 1], cov[(y - 1) * w + x], cov[(y + 1) * w + x]].every((o) => Math.abs(o - v) < 0.035)) { bins[Math.round(v * 100)]++; flat++; } }
  const big = (n) => n >= Math.max(2, 0.015 * flat), lv = []; let b = 100; while (b >= 12) { if (big(bins[b])) { let n = 0, sum = 0, e = b; while (e >= 12 && (big(bins[e]) || big(bins[e - 1]))) { n += bins[e]; sum += bins[e] * e; e--; } lv.push([sum / n / 100, n]); b = e; } else b--; }
  const full = lv.length ? lv[0][0] : Math.max(...cov); let mass = 0; for (const v of cov) mass += v;
  const colMax = (x) => { let m = 0; for (let y = 0; y < h; y++) m = Math.max(m, cov[y * w + x]); return m; }, rowMax = (y) => { let m = 0; for (let x = 0; x < w; x++) m = Math.max(m, cov[y * w + x]); return m; };
  const lowest = Math.min(...layers);
  const edge = (f, n, dir, only) => { let i = dir > 0 ? 0 : n - 1; while (i >= 0 && i < n && f(i) < 0.4 * lowest * full) i += dir; if (i < 0 || i >= n) return null;
    let m = 0; for (let k = 0; k < 3; k++) { const j = i + k * dir; if (j >= 0 && j < n) m = Math.max(m, f(j)); }
    const level = only ?? Math.max(...layers.filter((L) => m >= 0.8 * L * full), lowest), at = level * full / 2;
    i = dir > 0 ? 0 : n - 1; while (i >= 0 && i < n && f(i) < at) i += dir; const v = f(i), p = (i - dir >= 0 && i - dir < n) ? f(i - dir) : 0, t = (v - at) / Math.max(1e-6, v - p); return dir > 0 ? i - t + 0.5 : i + t + 0.5; };
  const boxOf = (only) => { const L = edge(colMax, w, 1, only), R = edge(colMax, w, -1, only), T = edge(rowMax, h, 1, only), B = edge(rowMax, h, -1, only); return { box: [+((R - L) / PX).toFixed(2), +((B - T) / PX).toFixed(2)], centre: [+((g.x0 + (L + R) / 2) / PX).toFixed(2), +(((T + B) / 2) / PX).toFixed(2)], top: +(T / PX).toFixed(2), bottom: +(B / PX).toFixed(2) }; };
  const all = boxOf(null), primary = layers.length > 1 ? boxOf(1.5) : all;      // 1.5: edges at three quarters of the full level, past any secondary layer
  return { full: +full.toFixed(3), ...all, primary: primary.box, primaryCentre: primary.centre, mass: +(mass / full / PX / PX).toFixed(1), levels: lv.map(([l, n]) => [+(l / full).toFixed(2), +(n / flat).toFixed(2)]) }; }

/** A capture with columns x0..x1 taken out and the gap closed (a status item removed). */
export function removeColumns(c, x0, x1) { const n = x1 - x0 + 1, W = c.W - n, d = new Uint8Array(W * c.H * 4); for (let y = 0; y < c.H; y++) { d.set(c.d.subarray(y * c.W * 4, (y * c.W + x0) * 4), y * W * 4); d.set(c.d.subarray((y * c.W + x1 + 1) * 4, (y + 1) * c.W * 4), (y * W + x0) * 4); } return { W, H: c.H, d }; }

/** Paints columns x0..x1 with the bar's ground (the glyph gone). */
export function paintOut(c, x0, x1) { const g = groundUnder(c, x0, x1), n = x1 - x0 + 1; for (let y = 0; y < c.H; y++) for (let x = 0; x < n; x++) for (let ch = 0; ch < 3; ch++) c.d[(y * c.W + x0 + x) * 4 + ch] = Math.round(g[(y * n + x) * 3 + ch]); }
/** Draws a cut glyph into a capture with its left column at x, in the colour `ink` ([r, g, b]). */
export function drawGlyph(c, g, x, ink) { for (let y = 0; y < Math.min(c.H, g.h); y++) for (let i = 0; i < g.w; i++) { const X = x + i; if (X < 0 || X >= c.W) continue; const a = g.cov[y * g.w + i]; if (a <= 0) continue; const p = (y * c.W + X) * 4; for (let ch = 0; ch < 3; ch++) c.d[p + ch] = Math.round(c.d[p + ch] * (1 - a) + ink[ch] * a); } }
/** The colour of full ink in a capture: the mean of its brightest (or darkest) flat pixels inside a glyph. */
export function inkColour(c, [a, b], light) { let best = null; for (let y = 8; y < c.H - 8; y++) for (let x = a; x <= b; x++) { const l = lum(c, x, y); if (!best || (light ? l > best.l : l < best.l)) best = { l, x, y }; } const p = (best.y * c.W + best.x) * 4; return [c.d[p], c.d[p + 1], c.d[p + 2]]; }
/** The same strip on another ground: every glyph's coverage redrawn in `ink` over a flat `ground` (a light bar or a dark
 *  one). The bar's own shading at its top and bottom edge, and coverage under a twentieth, are not ink. */
export function redraw(c, glyphs, ground, ink) { glyphs = glyphs.map((g) => ({ ...g, cov: g.cov.map((v, i) => { const y = (i / g.w) | 0; return v < 0.05 || y < 6 || y > g.h - 7 ? 0 : v; }) }));
  const d = new Uint8Array(c.W * c.H * 4); for (let i = 0; i < c.W * c.H; i++) { d[i * 4] = ground[0]; d[i * 4 + 1] = ground[1]; d[i * 4 + 2] = ground[2]; d[i * 4 + 3] = 255; }
  const o = { W: c.W, H: c.H, d }; for (const g of glyphs) drawGlyph(o, g, g.x0, ink); return o; }
export const clone = (c) => ({ W: c.W, H: c.H, d: new Uint8Array(c.d) });
/** Enlarges by whole pixels (no smoothing). */
export function zoom(c, k) { const d = new Uint8Array(c.W * k * c.H * k * 4); for (let y = 0; y < c.H * k; y++) for (let x = 0; x < c.W * k; x++) { const s = (((y / k) | 0) * c.W + ((x / k) | 0)) * 4, t = (y * c.W * k + x) * 4; d[t] = c.d[s]; d[t + 1] = c.d[s + 1]; d[t + 2] = c.d[s + 2]; d[t + 3] = c.d[s + 3]; } return { W: c.W * k, H: c.H * k, d }; }
