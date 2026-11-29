// Fails when direction A's drawing code holds a value spec.json lacks, uses a variable the file does not define,
// shows a string the app has no key for (printed as new), or puts text on a surface below 4.5:1.
//   bun check.mjs
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const css = readFileSync(join(HERE, "picker.css"), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
const js = readFileSync(join(HERE, "picker.js"), "utf8").replace(/\/\/.*$/gm, "");
let bad = 0;
const fail = (m) => { bad++; console.log("MISSING " + m); };

// 1. variables
const defined = new Set(["--m", "--chrome-h"]);
for (const [g, o] of Object.entries(S.tokens)) { if (g === "motion") continue; if (typeof o !== "object") defined.add(`--${g}`); else for (const k of Object.keys(o)) defined.add(`--${g}-${k}`); }
for (const th of ["light", "dark"]) for (const k of Object.keys(S.colors[th])) defined.add(`--c-${k}`);
const used = new Set([...css.matchAll(/var\((--[\w-]+)/g)].map((m) => m[1]));
for (const v of used) if (!defined.has(v)) fail(`variable ${v} is used in picker.css and not in spec.json`);
for (const k of Object.keys(S.colors.light)) if (!(k in S.colors.dark)) fail(`colour ${k} has no dark value`);

// 2. literals in the stylesheet: sizes and colours must come from the file
const cssAllowed = /^(0|1|100%|50%|45deg|400|500|600|-1|-0\.5)$/;
for (const m of css.matchAll(/(#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)|-?\d*\.?\d+(px|pt|em|rem|%|deg|ms|s)?)(?![\w-])/g)) {
  const before = css.slice(Math.max(0, m.index - 1), m.index);
  if (/[\w-]/.test(before)) continue;                       // part of a name, e.g. h2 or --x-2
  if (!cssAllowed.test(m[0])) fail(`picker.css literal ${m[0]}`);
}
// 3. numbers in the drawing code
for (const m of js.replace(/(["'`])(?:\\.|(?!\1).)*\1/gs, (q) => q.replace(/[0-9]/g, "")).matchAll(/(?<![\w.$])\d+\.?\d*(?![\w])/g)) {
  if (!/^(0|1|2)$/.test(m[0])) fail(`picker.js number ${m[0]}`);
}
// 4. strings: which the app already has
const strings = readFileSync(join(HERE, "../../../../Cutling/en.lproj/Localizable.strings"), "utf8");
const have = new Set([...strings.matchAll(/^"((?:[^"\\]|\\.)*)"\s*=/gm)].map((m) => m[1].replace(/\\"/g, '"')));
const fresh = Object.entries(S.strings).filter(([, v]) => !have.has(v) && !have.has(v.replace("…", "\\U2026")));
console.log(`strings: ${Object.keys(S.strings).length} drawn, ${Object.keys(S.strings).length - fresh.length} already in en.lproj/Localizable.strings, ${fresh.length} new:`);
for (const [k, v] of fresh) console.log(`  new string ${k}: "${v}"`);

// 5. contrast of text on its surface, the glass laid over white and over black
const parse = (c) => { const h = c.match(/^#(..)(..)(..)$/); if (h) return [parseInt(h[1], 16), parseInt(h[2], 16), parseInt(h[3], 16), 1]; const m = c.match(/rgba?\(([^)]+)\)/)[1].split(",").map(Number); return [m[0], m[1], m[2], m[3] ?? 1]; };
const over = (top, under) => { const [r, g, b, a] = parse(top), u = under; return [r * a + u[0] * (1 - a), g * a + u[1] * (1 - a), b * a + u[2] * (1 - a)]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
let worst = 99;
for (const th of ["light", "dark"]) {
  const C = S.colors[th];
  for (const backdrop of [[255, 255, 255], [0, 0, 0], [215, 154, 98], [127, 147, 173]]) {
    const glass = over(C.glass, backdrop);
    for (const k of ["label", "secondary", "accentText"]) { const r = ratio(over(C[k], glass), glass); worst = Math.min(worst, r); if (r < 4.5) fail(`${th} ${k} on glass over rgb(${backdrop}) is ${r.toFixed(2)}:1`); }
  }
  const acc = parse(C.accent).slice(0, 3);
  for (const k of ["onAccent", "onAccentSecondary"]) { const r = ratio(over(C[k], acc), acc); worst = Math.min(worst, r); if (r < 4.5) fail(`${th} ${k} on accent is ${r.toFixed(2)}:1`); }
}
console.log(`contrast: lowest text ratio ${worst.toFixed(2)}:1 (floor 4.5:1)`);
console.log(`frames: ${S.frames.length}; variables used ${used.size}, defined ${defined.size}`);
console.log(bad ? `FAIL: ${bad} missing` : "OK: every size, colour and variable direction A draws is in spec.json");
process.exit(bad ? 1 : 0);
