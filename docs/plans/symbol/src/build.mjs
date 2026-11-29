// Writes everything drawn from params.mjs:
//   ../templates/<name>.svg                      SF Symbols templates, 9 weights by 3 scales
//   ../Symbols/<name>.symbolset/                 the same file with Contents.json, ready for an asset catalog
//   ../action-icon/AppIcon.svg                   the action extension's icon art (cutling, Regular, black on clear, 1024)
//   spec.json                                    every number (params per weight and scale, ink boxes, margins)
//   glyphs.js                                    path data for the mock pages
//   bun build.mjs
import { draw } from "./symbols.mjs";
import { round, paper } from "./geom.mjs";
import { params, WEIGHTS, SCALES, CAP, STROKE, GAP, CORNER, PIN, APPLE_TAG, BADGE, SCALE, SIZE, TAG, FAN, LEVELS, LEVEL_OPACITY } from "./params.mjs";
import { writeFileSync, mkdirSync } from "node:fs";

export const FAMILY = ["cutling", "cutling.fill", "cutling.badge.plus", "cutling.fill.badge.plus"];
const COL = [559.711, 856.422, 1153.13, 1449.84, 1746.56, 2043.27, 2339.98, 2636.69, 2933.4];
const BASE = { S: 696, M: 1126, L: 1556 };
const f = (n) => +n.toFixed(3);

/** One variant placed for the template: ink box's left edge on the left margin, its middle on the cap height's middle. */
export function placed(name, weight, scale) {
  const { p, parts, box } = draw(name, weight, scale);
  const dx = p.margin - box.x, dy = -CAP / 2 - box.center.y;
  const order = (l) => (l === "badge" ? 3 : 2 - l);            // file order is bottom to top: back tag, middle tag, front tag, badge
  const layers = parts.map((q) => { const c = q.item.clone({ insert: false }); c.translate(new paper.Point(dx, dy)); return { layer: order(q.layer), d: round(c.pathData) }; }).sort((a, b) => a.layer - b.layer);
  return { p, layers, inkW: f(box.width), inkH: f(box.height), advance: f(box.width + 2 * p.margin), pin: [f(dx), f(dy)] };
}

const HIER = [LEVELS[2], LEVELS[1], LEVELS[0], "primary"];        // file order, bottom to top: back tag, middle tag, front tag, badge
const cls = (l) => `monochrome-${l} multicolor-${l}:tintColor hierarchical-${l}:${HIER[l]}`;

function template(name) {
  const txt = (x, y, s, extra = "") => `  <text style="stroke:none;fill:black;font-family:sans-serif;font-size:13;${extra}" transform="matrix(1 0 0 1 ${x} ${y})">${s}</text>`;
  const notes = [`  <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>`,
    `  <line style="fill:none;stroke:black;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="292" y2="292"/>`,
    txt(263, 322, "Weight/Scale Variations", "font-weight:bold;"),
    ...WEIGHTS.map((w, i) => txt(COL[i], 322, w, "text-anchor:middle;")),
    `  <line style="fill:none;stroke:black;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="1903" y2="1903"/>`,
    txt(263, 1953, "Design Variations", "font-weight:bold;"),
    txt(263, 1971, "Symbols are supported in up to nine weights and three scales."),
    txt(263, 1989, "For optimal layout with text and other symbols, vertically align"),
    txt(263, 2007, "symbols with the adjacent text."),
    txt(776, 1953, "Margins", "font-weight:bold;"),
    txt(776, 1971, "Leading and trailing margins on the left and right side of each symbol"),
    txt(776, 1989, "can be adjusted by modifying the x-location of the margin guidelines."),
    txt(1289, 1953, "Drawn by", "font-weight:bold;"),
    txt(1289, 1971, "docs/plans/symbol/src/build.mjs from params.mjs. Edit the numbers there, not this file."),
    `  <text id="template-version" style="stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end;" transform="matrix(1 0 0 1 3036 1933)">Template v.3.0</text>`,
    txt(3036, 1951, "Requires Xcode 13 or greater", "text-anchor:end;"),
    `  <text id="descriptive-name" style="stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end;" transform="matrix(1 0 0 1 3036 1969)">${name}</text>`,
    txt(3036, 1987, "Typeset at 100 points", "text-anchor:end;"),
    txt(263, 726, "Small"), txt(263, 1156, "Medium"), txt(263, 1586, "Large")];
  const guides = [], symbols = [], spec = {};
  for (const s of SCALES) {
    const y = BASE[s];
    guides.push(`  <line id="Baseline-${s}" style="fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="${y}" y2="${y}"/>`,
      `  <line id="Capline-${s}" style="fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="${f(y - CAP)}" y2="${f(y - CAP)}"/>`);
  }
  for (const s of SCALES) WEIGHTS.forEach((w, i) => {
    const v = placed(name, w, s), x0 = f(COL[i] - v.advance / 2), y = BASE[s];
    const m = (id, x) => `  <line id="${id}-margin-${w}-${s}" style="fill:none;stroke:#00AEEF;stroke-width:0.5;opacity:1.0;" x1="${x}" x2="${x}" y1="${f(y - CAP - 24.756)}" y2="${f(y + 24.121)}"/>`;
    guides.push(m("left", x0), m("right", f(x0 + v.advance)));
    symbols.push(`  <g id="${w}-${s}" transform="matrix(1 0 0 1 ${x0} ${y})">\n${v.layers.map((l) => `   <path class="${cls(l.layer)}" d="${l.d}"/>`).join("\n")}\n  </g>`);
    spec[`${w}-${s}`] = { stroke: v.p.t, gap: v.p.gap, tag: { w: v.p.w, h: v.p.h, cornerRadius: v.p.r, cornerPerStroke: +(v.p.r / v.p.t).toFixed(3), pinBelowTop: v.p.drop }, pin: +(2 * v.p.dot).toFixed(3), angles: v.p.angles, minCounter: v.p.minCounter,
      badge: name.endsWith("badge.plus") ? v.p.badge : undefined, ink: [v.inkW, v.inkH], diagonal: f(Math.hypot(v.inkW, v.inkH)), margin: v.p.margin, advance: v.advance, layers: v.layers.length };
  });
  const svg = `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE svg
PUBLIC "-//W3C//DTD SVG 1.1//EN"
       "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="3300" height="2200">
 <!--Cutling's own symbol "${name}": point size 100, drawn by docs/plans/symbol/src/build.mjs-->
 <g id="Notes">
${notes.join("\n")}
 </g>
 <g id="Guides">
${guides.join("\n")}
 </g>
 <g id="Symbols">
${symbols.join("\n")}
 </g>
</svg>
`;
  return { svg, spec };
}

