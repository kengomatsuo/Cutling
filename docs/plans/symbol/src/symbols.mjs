// Draws one symbol of the family at one weight and scale.
import { fan, tag, bounds, rrect, circle, paper } from "./geom.mjs";
import { params } from "./params.mjs";
const NO = { insert: false };
const P = (x, y) => new paper.Point(x, y);

function badge(parts, p) {
  const b = bounds(parts), B = p.badge;
  const c = P(b.right - B.r * p.badgeAt[0], b.bottom - B.r * p.badgeAt[1]);
  const cut = circle(c.x, c.y, B.r + B.gap);
  const kept = parts.map((q) => ({ ...q, item: q.item.subtract(cut, NO) })).filter((q) => q.item.pathData);
  const arm = (w, h) => rrect(c.x - w / 2, c.y - h / 2, w, h, B.arm * B.cap);
  const disc = circle(c.x, c.y, B.r).subtract(arm(B.plus, B.arm).unite(arm(B.arm, B.plus), NO), NO);
  return [...kept, { item: disc, layer: "badge" }];
}

export function draw(name, weight = "Regular", scale = "M") {
  const p = params(weight, scale);
  const style = name.includes("fill") ? "fill" : "outline";
  let parts;
  if (name.startsWith("cutling")) parts = fan(p, style);
  else throw new Error(`no symbol ${name}`);
  if (name.endsWith("badge.plus")) parts = badge(parts, p);
  return { p, parts, box: bounds(parts) };
}
