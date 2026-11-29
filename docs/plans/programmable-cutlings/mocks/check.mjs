// Prints what Cutling's own drawing (prog.css, prog.js, flows.js) uses that no spec holds: a size or colour written as a
// literal, a variable or a string key that does not exist, a number in the drawing code. Checks that every string shown
// on every use is a phrase, that new text reads at 4.5:1, and that each place has its three kinds of picture.
// Scenery (stage.*) is not read.      bun check.mjs
import { readFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
const read = (p) => JSON.parse(readFileSync(join(HERE, p), "utf8"));
const M = read("spec.json"), S = read("../../smart-fill-ins/mocks/spec.json"), P = read("../../mac-picker/mocks/spec.json"), W = read("../../mac-windows/mocks/spec.json");
const css = readFileSync(join(HERE, "prog.css"), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
const js = readFileSync(join(HERE, "prog.js"), "utf8").replace(/\/\/.*$/gm, ""), flows = readFileSync(join(HERE, "flows.js"), "utf8");
let bad = 0;
const fail = (m) => { bad++; console.log("MISSING " + m); };

// 1. variables: the page's (picker, smart fill-ins, this spec) and, under .med, the Mac windows'
const defined = new Set(["--m"]);
const add = (prefix, group) => { for (const [g, o] of Object.entries(group)) { if (["motion", "about", "colors"].includes(g)) continue; if (typeof o !== "object") defined.add(`--${prefix}${g}`); else for (const k of Object.keys(o)) defined.add(`--${prefix}${g}-${k}`); } };
add("", P.tokens); add("", S.tokens); add("", M.tokens); add("", W.tokens); add("kb-", S.kb); add("kb-", M.kb); add("ios-", S.ios); add("ios-", M.ios);
for (const th of ["light", "dark"]) for (const k of [...Object.keys(P.colors[th]), ...Object.keys(S.colors[th]), ...Object.keys(M.colors[th]), ...Object.keys(W.colors[th])]) defined.add(`--c-${k}`);
for (const k of [...Object.keys(S.kb.colors.light), ...Object.keys(M.kb.colors.light)]) defined.add(`--k-${k}`);
for (const k of [...Object.keys(S.ios.colors.light), ...Object.keys(M.ios.colors.light)]) defined.add(`--i-${k}`);
const used = new Set([...css.matchAll(/var\((--[\w-]+)/g)].map((m) => m[1]));
for (const v of used) if (!defined.has(v)) fail(`variable ${v} is used in prog.css and defined in no spec`);
for (const k of Object.keys(M.colors.light)) if (!(k in M.colors.dark)) fail(`colour ${k} has no dark value`);
for (const k of Object.keys(M.kbPad)) if (k !== "about" && !(k in S.kb) && !(k in M.kb)) fail(`kbPad.${k} overrides nothing`);

// 2. literals in the stylesheet
const cssAllowed = /^(0|1|2|100%|50%|-50%|400|500|600|700|1fr)$/;
for (const m of css.matchAll(/(#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)|-?\d*\.?\d+(px|pt|em|rem|%|deg|ms|s|fr)?)(?![\w-])/g)) {
  if (/[\w-]/.test(css.slice(Math.max(0, m.index - 1), m.index))) continue;
  if (!cssAllowed.test(m[0])) fail(`prog.css literal ${m[0]}`);
}
// 3. numbers in the drawing code
for (const m of js.replace(/(["'`])(?:\\.|(?!\1).)*\1/gs, (q) => q.replace(/[0-9]/g, "")).matchAll(/(?<![\w.$])\d+\.?\d*(?![\w])/g)) if (!/^(0|1|2)$/.test(m[0])) fail(`prog.js number ${m[0]}`);
// 4. string keys the drawings ask for
const strings = { ...S.strings, ...M.strings };
const keys = new Set([...(js + flows).matchAll(/\bL\.(\w+)/g)].map((m) => m[1]).concat([...(js + flows).matchAll(/say\("(\w+)"/g)].map((m) => m[1])));
for (const k of keys) if (!(k in strings)) fail(`string key ${k} is drawn and not in a spec`);
const have = new Set();
for (const f of ["Cutling/en.lproj/Localizable.strings", "CutlingKeyboard/en.lproj/Localizable.strings", "CutlingShare/en.lproj/Localizable.strings", "CutlingAction/en.lproj/Localizable.strings"]) {
  const p = join(HERE, "../../../..", f);
  if (existsSync(p)) for (const m of readFileSync(p, "utf8").matchAll(/^"((?:[^"\\]|\\.)*)"\s*=/gm)) have.add(m[1].replace(/\\"/g, '"').replace(/\\U2026/g, "…").replace(/\\U2019/g, "’"));
}
const mine = Object.entries(M.strings).filter(([k]) => k !== "about"), fresh = mine.filter(([, v]) => !have.has(v.replace(/<\/?b>/g, "")));
console.log(`strings: ${mine.length} in spec.json, ${mine.length - fresh.length} already in the app's en.lproj, ${fresh.length} new`);
const undrawn = mine.filter(([k]) => !keys.has(k)).map(([k]) => k);
if (undrawn.length) console.log(`  in spec.json and not drawn (kept for the build): ${undrawn.join(", ")}`);

// 5. what shows on every use is data, a state or a control: a phrase, never a sentence
const words = (v) => v.replace(/<\/?b>/g, "").replace(/%(\d\$)?@/g, "Tracking status").split(/\s+/).filter(Boolean).length;
for (const k of M.everyUse) { const v = M.strings[k]; if (!v) { fail(`every-use string ${k} is missing`); continue; } if (/[.!?]\s*$/.test(v) || words(v) > 8) fail(`${k} shows on every use and reads as a sentence: "${v}"`); }
console.log(`every use: ${M.everyUse.length} strings checked, none a sentence, longest ${Math.max(...M.everyUse.map((k) => words(M.strings[k] || "")))} words (a two-word shortcut name counted in)`);
const cardWords = (k) => M.strings[k].replace(/<\/?b>/g, "").split(/\s+/).length;
console.log(`  scNextTitle ${cardWords("scNextTitle")} words, scNextBody ${cardWords("scNextBody")} words (the consent research: a title up to 7, a body about 35)`);
if (cardWords("scNextTitle") > 7 || cardWords("scNextBody") > 40) fail("the card before macOS's question is too long");
for (const [k, v] of mine) for (const no of [/\bAllow\b/, /You can\b/, /Don’t worry/, /Simply/, /\bjust (tap|press|type)/]) if (no.test(v)) fail(`${k} says "${no}": Apple's word on a button, or text that only reassures`);

// 6. contrast of the new text on its surface
const parse = (c) => { const h = c.match(/^#(..)(..)(..)$/); if (h) return [parseInt(h[1], 16), parseInt(h[2], 16), parseInt(h[3], 16), 1]; const m = c.match(/rgba?\(([^)]+)\)/)[1].split(",").map(Number); return [m[0], m[1], m[2], m[3] ?? 1]; };
const over = (top, under) => { const [r, g, b, a] = parse(top); return [r * a + under[0] * (1 - a), g * a + under[1] * (1 - a), b * a + under[2] * (1 - a)]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
let worst = 99;
const test = (name, ink, ground, report) => { const r = ratio(ink, ground); if (report) { console.log(`  ${name}: ${r.toFixed(2)}:1 (${report})`); return; } worst = Math.min(worst, r); if (r < 4.5) fail(`${name} is ${r.toFixed(2)}:1`); };
for (const th of ["light", "dark"]) {
  const C = { ...P.colors[th], ...W.colors[th], ...M.colors[th] }, field = over(C.field, parse(C.window).slice(0, 3));
  const logic = over(C.logic, field), band = over(C.cond, field);
  test(`${th} Mac editor: If, Otherwise, End If on their pill`, over(C.logicInk, logic), logic);
  test(`${th} Mac editor: text on the band an If governs`, over(C.label, band), band);
}
const I = { ...S.ios.colors.light, ...M.ios.colors.light }, page = parse(I.page).slice(0, 3), group = parse(I.group).slice(0, 3);
const iLogic = over(I.logic, page), iBand = over(I.cond, page), iPill = over(I.epill, page), fill = over(I.fill, group), green = parse(I.green).slice(0, 3);
test("iPhone editor: If, Otherwise, End If on their pill", over(I.logicInk, iLogic), iLogic);
test("iPhone editor: text on the band an If governs", parse(I.label).slice(0, 3), iBand);
test("iPhone editor: a green pill's text", parse(I.epillInk).slice(0, 3), iPill);
test("iPhone sheet: the Shortcut mark and a link in a row", parse(I.greenText).slice(0, 3), group);
test("iPhone sheet: the age on a chosen chip", parse(I.onGreen).slice(0, 3), green);
test("iPhone sheet: Remove If", parse(I.red).slice(0, 3), group);
test("iPhone sheet: the warning mark beside a failure line", parse(I.warn).slice(0, 3), parse(I.sheet).slice(0, 3));
const K = { ...S.kb.colors.light, ...M.kb.colors.light }, key = parse(K.key).slice(0, 3), kPill = over(K.pill, key);
test("keyboard card: a pill's text", parse(K.pillInk).slice(0, 3), kPill);
test("iPhone sheet: the value and its age on a chip", parse(I.label).slice(0, 3), fill);
test("keyboard: the latest value and its age on the key", parse(K.label).slice(0, 3), key);
console.log(`contrast: lowest new text ratio ${worst.toFixed(2)}:1 (floor 4.5:1)`);
test("No Value Yet on its key", over(K.secondary, key), key, "a key that cannot be tapped, in the keyboard's own secondary text as Nothing Found in Copied Text is; frozen look");
test("the Shortcut mark on a key", parse(K.green).slice(0, 3), key, "the keyboard's own green, as on Type with Your Keyboard and the calendar mark; frozen look");

// 7. each place has what the owner must be able to see: it works, the value is old or missing, it fails or is refused
const ids = [...flows.matchAll(/\{ id: "([\w-]+)"/g)].map((m) => m[1]);
const coverage = { "Mac picker": ["mac-1-runs", "mac-2-input", "mac-3-first-time", "mac-4-fails"], "keyboard": ["kb-1-latest", "kb-2-old"], "iPhone app": ["app-1-runs", "app-2-fails"], "share sheet": ["share-1"], "both editors": ["edit-ios-1", "edit-ios-2", "edit-mac"], "logic everywhere": ["logic"], "freshness": ["fresh"], "older builds": ["older"] };
for (const [place, need] of Object.entries(coverage)) for (const id of need) { if (!ids.includes(id)) fail(`${place}: picture ${id} is not in flows.js`); else if (!existsSync(join(HERE, "out", id + ".png"))) fail(`${place}: out/${id}.png is not rendered`); }
const tiles = [...flows.matchAll(/\{ badge: /g)].length, fields = [...flows.matchAll(/kbd: /g)].length;
console.log(`pictures: ${ids.length}, tiles: ${tiles}; ${fields} tiles draw a focused text field and each names its keyboard behaviour; variables used ${used.size}, defined ${defined.size}`);
console.log(bad ? `FAIL: ${bad} missing` : "OK: every size, colour, variable and string Cutling's own surfaces draw is in spec.json or a spec it is laid over");
process.exit(bad ? 1 : 0);
