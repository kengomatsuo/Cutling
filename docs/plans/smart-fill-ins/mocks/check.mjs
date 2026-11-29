// Fails when Cutling's own drawing (product.css, product.js) holds a size or colour that neither spec.json nor the Mac
// picker's spec.json defines, uses a variable or a string key that does not exist, or puts new text on a surface below
// 4.5:1. Prints which strings the app already has and which are new. Scenery (scene.*) is not read.
//   bun check.mjs
import { readFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const P = JSON.parse(readFileSync(join(HERE, "../../mac-picker/mocks/spec.json"), "utf8"));
const css = readFileSync(join(HERE, "product.css"), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
const js = readFileSync(join(HERE, "product.js"), "utf8").replace(/\/\/.*$/gm, "");
const flows = readFileSync(join(HERE, "flows3.js"), "utf8");   // version 3 draws from `strings`; flows.js and flows2.js draw the earlier versions from stringsV1 and stringsV2 too
let bad = 0;
const fail = (m) => { bad++; console.log("MISSING " + m); };

// 1. variables
const defined = new Set(["--m"]);
const add = (prefix, group) => { for (const [g, o] of Object.entries(group)) { if (["motion", "about", "colors"].includes(g)) continue; if (typeof o !== "object") defined.add(`--${prefix}${g}`); else for (const k of Object.keys(o)) defined.add(`--${prefix}${g}-${k}`); } };
add("", P.tokens); add("", S.tokens); add("kb-", S.kb); add("ios-", S.ios);
for (const th of ["light", "dark"]) for (const k of [...Object.keys(P.colors[th]), ...Object.keys(S.colors[th])]) defined.add(`--c-${k}`);
for (const k of Object.keys(S.kb.colors.light)) defined.add(`--k-${k}`);
for (const k of Object.keys(S.ios.colors.light)) defined.add(`--i-${k}`);
const used = new Set([...css.matchAll(/var\((--[\w-]+)/g)].map((m) => m[1]));
for (const v of used) if (!defined.has(v)) fail(`variable ${v} is used in product.css and defined in neither spec`);
for (const k of Object.keys(S.colors.light)) if (!(k in S.colors.dark)) fail(`colour ${k} has no dark value`);

// 2. literals in the stylesheet
const cssAllowed = /^(0|1|2|100%|50%|400|500|600|-1|-0\.5|1fr)$/;
for (const m of css.matchAll(/(#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)|-?\d*\.?\d+(px|pt|em|rem|%|deg|ms|s|fr)?)(?![\w-])/g)) {
  const before = css.slice(Math.max(0, m.index - 1), m.index);
  if (/[\w-]/.test(before)) continue;
  if (!cssAllowed.test(m[0])) fail(`product.css literal ${m[0]}`);
}
// 3. numbers in the drawing code
for (const m of js.replace(/(["'`])(?:\\.|(?!\1).)*\1/gs, (q) => q.replace(/[0-9]/g, "")).matchAll(/(?<![\w.$])\d+\.?\d*(?![\w])/g)) {
  if (!/^(0|1|2)$/.test(m[0])) fail(`product.js number ${m[0]}`);
}
// 4. string keys the drawings ask for
const keys = new Set([...(js + flows).matchAll(/\bL\.(\w+)/g)].map((m) => m[1]).concat([...(js + flows).matchAll(/say\("(\w+)"/g)].map((m) => m[1])));
for (const k of keys) if (!(k in S.strings) && !(k in S.stringsV1) && !(k in S.stringsV2)) fail(`string key ${k} is drawn and not in spec.json`);
for (const k of S.kinds) if (!(k.string in S.strings)) fail(`kind ${k.id} has no string`);
const v1keys = new Set([...(readFileSync(join(HERE, "flows.js"), "utf8") + readFileSync(join(HERE, "flows2.js"), "utf8")).matchAll(/\bL\.(\w+)/g)].map((m) => m[1]));
const unused = Object.keys(S.strings).filter((k) => !["about", "dependsOnSF0"].includes(k) && !keys.has(k) && !v1keys.has(k) && !S.kinds.some((x) => x.string === k));
// 5. which strings the app already has
const have = new Set();
for (const f of ["Cutling/en.lproj/Localizable.strings", "CutlingKeyboard/en.lproj/Localizable.strings", "CutlingShare/en.lproj/Localizable.strings"]) {
  const p = join(HERE, "../../../..", f);
  if (!existsSync(p)) continue;
  for (const m of readFileSync(p, "utf8").matchAll(/^"((?:[^"\\]|\\.)*)"\s*=/gm)) have.add(m[1].replace(/\\"/g, '"').replace(/\\U2026/g, "…").replace(/\\U2019/g, "’"));
}
const plain = (v) => v.replace(/<\/?b>/g, "");
const fresh = Object.entries(S.strings).filter(([k, v]) => !["about", "dependsOnSF0"].includes(k) && !have.has(plain(v)));
const count = Object.keys(S.strings).length - 2;
// 5b. the consent research's limits: a question's title up to 7 words, its body up to about 35 (40 is refused)
const words = (v) => plain(v).replace(/%@/g, "WhatsApp").split(/\s+/).filter(Boolean).length;
for (const [t, b] of [["offerTitle", "offerBody"], ["axNextTitle", "axNextBody"], ["pictureTitle", "pictureBody"], ["srNextTitle", "srNextBody"], ["storeTitle", "storeBody"]]) {
  console.log(`  ${t} ${words(S.strings[t])} words, ${b} ${words(S.strings[b])} words`);
  if (words(S.strings[t]) > 7) fail(`${t} is over 7 words`);
  if (words(S.strings[b]) > 40) fail(`${b} is over 40 words`);
}
for (const k of ["setFrontNote", "setPictureNote", "setStoreNote", "setModelNote", "setLookAutoNote", "setSharedNote"]) if (words(S.strings[k]) > 36) fail(`${k} is ${words(S.strings[k])} words (a Settings sentence stays near 30)`);
for (const [k, v] of Object.entries(S.strings)) for (const bad of ["Nothing is kept", "Nothing is saved", "then forgotten", "at once", "Password fields are never", "Allow", "You can", "will be waiting", "doesn’t keep a copy", "stays in Photos"]) if (!["about", "dependsOnSF0"].includes(k) && v.includes(bad)) fail(`${k} says "${bad}": untrue, Apple's word, or text that only reassures`);
console.log(`strings: ${count} in spec.json, ${count - fresh.length} already in the app's en.lproj, ${fresh.length} new`);
for (const [k, v] of fresh) console.log(`  new ${k}: "${v}"`);
if (unused.length) console.log(`  in spec.json and not drawn (kept for the build): ${unused.join(", ")}`);

// 6. contrast of the new text on its surface
const parse = (c) => { const h = c.match(/^#(..)(..)(..)$/); if (h) return [parseInt(h[1], 16), parseInt(h[2], 16), parseInt(h[3], 16), 1]; const m = c.match(/rgba?\(([^)]+)\)/)[1].split(",").map(Number); return [m[0], m[1], m[2], m[3] ?? 1]; };
const over = (top, under) => { const [r, g, b, a] = parse(top); return [r * a + under[0] * (1 - a), g * a + under[1] * (1 - a), b * a + under[2] * (1 - a)]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
let worst = 99;
const test = (name, ink, ground) => { const r = ratio(ink, ground); worst = Math.min(worst, r); if (r < 4.5) fail(`${name} is ${r.toFixed(2)}:1`); };
for (const th of ["light", "dark"]) {
  const C = { ...P.colors[th], ...S.colors[th] };
  for (const backdrop of [[255, 255, 255], [0, 0, 0], [215, 154, 98], [127, 147, 173]]) {
    const glass = over(C.glass, backdrop);
    test(`${th} secondary (source line, row detail) on glass over rgb(${backdrop})`, over(C.secondary, glass), glass);
    const offer = over(C.offer, glass);
    test(`${th} label on the offer card over rgb(${backdrop})`, over(C.label, offer), offer);
    test(`${th} secondary on the offer card over rgb(${backdrop})`, over(C.secondary, offer), offer);
    const glyph = over(C.sugGlyph, glass);
    test(`${th} source glyph on its disc over rgb(${backdrop})`, over(C.sugGlyphInk, glyph), glyph);
  }
  const acc = parse(C.accent).slice(0, 3);
  test(`${th} row detail on the selected row`, over(C.onAccentSecondary, acc), acc);
  const win = parse(C.setWindow).slice(0, 3), grp = over(C.setGroup, win);
  test(`${th} settings note`, over(C.secondary, grp), grp);
}
const I = S.ios.colors.light, sheet = parse(I.sheet).slice(0, 3), group = parse(I.group).slice(0, 3), green = parse(I.green).slice(0, 3);
test("iPhone sheet: a cutling's text on a group", parse(I.label).slice(0, 3), group);
test("iPhone sheet: chip mark on a chip", parse(I.greenText).slice(0, 3), group);
test("iPhone sheet: Copy on green", parse(I.onGreen).slice(0, 3), green);
const K = S.kb.colors.light, key = parse(K.key).slice(0, 3), kgreen = parse(K.green).slice(0, 3);
console.log(`  section headers and footnotes in the iPhone sheets are the system's own Form styles (${ratio(over(I.secondary, sheet), sheet).toFixed(2)}:1 here); not Cutling's to set`);
console.log(`contrast: lowest new text ratio ${worst.toFixed(2)}:1 (floor 4.5:1)`);
console.log(`  the keyboard's own green on a key is ${ratio(kgreen, key).toFixed(2)}:1 today (Type with Your Keyboard, the tick, and so the new mark); frozen look, reported, not failed`);
// 7. what shows on every use is data, a state or a control: never a sentence
const everyUse = ["from", "fromPicture", "nothingFound", "reading", "findingName", "needsAccess", "needsRecording", "reopenLine", "warming", "offLine", "kbLook", "kbLookNone", "sheetOffer", "found", "noFit", "srcTo", "srcChat", "nextBlank"];
for (const k of everyUse) { const v = S.strings[k]; if (!v) { fail(`every-use string ${k} is missing`); continue; } if (/[.!?]\s*$/.test(v) || words(v) > 8) fail(`${k} shows on every use and reads as a sentence: "${v}"`); }
console.log(`every use: ${everyUse.length} strings checked, none a sentence, longest ${Math.max(...everyUse.map((k) => words(S.strings[k] || "")))} words`);
const ids = [...(flows + readFileSync(join(HERE, "flows.js"), "utf8") + readFileSync(join(HERE, "flows2.js"), "utf8")).matchAll(/\{ id: "([\w-]+)"/g)].map((m) => m[1]);
console.log(`pictures: ${ids.length}; variables used ${used.size}, defined ${defined.size}`);
console.log(bad ? `FAIL: ${bad} missing` : "OK: every size, colour, variable and string Cutling's own surfaces draw is in spec.json or the Mac picker's spec.json");
process.exit(bad ? 1 : 0);
