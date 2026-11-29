// Sets the new symbol into the real captures of the two Mac windows that draw it (the welcome window's first row,
// 22 pt Regular, and the menu bar hint's tile, 14 pt Medium; both hierarchical), where today's symbol is: finds
// today's glyph by its colour, paints it out with the ground beside it, and draws AppKit's render of the new one
// centred where SwiftUI centres the image. Measures the glyph against the Apple symbols in the same rows, and that
// its ink stays clear of its frame. Writes real/<window>-<light|dark>-after.png and win.data.js.
//   bun window-shoot.mjs
// The captures in real/ are of the app as built today (welcome-*.png, hint-*.png, 2 pixels per point).
import { loadPng, writePng, groundUnder, clone, PX } from "./bar.mjs";
import { render } from "./fit.mjs";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, cpSync, rmSync, readdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
const here = import.meta.dir, root = join(here, ".."), repo = join(root, "..", "..", ".."), real = join(here, "real");
const sh = (cmd, args, opt = {}) => { const r = spawnSync(cmd, args, { encoding: "utf8", ...opt }); if (r.status) throw new Error(`${cmd} ${args.join(" ")}\n${r.stderr}`); return r.stdout; };
const SHIPPED = "2b23780b8";                              // the commit whose symbol the app was running when the captures were taken
const tmp = mkdtempSync(join(tmpdir(), "cutling-win-"));
const compile = (name, sets) => { const cat = join(tmp, name + ".xcassets"), out = join(tmp, name); mkdirSync(cat); mkdirSync(out); writeFileSync(join(cat, "Contents.json"), `{"info":{"author":"xcode","version":1}}`); sets(cat);
  sh("xcrun", ["actool", "--compile", out, "--platform", "macosx", "--minimum-deployment-target", "14.0", cat]); return join(out, "Assets.car"); };
const carNew = compile("new", (cat) => { for (const d of readdirSync(join(root, "Symbols")).filter((d) => d.endsWith(".symbolset"))) cpSync(join(root, "Symbols", d), join(cat, d), { recursive: true }); });
const carHead = compile("head", (cat) => { const d = join(cat, "cutling.fill.symbolset"); mkdirSync(d); for (const f of ["Contents.json", "cutling.fill.svg"]) writeFileSync(join(d, f), sh("git", ["-C", repo, "show", `${SHIPPED}:Cutling/Assets.xcassets/cutling.fill.symbolset/${f}`], { maxBuffer: 1 << 26 })); });

const SURF = { welcome: { pt: 22, weight: "Regular", frame: 28, neighbours: [["command", "command"], ["tray.and.arrow.down.fill", "tray.and.arrow.down.fill"]] }, hint: { pt: 14, weight: "Medium", frame: 26 } };
const R = {};
for (const [k, s] of Object.entries(SURF)) { for (const m of render([{ id: `new_${k}`, src: "car", name: "cutling.fill", pt: s.pt, weight: s.weight, mode: "hier", inPoints: true }], carNew)) R[m.id] = m;
  for (const m of render([{ id: `head_${k}`, src: "car", name: "cutling.fill", pt: s.pt, weight: s.weight, mode: "hier", inPoints: true }], carHead)) R[m.id] = m;
  for (const m of render((s.neighbours ?? []).map(([id, name]) => ({ id: `sf_${id}`, name, pt: s.pt, weight: s.weight, mode: "mono", inPoints: true })))) R[m.id] = m; }
