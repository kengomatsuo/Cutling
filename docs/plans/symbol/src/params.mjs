// Every number Cutling's symbol is drawn from. build.mjs reads only this file; spec.json is its printed form.
// Units are SF Symbols template units: the symbol typeset at 100 pt, cap height 70.459.
// Stroke, gap, corner, pin and tag box are Apple's own, measured on this Mac through AppKit by apple-cards.mjs from SF
// Pro's symbols at 1000 pt (nine weights, three scales): rectangle.portrait for the stroke, rectangle.portrait.on.
// rectangle.portrait.angled.fill for the gap, rectangle.portrait.fill for the corner, tag.fill and tag for the pin and
// the box; the badge by apple-badge.mjs from photo.badge.plus and folder.fill.badge.plus. `bun apple-cards.mjs` and
// `bun apple-badge.mjs` measure them again and fail if Apple's have moved; `bun match.mjs` measures the compiled
// symbol against them.

export const WEIGHTS = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"];
export const SCALES = ["S", "M", "L"];
export const CAP = 70.459;

/** Apple's stroke, per weight at each scale (the outline of rectangle.portrait). */
export const STROKE = {
  S: [2.2, 3.29, 5.42, 7.03, 8.31, 9.3, 10.59, 12.48, 14.16],
  M: [2.39, 3.61, 6.03, 7.85, 9.55, 10.86, 12.59, 15.1, 17.34],
  L: [2.54, 3.91, 6.61, 8.64, 10.72, 12.33, 14.44, 17.5, 19.98],
};
/** Apple's gap between a shape and the shape in front of it, per weight at each scale (the two cards of
 *  rectangle.portrait.on.rectangle.portrait.angled.fill, edge to edge). */
export const GAP = {
  S: [3.01, 3.6, 4.76, 5.64, 5.94, 6.17, 6.47, 6.91, 7.3],
  M: [3.61, 4.28, 5.6, 6.59, 7.05, 7.4, 7.88, 8.56, 9.16],
  L: [4.37, 5.12, 6.59, 7.7, 8.36, 8.86, 9.53, 10.5, 11.22],
};
/** Apple's card corner: the outer radius of rectangle.portrait, lanyardcard and both cards of rectangle.portrait.on.
 *  rectangle.portrait.angled (one number for all of them), per weight at each scale. It is a circular arc (the edge
 *  stays within 0.2 units of the circle). At Medium it is 1.44 strokes; a tag 60 wide carries it as 0.23 of its width,
 *  where the app icon's own tag corner is 0.26 of its width. */
export const CORNER = {
  S: [8.69, 9.11, 9.91, 10.53, 11.1, 11.55, 12.14, 12.99, 13.75],
  M: [10.94, 11.4, 12.32, 13.01, 13.76, 14.34, 15.11, 16.22, 17.21],
  L: [13.91, 14.43, 15.45, 16.22, 17.12, 17.82, 18.74, 20.06, 21.15],
};
/** Apple's pin: the diameter of the hole in tag.fill, which is also the dot in tag, per weight at each scale. */
export const PIN = {
  S: [7.24, 8.14, 9.88, 11.2, 11.6, 11.9, 12.3, 12.88, 13.4],
  M: [8.9, 9.91, 11.89, 13.38, 14.01, 14.5, 15.14, 16.06, 16.89],
  L: [11.06, 12.18, 14.38, 16.05, 16.97, 17.69, 18.62, 19.98, 20.99],
};
/** Apple's tag.fill: its ink box (width, height) per weight at each scale. The fan is sized to its diagonal (SIZE). */
export const APPLE_TAG = {
  S: [[82.6, 82.46], [83.39, 83.29], [84.95, 84.92], [86.14, 86.14], [87.66, 87.7], [88.84, 88.9], [90.39, 90.48], [92.64, 92.78], [94.64, 94.84]],
  M: [[105.07, 104.91], [105.98, 105.85], [107.75, 107.66], [109.08, 109.05], [111.03, 111.04], [112.51, 112.57], [114.48, 114.58], [117.32, 117.5], [119.87, 120.1]],
  L: [[135.24, 135], [136.25, 136.05], [138.22, 138.09], [139.71, 139.62], [141.95, 141.93], [143.66, 143.67], [145.91, 146], [149.2, 149.36], [151.95, 152.17]],
};
/** Apple's plus badge (photo.badge.plus, text.badge.plus, folder.fill.badge.plus: one badge), per weight at each scale,
 *  measured by apple-badge.mjs: the disc's diameter, the plus's length, its arm's thickness, and the clear gap the
 *  badge keeps from the shape behind it. The arm's ends are all but half circles: a corner of 0.46 of its thickness. */
