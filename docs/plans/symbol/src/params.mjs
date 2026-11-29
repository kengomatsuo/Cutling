// Every number Cutling's symbol is drawn from. build.mjs reads only this file; spec.json is its printed form.
// Units are SF Symbols template units: the symbol typeset at 100 pt, cap height 70.459.
// Stroke, gap and badge sizes are Apple's own, measured on this Mac from SF Pro's symbols at 100 pt
// (measure.swift, measure-gap.swift): square / rectangle.portrait for stroke, rectangle.portrait.on.rectangle.
// portrait.angled.fill for the gap, folder.fill.badge.plus for the badge.

export const WEIGHTS = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"];
export const SCALES = ["S", "M", "L"];
export const CAP = 70.459;

/** Apple's stroke at medium scale, per weight. */
export const STROKE = [2.38, 3.62, 6.0, 7.88, 9.5, 10.88, 12.62, 15.12, 17.38];
/** Apple's gap between a shape and the shape in front of it, per weight. */
export const GAP = [3.5, 4.17, 5.5, 6.5, 6.95, 7.3, 7.75, 8.4, 9.03];
/** Apple's plus badge, per weight: disc diameter, plus length, plus arm thickness. */
export const BADGE = { d: [46.5, 47.2, 48.7, 49.5, 50.3, 50.7, 51.5, 52.3, 53.2], plus: [30.2, 30.3, 30.7, 31.0, 31.8, 32.3, 33.2, 34.2, 35.3], arm: [6.8, 7.3, 8.5, 9.3, 10.2, 10.7, 11.3, 12.3, 13.2] };
/** Apple's scale steps: the drawing is 0.80 and 1.27 of medium, its stroke 0.90 and 1.094, its side margin 9.9 / 12.5 / 16. */
export const SCALE = { S: { size: 0.8, stroke: 0.9, margin: 9.9 }, M: { size: 1, stroke: 1, margin: 12.5 }, L: { size: 1.27, stroke: 1.094, margin: 16 } };

/** The tag, as the centre line of its outline at Regular, medium scale: about 1 : 1.74 outside, the app icon's long
 *  tag (365.5 by 628.8, 1 : 1.72). Its ends are half circles where the icon's are rounded corners: at 13 pt a corner
 *  and the short straight between two corners read as a cut, a half circle never does. */
export const TAG = { w: 52, h: 96 };   // the corner radius is half the width: each end is one half circle
/** The fan: three tags stand for the icon's four, 23 degrees apart (the icon's are 10) so each back tag shows its own
 *  round end and keeps flat pixels of its own opacity at 13 pt. The front tag leans 54 degrees (the icon's leans 50)
 *  so the last tag can stop at 8: a tag hanging straight lays its long side along the symbol's box, where it reads
 *  as cut off. The step is the same at every weight for the same reason. */
export const FAN = { front: 54, step: 23, count: 3 };

export function params(weight, scale = "M") {
  const i = WEIGHTS.indexOf(weight), sc = SCALE[scale];
  const t = STROKE[i] * sc.stroke;
  const tm = STROKE[i];
  // Apple's outlines keep their centre line almost fixed and thicken both ways, drawing in a little as they gain weight
  const k = sc.size * (1 - 0.003 * (tm - STROKE[3]));
  const wc = TAG.w * k, hc = TAG.h * k;
  const dot = (4.3 + 0.21 * tm) * sc.stroke;                     // outline: the pin, a solid dot
  const clear = (4.2 - 0.1 * tm) * sc.stroke;                    // counter between the dot and the tag's top stroke
  const dropC = t / 2 + dot + clear;                             // pin below the centre line of the top edge
  const step = FAN.step;
  return {
    weight, scale, t: +t.toFixed(3), gap: +(GAP[i] * sc.stroke).toFixed(3),
    // outer contour (shared by outline and fill)
    w: +(wc + t).toFixed(3), h: +(hc + t).toFixed(3), r: +((wc + t) / 2).toFixed(3), drop: +(dropC + t / 2).toFixed(3),
    dot: +dot.toFixed(3), hole: +((7.0 - 0.03 * tm) * (0.55 + 0.45 * sc.size)).toFixed(3),
    angles: Array.from({ length: FAN.count }, (_, n) => +(FAN.front - n * step).toFixed(2)),
    // outline: a back tag's counter is kept where it is at least this wide; a thinner one is drawn solid
    minCounter: +(3 * sc.stroke).toFixed(3),
    minArea: 60 * sc.size * sc.size,
    badge: { r: +(BADGE.d[i] / 2 * (0.5 + 0.5 * sc.size)).toFixed(3), plus: +(BADGE.plus[i] * (0.5 + 0.5 * sc.size)).toFixed(3), arm: +(BADGE.arm[i] * sc.stroke).toFixed(3) },
    badgeAt: [0.3, 0.42],                                        // badge centre, in badge radii in from the ink box's right and bottom
    margin: sc.margin,
  };
}
