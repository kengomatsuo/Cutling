// Fails when Cutling's own drawing (product.css, product.js) holds a size, colour or word that spec.json does not, so
// nothing the builder needs lives only in a picture or in drawing code. Also: which strings the app already has, the
// contrast of every text colour on its real ground, the tap targets, and that every picture and symbol is on disk.
// Scenery (scene.*, flows.js captions, readme.js) is not read: it is Messages and the page, not Cutling.
//   bun check.mjs
import { readFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const css = readFileSync(join(HERE, "product.css"), "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
const js = readFileSync(join(HERE, "product.js"), "utf8").replace(/\/\/.*$/gm, "");
const flows = readFileSync(join(HERE, "flows.js"), "utf8");
let bad = 0;
const fail = (m) => { bad++; console.log("MISSING " + m); };

// 1. every variable the stylesheet reads is written from spec.json
const GROUPS = ["layout", "tile", "image", "scope", "circle", "search", "fill", "mark", "toast", "empty"];
const defined = new Set(["--m"]);
for (const g of GROUPS) for (const [k, v] of Object.entries(S[g])) if (typeof v === "number") defined.add(`--${g}-${k}`);
for (const k of Object.keys(S.colors.light)) if (k !== "about") defined.add(`--c-${k}`);
for (const k of Object.keys(S.colors.light)) if (!(k in S.colors.dark)) fail(`colour ${k} has no dark value`);
const used = new Set([...css.matchAll(/var\((--[\w-]+)/g)].map((m) => m[1]));
for (const v of used) if (!defined.has(v)) fail(`variable ${v} is used in product.css and is not in spec.json`);
const unusedVars = [...defined].filter((v) => v !== "--m" && !used.has(v));

// 2. no size or colour written into the stylesheet
const cssAllowed = /^(0|1|2|0px|1px|2px|100%|50%|1fr)$/;
let literals = 0;
for (const m of css.matchAll(/(#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)|-?\d*\.?\d+(px|pt|em|rem|%|deg|ms|s|fr)?)(?![\w-])/g)) {
  if (/[\w-]/.test(css.slice(Math.max(0, m.index - 1), m.index))) continue;
  literals++;
  if (!cssAllowed.test(m[0])) fail(`product.css literal ${m[0]}`);
}
// 3. no number in the drawing code
for (const m of js.replace(/(["'`])(?:\\.|(?!\1).)*\1/gs, (q) => q.replace(/[0-9]/g, "")).matchAll(/(?<![\w.$])\d+\.?\d*(?![\w])/g)) {
  if (!/^(0|1|2)$/.test(m[0])) fail(`product.js number ${m[0]}`);
}
// 4. every word Cutling draws is a key in spec.json
const keys = new Set([...js.matchAll(/\bL\.(\w+)/g)].map((m) => m[1]).concat([...flows.matchAll(/key: "(\w+)"/g)].map((m) => m[1])));
for (const k of keys) if (!(k in S.strings)) fail(`string key ${k} is drawn and not in spec.json`);
for (const k of [...js.matchAll(/\bSYS\.(\w+)/g)].map((m) => m[1])) if (!(k in S.systemStrings)) fail(`system string ${k} is drawn and not in spec.json`);
const quoted = [...js.matchAll(/>([A-Z][a-z]+(?: [A-Za-z]+)*)</g)].map((m) => m[1]);
for (const q of quoted) fail(`product.js draws the literal word "${q}"`);

// 5. which strings the app already has
const have = new Set();
for (const f of ["Cutling/en.lproj/Localizable.strings", "CutlingKeyboard/en.lproj/Localizable.strings", "CutlingShare/en.lproj/Localizable.strings", "CutlingAction/en.lproj/Localizable.strings"]) {
  const p = join(HERE, "../../../..", f);
  if (!existsSync(p)) continue;
  for (const m of readFileSync(p, "utf8").matchAll(/^"((?:[^"\\]|\\.)*)"\s*=/gm)) have.add(m[1].replace(/\\"/g, '"'));
}
const notCatalogue = new Set(["about", "appName", "gif"]);
const all = Object.entries(S.strings).filter(([k]) => !notCatalogue.has(k));
const fresh = all.filter(([, v]) => !have.has(v));
console.log(`strings: ${all.length} drawn from the catalogue, ${all.length - fresh.length} already in the app's en.lproj, ${fresh.length} new`);
for (const [k, v] of fresh) console.log(`  new ${k}: "${v}"`);
const notDrawn = all.map(([k]) => k).filter((k) => !keys.has(k));
if (notDrawn.length) console.log(`  in spec.json for VoiceOver, not drawn: ${notDrawn.join(", ")}`);
for (const [k, v] of fresh) if (/[.!?]$/.test(v) || v.split(/\s+/).length > 8) fail(`${k} reads as a sentence or runs past 8 words: "${v}"`);

// 6. contrast of every text colour on the ground it is drawn on, over each ground Messages' panel can have
const parse = (c) => { const h = c.match(/^#(..)(..)(..)$/); if (h) return [parseInt(h[1], 16), parseInt(h[2], 16), parseInt(h[3], 16), 1]; const m = c.match(/rgba?\(([^)]+)\)/)[1].split(",").map(Number); return [m[0], m[1], m[2], m[3] ?? 1]; };
const over = (top, under) => { const [r, g, b, a] = parse(top); return [r * a + under[0] * (1 - a), g * a + under[1] * (1 - a), b * a + under[2] * (1 - a)]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
let worstText = 99, worstGlyph = 99, tests = 0;
const text = (name, ink, ground) => { const r = ratio(ink, ground); tests++; worstText = Math.min(worstText, r); if (r < 4.5) fail(`${name} is ${r.toFixed(2)}:1 (text floor 4.5:1)`); };
const glyph = (name, ink, ground) => { const r = ratio(ink, ground); tests++; worstGlyph = Math.min(worstGlyph, r); if (r < 3) fail(`${name} is ${r.toFixed(2)}:1 (glyph floor 3:1)`); };
for (const th of ["light", "dark"]) {
  const C = S.colors[th];
  for (const hex of S.colors.panelUnder[th]) {
    const panel = parse(hex).slice(0, 3), on = `${th} over ${hex}`;
    const tile = over(C.tile, panel), control = over(C.control, panel), thumb = over(C.thumb, control);
    text(`a tile's name, ${on}`, over(C.label, tile), tile);
    text(`a tile's text (previewInk), ${on}`, over(C.previewInk, tile), tile);
    const pill = over(C.pill, tile);
    text(`a blank's pill on a tile, ${on}`, over(C.greenText, pill), pill);
    text(`a scope label on the track, ${on}`, over(C.label, control), control);
    text(`the chosen scope label on its thumb, ${on}`, over(C.label, thumb), thumb);
    text(`the search placeholder (previewInk), ${on}`, over(C.previewInk, control), control);
    text(`the sentence on the panel, ${on}`, over(C.label, panel), panel);
    text(`the waiting blank on the panel, ${on}`, over(C.greenText, panel), panel);
    text(`another blank on the panel (previewInk), ${on}`, over(C.previewInk, panel), panel);
    text(`a value key's label, ${on}`, over(C.label, tile), tile);
    text(`the empty state's title, ${on}`, over(C.label, panel), panel);
    const veil = over(C.veil, tile);
    text(`Inserted on its veil, ${on}`, over(C.label, veil), veil);
    glyph(`the magnifier on its round button, ${on}`, over(C.label, control), control);
    glyph(`the pin on a tile, ${on}`, over(C.secondary, tile), tile);
    glyph(`the keyboard mark in the field, ${on}`, over(C.secondary, tile), tile);
    glyph(`a value key's tick, ${on}`, over(C.greenText, tile), tile);
  }
  const green = parse(C.green).slice(0, 3), toast = parse(C.toast).slice(0, 3);
  text(`${th} Open Cutling on green`, parse(C.onGreen).slice(0, 3), green);
  glyph(`${th} the tick on the green button`, parse(C.onGreen).slice(0, 3), green);
  text(`${th} a toast's words`, parse(C.label).slice(0, 3), toast);
  for (const photo of [[255, 255, 255], [0, 0, 0], [245, 237, 224]]) { const b = over(C.badge, photo); text(`${th} GIF on its badge over rgb(${photo})`, parse(C.onBadge).slice(0, 3), b); }
}
console.log(`contrast: ${tests} pairs; lowest text ${worstText.toFixed(2)}:1 (floor 4.5:1), lowest glyph ${worstGlyph.toFixed(2)}:1 (floor 3:1)`);

// 7. tap targets
const targets = [["a tile", S.tile.h], ["a value key", S.fill.valueH], ["the fill-in field", S.fill.fieldH], ["a round button's hit area", S.circle.hit], ["an image square (narrowest)", S.image.minW]];
for (const [n, v] of targets) if (!(v >= 44)) fail(`${n} is ${v} pt (floor 44)`);
console.log(`tap targets: ${targets.map(([n, v]) => `${n} ${v}`).join(", ")}; the scope is the system's segmented control`);

// 8. the seed's pictures and every symbol a cutling or control names are on disk
let files = 0;
for (const c of S.seed.cutlings) { const f = c.kind === "image" ? `img/${c.img}.svg` : `sym/${c.icon}.png`; files++; if (!existsSync(join(HERE, f))) fail(`${f} for ${c.name}`); }
for (const m of js.matchAll(/sym\("([\w.]+)"/g)) fail(`product.js names the symbol ${m[1]} itself; it belongs in spec.json "symbols"`);
for (const [role, name] of Object.entries(S.symbols)) { if (role === "about") continue; for (const d of ["sym", "semi"]) { files++; if (!existsSync(join(HERE, d, name + ".png"))) fail(`${d}/${name}.png for ${role}`); } }
for (const m of js.matchAll(/\bY\.(\w+)/g)) if (!(m[1] in S.symbols)) fail(`symbol role ${m[1]} is drawn and not in spec.json`);

// 9. motion: every entry says what the builder types
const flat = (o, p = "") => Object.entries(o).flatMap(([k, v]) => (k === "about" ? [] : typeof v === "object" ? flat(v, p + k + ".") : [[p + k, v]]));
for (const [k, v] of flat(S.motion)) if (v === "" || v == null) fail(`motion ${k} is empty`);

const pictures = [...flows.matchAll(/\{ id: "([\w-]+)"/g)].length, states = [...flows.matchAll(/tile\(\[/g)].length;
console.log(`drawing: ${used.size} variables read, ${defined.size - 1} defined${unusedVars.length ? ` (${unusedVars.length} for the builder only: ${unusedVars.join(", ")})` : ""}; ${literals} stylesheet literals, all of 0, 1, 2, 50%, 100%, 1fr; ${files} files on disk; ${flat(S.motion).length} motion values`);
console.log(`pictures: ${pictures} flows, ${states} phone states, plus the README sheet`);
console.log(bad ? `FAIL: ${bad} missing` : "OK: every size, colour, timing and word Cutling's own surface draws is in spec.json");
process.exit(bad ? 1 : 0);
