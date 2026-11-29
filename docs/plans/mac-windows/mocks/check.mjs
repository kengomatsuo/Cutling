// Fails when the windows' drawing code holds a value spec.json (or the picker's spec.json it inherits) lacks, uses a
// variable neither file defines, names a string or a symbol that is missing, or puts text on a surface below 4.5:1.
// Prints which strings the app already has a key for and which are new.
//   bun check.mjs
import { readFileSync, existsSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const P = JSON.parse(readFileSync(join(HERE, S.inherits), "utf8"));
const tokens = { ...P.tokens, ...S.tokens };
const colors = { light: { ...P.colors.light, ...S.colors.light }, dark: { ...P.colors.dark, ...S.colors.dark } };
const css = readFileSync(join(HERE, "windows.css"), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
const js = readFileSync(join(HERE, "windows.js"), "utf8").replace(/\/\/.*$/gm, "");
let bad = 0;
const fail = (m) => { bad++; console.log("MISSING " + m); };

// 1. variables
const defined = new Set(["--m"]);
for (const [g, o] of Object.entries(tokens)) { if (g === "motion") continue; if (typeof o !== "object") defined.add(`--${g}`); else for (const k of Object.keys(o)) defined.add(`--${g}-${k}`); }
for (const th of ["light", "dark"]) for (const k of Object.keys(colors[th])) defined.add(`--c-${k}`);
const used = new Set([...(css + js).matchAll(/var\((--[\w-]+)/g)].map((m) => m[1]));
for (const v of used) if (!v.endsWith("-") && !defined.has(v)) fail(   // --c- is the head of a colour named by data (the storage bar's segments)
  `variable ${v} is used and not in either spec.json`);
for (const k of Object.keys(S.colors.light)) if (!(k in S.colors.dark)) fail(`colour ${k} has no dark value`);
for (const m of js.matchAll(/\bT\.(\w+)\.(\w+)/g)) if (!(tokens[m[1]] && m[2] in tokens[m[1]])) fail(`windows.js reads T.${m[1]}.${m[2]}, which no spec.json defines`);

// 2. literals in the stylesheet: sizes and colours must come from the file
const allowed = new Set(S.allowedLiterals);
for (const m of css.matchAll(/(#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)|-?\d*\.?\d+(px|pt|em|rem|%|deg|ms|s)?)(?![\w-])/g)) {
  const before = css.slice(Math.max(0, m.index - 1), m.index);
  if (/[\w-]/.test(before)) continue;                       // part of a name, e.g. h1 or --x-2
  if (!allowed.has(m[0])) fail(`windows.css literal ${m[0]}`);
}
// 3. numbers in the drawing code
for (const m of js.replace(/(["'`])(?:\\.|(?!\1).)*\1/gs, (q) => q.replace(/[0-9]/g, "")).matchAll(/(?<![\w.$])\d+\.?\d*(?![\w])/g)) {
  if (!/^(0|1|2)$/.test(m[0])) fail(`windows.js number ${m[0]}`);
}
// 4. strings the drawing code or the Settings rows name, and which of them the app already has
const L = S.strings;
const named = new Set([...js.matchAll(/\bL\.(\w+)/g)].map((m) => m[1]));
const walk = (o) => { if (Array.isArray(o)) o.forEach(walk); else if (o && typeof o === "object") for (const [k, v] of Object.entries(o)) { if (["t", "d", "link", "header", "label"].includes(k) && typeof v === "string") named.add(v); else if (k === "control" && typeof v === "string" && v.startsWith("button:")) named.add(v.slice(v.indexOf(":") + 1)); else walk(v); } };
walk(S.settings);
for (const f of S.frames) if (f.alert) { named.add(f.alert.t); named.add(f.alert.d); f.alert.buttons.forEach(([k]) => named.add(k)); }
const computed = new Set(["unlockedText", "shortcutText", "loginText", "version"]);   // chosen by state in windows.js
for (const k of named) if (!(k in L) && !computed.has(k)) fail(`string key ${k} is drawn and not in spec.json`);
const strings = readFileSync(join(HERE, "../../../../Cutling/en.lproj/Localizable.strings"), "utf8");
const have = new Set([...strings.matchAll(/^"((?:[^"\\]|\\.)*)"\s*=/gm)].map((m) => m[1].replace(/\\"/g, '"').replace(/\\U2026/g, "…")));
const asKey = (v) => v.replace(/%1|%2/g, (x) => x).replace(/%s/g, "%@");
const variants = (v) => [v, asKey(v), v.replace(/%1/g, "%lld").replace(/%2/g, "%lld"), v.replace(/%1/g, "%@").replace(/%2/g, "%lld"), v.replace(/%1/g, "%@").replace(/%2/g, "%@"), v.replace(/%1/g, "%lld").replace(/%2/g, "%@")];
const fresh = Object.entries(L).filter(([, v]) => !variants(v).some((x) => have.has(x)));
console.log(`strings: ${Object.keys(L).length} drawn, ${Object.keys(L).length - fresh.length} already keys in en.lproj/Localizable.strings, ${fresh.length} not in that file:`);
for (const [k, v] of fresh) console.log(`  ${k}: "${v}"`);

// 5. symbols the drawing names exist as pictures
const syms = new Set([...readdirSync(join(HERE, "sym"))].map((f) => f.replace(/\.png$/, "")));
const symNames = new Set([...js.matchAll(/sym\("([\w.]+)"/g)].map((m) => m[1]));
const walkSym = (o) => { if (Array.isArray(o)) o.forEach(walkSym); else if (o && typeof o === "object") for (const [k, v] of Object.entries(o)) { if (k === "icon" && typeof v === "string") symNames.add(v); else if (k === "tile" && Array.isArray(v)) symNames.add(v[0]); else walkSym(v); } };
walkSym(S.settings); walkSym(S.seed);
for (const n of [...S.seed.icons, ...S.seed.cats, ...S.seed.inputTypes.map((x) => x[1]), ...S.seed.vars.flatMap((g) => g.rows.map((r) => r[0]))]) symNames.add(n);
for (const n of symNames) if (!syms.has(n) || !existsSync(join(HERE, "semi", n + ".png"))) fail(`symbol ${n} has no picture in sym/ and semi/`);

// 6. contrast of text on its surface
const parse = (c) => { const h = c.match(/^#(..)(..)(..)$/); if (h) return [parseInt(h[1], 16), parseInt(h[2], 16), parseInt(h[3], 16), 1]; const m = c.match(/rgba?\(([^)]+)\)/)[1].split(",").map(Number); return [m[0], m[1], m[2], m[3] ?? 1]; };
const over = (top, under) => { const [r, g, b, a] = parse(top), u = under; return [r * a + u[0] * (1 - a), g * a + u[1] * (1 - a), b * a + u[2] * (1 - a)]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
let worst = 99, worstName = "";
const test = (th, name, fg, bg) => { const r = ratio(over(fg, bg), bg); if (r < worst) { worst = r; worstName = `${th} ${name}`; } if (r < 4.5) fail(`${th} ${name} is ${r.toFixed(2)}:1`); };
for (const th of ["light", "dark"]) {
  const C = colors[th];
  const win = parse(C.window).slice(0, 3), card = over(C.formCard, win);
  for (const k of ["label", "secondary", "accentText", "warnText", "dangerText"]) { test(th, `${k} on the window`, C[k], win); test(th, `${k} on a card`, C[k], card); }
  test(th, "dangerText on a button", C.dangerText, over(C.button, card));
  test(th, "accentText on a tag", C.accentText, over(C.pill, card));
  for (const backdrop of [[255, 255, 255], [0, 0, 0], [215, 154, 98], [127, 147, 173]]) {
    const glass = over(C.glass, backdrop);
    for (const k of ["label", "secondary", "accentText", "warnText", "dangerText"]) test(th, `${k} on glass over rgb(${backdrop})`, C[k], glass);
    const al = over(C.alertGlass, backdrop);
    test(th, `dangerText on an alert's red button over rgb(${backdrop})`, C.dangerText, over(C.armedFill, al));
  }
  const acc = parse(C.accent).slice(0, 3);
  for (const k of ["onAccent", "onAccentSecondary"]) test(th, `${k} on accent`, C[k], acc);
  test(th, "onDanger on the armed red", C.onDanger, parse(C.armed).slice(0, 3));
}
console.log(`contrast: lowest text ratio ${worst.toFixed(2)}:1 (${worstName}; floor 4.5:1)`);
console.log(`frames: ${S.frames.length}, each light and dark; variables used ${used.size}, defined ${defined.size}; symbols ${symNames.size}`);
console.log(bad ? `FAIL: ${bad} missing` : "OK: every size, colour, variable, string and symbol the windows draw is in spec.json");
process.exit(bad ? 1 : 0);