/** Ink box of an AppKit render in pixels, any ink over a quarter of full. */
const inkOf = (m) => { let x0 = m.w, x1 = -1, y0 = m.h, y1 = -1; for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) if (m.a[y * m.w + x] > 64) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } return { x0, x1, y0, y1, w: (x1 - x0 + 1) / PX, h: (y1 - y0 + 1) / PX }; };
const px = (c, x, y) => { const i = (y * c.W + x) * 4; return [c.d[i], c.d[i + 1], c.d[i + 2]]; };
/** Boxes of connected pixels that pass `is`, inside a rectangle, largest first. */
function blobs(c, [X0, Y0, X1, Y1], is) { const w = X1 - X0, h = Y1 - Y0, lab = new Uint8Array(w * h), out = [];
  for (let i = 0; i < w * h; i++) { if (lab[i] || !is(px(c, X0 + i % w, Y0 + ((i / w) | 0)))) continue; let x0 = w, x1 = -1, y0 = h, y1 = -1, n = 0; const q = [i]; lab[i] = 1;
    while (q.length) { const p = q.pop(), x = p % w, y = (p - x) / w; n++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
      for (let dy = -3; dy <= 3; dy++) for (let dx = -3; dx <= 3; dx++) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const j = Y * w + X; if (!lab[j] && is(px(c, X0 + X, Y0 + Y))) { lab[j] = 1; q.push(j); } } }
    if (n > 30) out.push({ x0: X0 + x0, x1: X0 + x1, y0: Y0 + y0, y1: Y0 + y1, n }); }
  return out; }
/** Replaces the glyph in box `b` (its pixels pass `is`) with AppKit's render `mNew`, centred where `mOld`'s image was. */
function replace(c, b, mOld, mNew, is) { const out = clone(c), io = inkOf(mOld), pad = 5;
  // the strongest pixel of today's glyph is its ink colour
  let ink = null, best = -1; for (let y = b.y0; y <= b.y1; y++) for (let x = b.x0; x <= b.x1; x++) { const p = px(c, x, y); if (!is(p)) continue; const s = is(p); if (s > best) { best = s; ink = p; } }
  // ground: the columns beside the glyph, row by row, on a band of the window
  const y0 = b.y0 - pad, y1 = b.y1 + pad, x0 = b.x0 - pad, x1 = b.x1 + pad, band = { W: c.W, H: y1 - y0 + 1, d: c.d.subarray(y0 * c.W * 4, (y1 + 1) * c.W * 4) }, g = groundUnder(band, x0, x1), n = x1 - x0 + 1;
  for (let y = 0; y < band.H; y++) for (let x = 0; x < n; x++) for (let ch = 0; ch < 3; ch++) out.d[((y0 + y) * c.W + x0 + x) * 4 + ch] = Math.round(g[(y * n + x) * 3 + ch]);
  // today's image: its ink box is b; SwiftUI centres the image in its frame, so the new image takes the same centre
  const cx = b.x0 - io.x0 + mOld.w / 2, cy = b.y0 - io.y0 + mOld.h / 2, left = Math.round(cx - mNew.w / 2), top = Math.round(cy - mNew.h / 2);
  for (let y = 0; y < mNew.h; y++) for (let x = 0; x < mNew.w; x++) { const a = mNew.a[y * mNew.w + x] / 255; if (!a) continue; const p = ((top + y) * c.W + left + x) * 4; for (let ch = 0; ch < 3; ch++) out.d[p + ch] = Math.round(out.d[p + ch] * (1 - a) + ink[ch] * a); }
  const inew = inkOf(mNew);
  return { out, ink, frameCentre: [cx / PX, cy / PX], glyph: [(left + inew.x0) / PX, (top + inew.y0) / PX, inew.w, inew.h], image: [left / PX, top / PX, mNew.w / PX, mNew.h / PX] }; }

