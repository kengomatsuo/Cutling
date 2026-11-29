// Draws one symbol at one weight and scale. A is the fan (the recommendation and the only family with templates);
// B (one tag) and D (sprout) are the other directions, drawn for the pictures.
import { fan, tag, bounds, rrect, circle, paper } from "./geom.mjs";
import { params } from "./params.mjs";
const NO = { insert: false };
const P = (x, y) => new paper.Point(x, y);

function badge(parts, p) {
  const b = bounds(parts), B = p.badge;
  const c = P(b.right - B.r * p.badgeAt[0], b.bottom - B.r * p.badgeAt[1]);
  const cut = circle(c.x, c.y, B.r + p.gap);
  const kept = parts.map((q) => ({ ...q, item: q.item.subtract(cut, NO) })).filter((q) => q.item.pathData);
  const arm = (w, h) => rrect(c.x - w / 2, c.y - h / 2, w, h, B.arm * 0.22);
  const disc = circle(c.x, c.y, B.r).subtract(arm(B.plus, B.arm).unite(arm(B.arm, B.plus), NO), NO);
  return [...kept, { item: disc, layer: "badge" }];
}

// Directions drawn for the sketch sheet only (set aside; see README).
function sprout(p, style) {
  const big = { ...p, w: p.w * 0.66, h: p.h * 0.66, r: p.r * 0.72, drop: p.drop * 0.78 }, small = { ...big, w: big.w * 0.86, h: big.h * 0.84, r: big.r * 0.86 };
  const leaf = (q, deg) => style === "outline" ? tag(q, deg).subtract(tag({ ...q, w: q.w - 2 * p.t, h: q.h - 2 * p.t, r: q.r - p.t, drop: q.drop - p.t }, deg), NO) : tag(q, deg);
  let right = leaf(big, 133);
  right = style === "outline" ? right.unite(circle(0, 0, p.dot * 0.9), NO) : right.subtract(circle(0, 0, p.hole * 0.9), NO);
  const sw = style === "fill" ? p.t * 1.25 : p.t;
  const stem = rrect(-sw / 2, big.drop * 0.5, sw, p.h * 0.56, sw);
  const left = leaf(small, 229).subtract(tag(big, 133, p.gap), NO).subtract(rrect(-sw / 2 - p.gap, 0, sw + 2 * p.gap, 200, 0), NO);
  return [{ item: right.unite(stem, NO), layer: 0 }, { item: left, layer: 1 }];
}
function ring(p, style) {
  const q = { ...p, w: p.w * 0.76, h: p.h * 0.84, r: p.r * 0.8, angles: [0, 26, -26], dot: 0.01, hole: p.hole * 0.85 };
  const parts = fan(q, style);
  const loop = circle(0, -9, 13).subtract(circle(0, -9, 13 - p.t * 0.8), NO).subtract(tag(q, 0, p.gap * 0.6), NO);
  return [...parts, { item: style === "outline" ? loop.unite(circle(0, 0, 5), NO) : loop, layer: 3 }];
}
function cring(p) {
  return fan({ ...p, w: 30, h: 56, r: 10, drop: -16, gap: 4, dot: 0.01, hole: 0.01, angles: [-315, -270, -225, -180, -135, -90, -45] }, "fill");
}
function cutTag(p) {
  const parts = fan({ ...p, w: p.w * 1.1, h: p.h * 1.1, r: p.r * 1.1, angles: [50] }, "fill");
  const blade = rrect(-70, 48, 140, 6, 0); blade.rotate(-72, P(0, 0));
  return [{ item: parts[0].item.subtract(blade, NO), layer: 0 }];
}

export function draw(name, weight = "Regular", scale = "M") {
  const p = params(weight, scale);
  const style = name.includes("fill") ? "fill" : "outline";
  let parts;
  if (name.startsWith("cutling")) parts = fan(p, style);
  else if (name.startsWith("tag")) { const k = 1.1; parts = fan({ ...p, w: p.w * k, h: p.h * k, r: p.r * k, angles: [p.angles[0]] }, style); }
  else if (name.startsWith("sprout")) parts = sprout(p, style);
  else if (name.startsWith("ring")) parts = ring(p, style);
  else if (name.startsWith("cring")) parts = cring(p);
  else if (name.startsWith("cut")) parts = cutTag(p);
  else throw new Error(`no symbol ${name}`);
  if (name.endsWith("badge.plus")) parts = badge(parts, p);
  return { p, parts, box: bounds(parts) };
}