export const BADGE = {
  d: { S: [36.54, 37.17, 38.42, 39.33, 39.83, 40.17, 40.67, 41.33, 41.92], M: [46.42, 47.13, 48.5, 49.58, 50.25, 50.75, 51.42, 52.33, 53.17], L: [59.54, 60.38, 61.96, 63.13, 63.96, 64.67, 65.54, 66.79, 67.83] },
  plus: { S: [23.75, 23.83, 24.25, 24.5, 25.08, 25.58, 26.17, 27.17, 27.92], M: [30.25, 30.42, 30.75, 31.08, 31.83, 32.42, 33.17, 34.25, 35.25], L: [38.92, 39.17, 39.5, 39.92, 40.67, 41.33, 42.17, 43.33, 44.42] },
  arm: { S: [3, 3.5, 4.42, 5.08, 5.58, 6, 6.5, 7.17, 7.75], M: [3.75, 4.17, 5.25, 6, 6.67, 7.17, 7.83, 8.83, 9.67], L: [4.5, 5.08, 6.25, 7.08, 7.92, 8.58, 9.42, 10.58, 11.58] },
  gap: { S: [3.05, 3.63, 4.77, 5.64, 5.76, 5.86, 5.98, 6.16, 6.32], M: [3.66, 4.32, 5.63, 6.6, 6.86, 7.05, 7.31, 7.68, 8.02], L: [4.45, 5.19, 6.63, 7.73, 8.17, 8.51, 8.96, 9.61, 10.05] },
  cap: 0.46,
};
/** Per scale: how far the drawing's small rules step (the least counter kept open, the least sliver kept), and Apple's side margin. */
export const SCALE = { S: { size: 0.8, stroke: 0.9, margin: 9.9 }, M: { size: 1, stroke: 1, margin: 12.5 }, L: { size: 1.27, stroke: 1.094, margin: 16 } };

/** The tag, as the centre line of its outline at Regular, medium scale: 1 : 1.71 outside at Medium, the app icon's long
 *  tag (365.6 by 628.8, 1 : 1.72). Its corners are Apple's card corner (CORNER), so it reads as a tag, not a pill. */
export const TAG = { w: 51.2, h: 94.4 };
/** The tag's size at each weight and scale, as a factor on TAG: solved by solve-size.mjs so the fan's ink box has the
 *  diagonal of Apple's tag.fill at the same weight and scale (APPLE_TAG). So the symbol is the optical size of Apple's
 *  own tag wherever it is set beside Apple's symbols, and gains size with weight as Apple's do. At the menu bar's
 *  14 pt Medium it is 15.0 by 16.1 pt: as tall as the tallest of Apple's glyphs there (the input source frame, 16.0). */
export const SIZE = {
  S: [0.7716, 0.7772, 0.7796, 0.7786, 0.7824, 0.7853, 0.7893, 0.7949, 0.7999],
  M: [0.9824, 0.9889, 0.9953, 0.9941, 0.9986, 1.0019, 1.0064, 1.0127, 1.0183],
  L: [1.2653, 1.2725, 1.2855, 1.2842, 1.2886, 1.2917, 1.296, 1.3023, 1.308],
};
/** The fan: three tags stand for the icon's four. The front tag leans 50 degrees, as the icon's does; the others step
 *  21 degrees so each shows a wedge with its own two corners at 14 pt, and the last stops at 8: a tag hanging straight
 *  lays its long side along the symbol's box, where it reads as cut off. */
export const FAN = { front: 50, step: 21, count: 3 };
/** Hierarchical levels, front tag first: the front tag is primary and both tags behind it secondary, the way Apple
 *  layers its own stacks of like things (person.3.fill, square.stack.3d.up.fill, square.3.layers.3d.down.right) and
 *  the way the menu bar's own layered glyph, the battery, is drawn: two levels. AppKit draws them at 1.000 and 0.502.
 *  A third, tertiary level (0.302) sank into the bar's ground at 14 pt and the fan read as one tag. */
export const LEVELS = ["primary", "secondary", "secondary"];
/** What AppKit draws those levels at (apple-cards.mjs measures it on Apple's symbols, match.mjs on ours). */
export const LEVEL_OPACITY = { primary: 1, secondary: 0.502, tertiary: 0.302 };

/** One weight and scale. `size` overrides SIZE (solve-size.mjs uses it). */
export function params(weight, scale = "M", size = null) {
  const i = WEIGHTS.indexOf(weight), sc = SCALE[scale];
  const t = STROKE[scale][i], gap = GAP[scale][i];
  const k = size ?? SIZE[scale][i];
  const wc = TAG.w * k, hc = TAG.h * k;
  const pin = PIN[scale][i] / 2;                                  // the pin: a dot in the outline, a hole in the fill, one size (Apple's tag and tag.fill)
  const clear = gap;                                              // between the dot and the tag's top stroke: Apple's gap between two shapes
  const dropC = t / 2 + pin + clear;                              // pin below the centre line of the top edge
  return {
    weight, scale, t, gap,
    // outer contour (shared by outline and fill)
    w: +(wc + t).toFixed(3), h: +(hc + t).toFixed(3), r: CORNER[scale][i], drop: +(dropC + t / 2).toFixed(3),
    dot: +pin.toFixed(3), hole: +pin.toFixed(3),
    angles: Array.from({ length: FAN.count }, (_, n) => +(FAN.front - n * FAN.step).toFixed(2)),
    // outline: a back tag's counter is kept where its mean width is at least this; a thinner one is drawn solid
    minCounter: +(4 * sc.stroke).toFixed(3),
    minArea: 60 * sc.size * sc.size,
    badge: { r: +(BADGE.d[scale][i] / 2).toFixed(3), plus: BADGE.plus[scale][i], arm: BADGE.arm[scale][i], gap: BADGE.gap[scale][i], cap: BADGE.cap },
    badgeAt: [0.3, 0.42],                                        // badge centre, in badge radii in from the ink box's right and bottom
    margin: sc.margin,
  };
}