const D = { welcome: {}, hint: {} }, green = (p) => (p[1] - p[0] > 28 && p[1] - p[2] > 4 ? p[1] - p[0] : 0);
for (const theme of ["light", "dark"]) {
  { const c = loadPng(join(real, `welcome-${theme}.png`)), s = SURF.welcome;
    // the three feature glyphs are the accent green, in a column left of the text
    const col = blobs(c, [150, 480, 290, c.H - 300], green).sort((p, q) => p.y0 - q.y0).slice(0, 3); if (col.length < 3) throw new Error(`welcome ${theme}: found ${col.length} feature glyphs, expected 3`);
    const r = replace(c, col[0], R.head_welcome, R.new_welcome, green); writePng(join(real, `welcome-${theme}-after.png`), c.W, c.H, r.out.d);
    const box = (b) => [(b.x1 - b.x0 + 1) / PX, (b.y1 - b.y0 + 1) / PX], frame = s.frame;
    D.welcome[theme] = { before: `real/welcome-${theme}.png`, after: `real/welcome-${theme}-after.png`, size: [c.W / PX, c.H / PX], crop: [col[0].x0 / PX - 24, col[0].y0 / PX - 16, 440, (col[2].y1 - col[0].y0) / PX + 50], zoomCrop: [col[0].x0 / PX - 10, col[0].y0 / PX - 8, 46, (col[1].y1 - col[0].y0) / PX + 16],
      today: box(col[0]), glyph: r.glyph, image: r.image, frame: [r.frameCentre[0] - frame / 2, r.frameCentre[1] - frame / 2, frame, frame],
      clear: [+(r.glyph[0] - (r.frameCentre[0] - frame / 2)).toFixed(2), +(r.glyph[1] - (r.frameCentre[1] - frame / 2)).toFixed(2), +((r.frameCentre[0] + frame / 2) - (r.glyph[0] + r.glyph[2])).toFixed(2), +((r.frameCentre[1] + frame / 2) - (r.glyph[1] + r.glyph[3])).toFixed(2)],
      neighbours: s.neighbours.map(([id, name], i) => ({ name, captured: box(col[i + 1]), appKit: [inkOf(R[`sf_${id}`]).w, inkOf(R[`sf_${id}`]).h] })) }; }
  { const c = loadPng(join(real, `hint-${theme}.png`)), s = SURF.hint;
    // the tile is the brand green square at the left; the glyph is the light ink inside it
    const tile = blobs(c, [0, 0, 160, c.H], (p) => (p[1] - p[0] > 60 ? 1 : 0))[0]; if (!tile) throw new Error(`hint ${theme}: no tile`);
    const light = (p) => (p[0] > 150 && p[1] > 185 && p[2] > 150 && Math.min(p[0], p[2]) > p[1] - 90 ? p[0] + p[1] + p[2] : 0);
    const g = blobs(c, [tile.x0 + 3, tile.y0 + 3, tile.x1 - 2, tile.y1 - 2], light)[0]; if (!g) throw new Error(`hint ${theme}: no glyph in the tile`);
    const r = replace(c, g, R.head_hint, R.new_hint, light); writePng(join(real, `hint-${theme}-after.png`), c.W, c.H, r.out.d);
    const tb = [tile.x0 / PX, tile.y0 / PX, (tile.x1 - tile.x0 + 1) / PX, (tile.y1 - tile.y0 + 1) / PX];
    D.hint[theme] = { before: `real/hint-${theme}.png`, after: `real/hint-${theme}-after.png`, size: [c.W / PX, c.H / PX], tile: tb, today: [(g.x1 - g.x0 + 1) / PX, (g.y1 - g.y0 + 1) / PX], glyph: r.glyph, image: r.image,
      clear: [+(r.glyph[0] - tb[0]).toFixed(2), +(r.glyph[1] - tb[1]).toFixed(2), +(tb[0] + tb[2] - r.glyph[0] - r.glyph[2]).toFixed(2), +(tb[1] + tb[3] - r.glyph[1] - r.glyph[3]).toFixed(2)] }; }
}
D.config = SURF;
writeFileSync(join(here, "win.data.js"), "// Written by window-shoot.mjs from the captures in real/: do not edit.\nwindow.WIN = " + JSON.stringify(D, null, 1) + ";\n");
for (const t of ["light", "dark"]) { const w = D.welcome[t], h = D.hint[t];
  console.log(`welcome, ${t}: today's glyph ${w.today.join(" x ")} pt; new ${w.glyph[2]} x ${w.glyph[3]} pt in the ${SURF.welcome.frame} pt frame, clear left ${w.clear[0]} top ${w.clear[1]} right ${w.clear[2]} bottom ${w.clear[3]}; ` + w.neighbours.map((n) => `${n.name} ${n.captured.join(" x ")} (AppKit ${n.appKit.join(" x ")})`).join(", "));
  console.log(`hint, ${t}: tile ${h.tile[2]} x ${h.tile[3]} pt; today's glyph ${h.today.join(" x ")}; new ${h.glyph[2]} x ${h.glyph[3]} pt, clear left ${h.clear[0]} top ${h.clear[1]} right ${h.clear[2]} bottom ${h.clear[3]}`); }
rmSync(tmp, { recursive: true, force: true });
