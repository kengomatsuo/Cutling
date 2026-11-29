// Cutling's symbol, drawn as geometry: every direction is a function of one parameter set (stroke, gap, tag size,
// angles), so the same code draws the sketch sheet, the mock pages and the SF Symbols templates.
// Units are SF Symbols template units (100 pt design size; cap height 70.459). Origin = the pin.
import paper from "paper/dist/paper-core.js";
paper.setup(new paper.Size(400, 400));
const { Path, CompoundPath, Point } = paper;

const NO = { insert: false };
export const rrect = (x, y, w, h, r) => new Path.Rectangle({ point: [x, y], size: [w, h], radius: Math.max(0.01, Math.min(r, w / 2, h / 2)), ...NO });
export const circle = (cx, cy, r) => new Path.Circle({ center: [cx, cy], radius: r, ...NO });
const sub = (a, b) => a.subtract(b, NO);
const uni = (a, b) => a.unite(b, NO);

/** One tag: a long tag with Apple's card corner at each of its four corners (`r`, from params: the outer radius of
 *  rectangle.portrait at the same weight and scale), hung from the pin (origin) `drop` below its top, turned
 *  counter-clockwise by `deg` about the pin (the app icon's tags are turned 20, 30, 40 and 50 degrees), grown by `grow`
 *  (negative for the inside of a stroke). Each end is a short straight between two corners, as on the icon's tags:
 *  that straight is what makes it a tag and not a pill. No tag is drawn upright, so no straight lies along the
 *  symbol's box, where it would read as cut off (check.mjs measures the longest flat run along the box). */
export function tag(p, deg, grow = 0) {
  const s = rrect(-p.w / 2 - grow, -p.drop - grow, p.w + 2 * grow, p.h + 2 * grow, p.r + grow);
  s.rotate(-deg, new Point(0, 0));
  return s;
}

/** Drops slivers too small to draw (a back tag's edge showing for a few units beside the pin). */
function tidy(item, minArea) {
  const parts = item.children ? item.children.slice() : [item];
  const keep = [];
  // group children into outer shapes with their holes: paper keeps holes as children with opposite winding
  const outers = parts.filter((c) => c.clockwise === parts[0].clockwise);
  const holes = parts.filter((c) => c.clockwise !== parts[0].clockwise);
  for (const o of outers) {
    const mine = holes.filter((h) => o.contains(h.firstSegment.point) || o.contains(h.interiorPoint));
    const area = Math.abs(o.area) - mine.reduce((a, h) => a + Math.abs(h.area), 0);
    if (area >= minArea) keep.push(o, ...mine);
  }
  return new CompoundPath({ children: keep.map((k) => k.clone(NO)), ...NO });
}

const pieces = (item) => (item.children ? item.children.slice() : [item]).filter((c) => c.segments && c.segments.length > 1);

/** The fan: `angles[0]` is the front tag. style "outline" strokes each tag and stops the back ones a gap short of
 *  the tag in front; a back tag's counter is kept only where it is wide enough to stay open (`minCounter`, its mean
 *  width), so a sliver too thin for two strokes is drawn solid. style "fill" makes the front tag solid with the pin hole cut out
 *  and the back tags solid. Returns [{ item, layer }], layer 0 the front tag, 1 and 2 the tags behind. */
export function fan(p, style = "outline") {
  const out = [];
  let cover = null;                                   // everything in front, grown by the gap
  p.angles.forEach((deg, i) => {
    let shape = tag(p, deg);
    const inner = tag(p, deg, -p.t);
    if (style === "outline" && i === 0) shape = uni(sub(shape, inner), circle(0, 0, p.dot));
    else if (style === "fill" && i === 0) shape = sub(shape, circle(0, 0, p.hole));
    if (cover) {
      shape = tidy(sub(shape, cover), p.minArea ?? 30);
      if (style === "outline") for (const c of pieces(sub(inner, cover))) {
        const area = Math.abs(c.area), thick = 2 * area / c.length;      // mean width of the counter
        if (thick >= (p.minCounter ?? 3) && area >= (p.minArea ?? 30)) shape = sub(shape, c);
      }
    }
    const grown = tag(p, deg, p.gap);
    cover = cover ? uni(cover, grown) : grown;
    if (shape.pathData) out.push({ layer: i, item: shape });
  });
  return out;
}

/** The single tag (direction B). */
export function single(p, style = "outline") {
  return fan({ ...p, angles: [p.angles[0]] }, style);
}

export function bounds(parts) {
  let b = null;
  for (const q of parts) b = b ? b.unite(q.item.bounds) : q.item.bounds.clone();
  return b;
}

/** Moves the parts so their ink box is centred on (cx, cy); returns path data only. */
export function centred(parts, cx = 0, cy = 0) {
  const b = bounds(parts);
  const dx = cx - b.center.x, dy = cy - b.center.y;
  return { w: b.width, h: b.height, pin: [dx, dy], parts: parts.map((q) => { const c = q.item.clone(NO); c.translate(new Point(dx, dy)); return { d: round(c.pathData), layer: q.layer }; }) };
}

export const round = (d) => d.replace(/-?\d+\.\d+(e-?\d+)?/g, (n) => String(+(+n).toFixed(3)));
export { paper };