if (import.meta.main) {
  const spec = { units: "SF Symbols template units: the symbol typeset at 100 pt, cap height 70.459", weights: WEIGHTS, measuredFromApple: { stroke: STROKE, gap: GAP, corner: CORNER, pin: PIN, tagFillBox: APPLE_TAG, badge: BADGE, scale: SCALE, levelOpacity: LEVEL_OPACITY }, size: SIZE, tag: TAG, fan: FAN, levels: { frontTag: LEVELS[0], middleTag: LEVELS[1], backTag: LEVELS[2], badge: "primary" }, symbols: {} };
  mkdirSync("../templates", { recursive: true });
  for (const name of FAMILY) {
    const t = template(name);
    writeFileSync(`../templates/${name}.svg`, t.svg);
    mkdirSync(`../Symbols/${name}.symbolset`, { recursive: true });
    writeFileSync(`../Symbols/${name}.symbolset/${name}.svg`, t.svg);
    writeFileSync(`../Symbols/${name}.symbolset/Contents.json`, JSON.stringify({ info: { author: "xcode", version: 1 }, properties: { "symbol-rendering-intent": "hierarchical" }, symbols: [{ filename: `${name}.svg`, idiom: "universal" }] }, null, 2) + "\n");
    spec.symbols[name] = t.spec;
  }
  writeFileSync("../Symbols/Contents.json", JSON.stringify({ info: { author: "xcode", version: 1 }, properties: { "provides-namespace": false } }, null, 2) + "\n");
  writeFileSync("spec.json", JSON.stringify(spec, null, 1) + "\n");

  // the action extension's icon: the outline at Regular (the weight measured in iOS 27's toolbar), black on clear, 1024 square
  { const { parts, box } = draw("cutling", "Regular", "M"); const k = 800 / Math.max(box.width, box.height);
    const tx = 512 - box.center.x * k, ty = 512 - box.center.y * k;
    mkdirSync("../action-icon", { recursive: true });
    writeFileSync("../action-icon/AppIcon.svg", `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><title>Cutling</title><g transform="translate(${f(tx)} ${f(ty)}) scale(${f(k)})">${parts.map((q) => `<path d="${round(q.item.pathData)}"/>`).join("")}</g></svg>\n`); }

  // glyphs for the pictures: ink-box-centred path data per symbol and weight (medium scale; S for the small rows)
  const G = {};
  const add = (name, weight, scale = "M") => { const { p, parts, box } = draw(name, weight, scale);
    G[`${name}@${weight}${scale === "M" ? "" : "-" + scale}`] = { w: f(box.width), h: f(box.height), stroke: p.t, layers: parts.map((q) => { const c = q.item.clone({ insert: false }); c.translate(new paper.Point(-box.center.x, -box.center.y)); return { layer: q.layer, d: round(c.pathData) }; }) }; };
  for (const n of FAMILY) for (const w of WEIGHTS) add(n, w);
  for (const n of FAMILY) for (const w of WEIGHTS) { add(n, w, "S"); add(n, w, "L"); }
  writeFileSync("glyphs.js", "// Written by build.mjs: do not edit.\nwindow.GLYPHS = " + JSON.stringify(G) + ";\n");
  console.log(`templates: ${FAMILY.join(", ")}; glyphs: ${Object.keys(G).length}`);
  process.exit(0);
}
