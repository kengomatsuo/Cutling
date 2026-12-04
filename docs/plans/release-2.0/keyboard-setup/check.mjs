// Proves the mock draws nothing the data file lacks, and that the data file's claims about the app hold.
//   node check.mjs [--images <folder of rendered sheets>] [--doc <the build spec .md>]
// Prints: every number in mock.html that spec.json does not hold; every sentence written into mock.html instead of read
// from spec.json; every copy key with no screen or no entry; every "existing" string the app's strings files lack; every
// locale whose sentences do not carry iOS's words as bold runs; every symbol, shot or reference file that is missing; any
// loop whose touch mark moves or jumps across its seam; every sheet with no light or dark image. Exits 1 if it printed any.
import { readFileSync, existsSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = join(here, '..', '..', '..', '..');
const spec = JSON.parse(readFileSync(join(here, 'spec.json'), 'utf8'));
const mock = readFileSync(join(here, 'mock.html'), 'utf8');
const findings = [];
const say = (kind, what) => findings.push(`${kind}: ${what}`);

// 1. Numbers. Every numeric leaf of the spec, plus numbers written inside its strings.
const numbers = new Set(), strings = [];
(function walk(v) {
  if (typeof v === 'number') numbers.add(v);
  else if (typeof v === 'string') { strings.push(v); for (const m of v.matchAll(/\d+(?:\.\d+)?/g)) numbers.add(Number(m[0])); }
  else if (v && typeof v === 'object') Object.values(v).forEach(walk);
})(spec);
const code = [...mock.matchAll(/<(script|style)[^>]*>([\s\S]*?)<\/\1>/g)].map(m => ({ at: m.index, body: m[2] }));
const lineOf = i => mock.slice(0, i).split('\n').length;
let numberCount = 0;
for (const block of code) {
  const body = block.body.replace(/\/\/[^\n]*/g, m => ' '.repeat(m.length));
  for (const m of body.matchAll(/(?<![A-Za-z_$#\d.\\])\d+(?:\.\d+)?(?![\w])/g)) {
    numberCount++;
    if (!numbers.has(Number(m[0]))) say('number not in spec.json', `${m[0]} at mock.html line ${lineOf(block.at + m.index)}`);
  }
}

// 2. Sentences. A quoted string that reads as words must come from the spec.
let sentenceCount = 0;
for (const block of code) {
  const body = block.body.replace(/\/\/[^\n]*/g, m => ' '.repeat(m.length));
  for (const m of body.matchAll(/'([^'\n]*)'|"([^"\n]*)"/g)) {
    const str = m[1] ?? m[2];
    if (/[:;(){}$=<>/]/.test(str)) continue;
    const words = str.trim().split(/\s+/).filter(w => /^[A-Za-z’',.]+$/.test(w));
    const prose = (/^[A-Z]/.test(str.trim()) && words.length >= 2) || words.length >= 3;
    if (!prose) continue;
    sentenceCount++;
    if (!strings.some(s => s.includes(str.trim()))) say('words not in spec.json', `"${str}" at mock.html line ${lineOf(block.at + m.index)}`);
  }
}

// 3. Keys, text styles, builders.
const used = { copy: new Set(), old: new Set(), tx: new Set() };
for (const m of mock.matchAll(/\b(copy|old|tx)\('([^']+)'/g)) used[m[1]].add(m[2]);
for (const k of used.copy) if (!(k in spec.copy)) say('copy key missing from spec.json', k);
for (const k of used.old) if (!(k in spec.existingCopy)) say('existing key missing from spec.json', k);
const claimed = new Set(spec.screens.flatMap(s => s.copy));
for (const k of claimed) if (!(k in spec.copy)) say('screen claims a copy key spec.json lacks', k);
for (const k of Object.keys(spec.copy)) if (!claimed.has(k)) say('copy key on no screen', k);
for (const [k, v] of Object.entries(spec.copy)) if (/["']/.test(v)) say('straight quote in new copy', k);
for (const k of used.tx) if (!spec.text[k]) say('text style missing from spec.json', k);
for (const [k, t] of Object.entries(spec.text)) {
  if (k === 'note') continue;
  if (!used.tx.has(k) && !mock.includes(`'${k}'`)) say('text style drawn nowhere', k);
  if (!spec.type[t.style]) say('text style names an unknown type', `${k}: ${t.style}`);
  if (t.weight && !spec.type.weight[t.weight]) say('text style names an unknown weight', `${k}: ${t.weight}`);
  if (!['brand', 'white'].includes(t.color) && !(t.color in spec.color.light && t.color in spec.color.dark)) say('text style names an unknown colour', `${k}: ${t.color}`);
}
const builders = new Set([...mock.slice(mock.indexOf('const BUILD = {')).matchAll(/\b(\w+): \(?t\b/g)].map(m => m[1]));
const screenIds = new Set(spec.screens.map(s => s.id));
for (const s of spec.screens) if (!builders.has(s.build)) say('screen names a builder mock.html lacks', `${s.id}: ${s.build}`);
for (const sh of spec.sheets) for (const c of sh.columns) {
  if (c.kind === 'new' && !screenIds.has(c.screen)) say('sheet names an unknown screen', `${sh.id}: ${c.screen}`);
  if (c.kind === 'now' && !builders.has(c.old)) say('sheet names a builder mock.html lacks', `${sh.id}: ${c.old}`);
  if (c.kind === 'now' && c.shot && !existsSync(join(here, 'shots', `${c.shot}.jpg`))) say('shot missing', `${c.shot}.jpg`);
  if (c.kind === 'ref' && !existsSync(join(here, 'refs', `${c.src}.jpg`))) say('reference missing', `${c.src}.jpg`);
}
for (const id of spec.flow.order) if (!screenIds.has(id)) say('flow names an unknown screen', id);
for (const ch of spec.changes) for (const id of ch.screens) if (!screenIds.has(id)) say('change names an unknown screen', `${ch.id}: ${id}`);
const symbolNames = Object.entries(spec.symbols).filter(([k, v]) => typeof v === 'string' && k !== 'note').map(([, v]) => v);
for (const n of new Set([...symbolNames, spec.fromOtherCards['siri.symbol'], ...Object.values(spec.inline).filter(v => v.symbol).map(v => v.symbol)])) {
  if (!existsSync(join(here, 'sym', `${n}.png`))) say('symbol file missing', `${n}.png`);
}

// 4. The app. Each "existing" string is a key of the app's strings today; each locale carries iOS's words as bold runs.
const lproj = join(repo, 'Cutling');
const unescape = s => s.replace(/\\"/g, '"').replace(/\\n/g, '\n');
const keysOf = file => new Map([...readFileSync(file, 'utf8').matchAll(/^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";/gm)].map(m => [unescape(m[1]), unescape(m[2])]));
const locales = existsSync(lproj) ? readdirSync(lproj).filter(d => d.endsWith('.lproj') && existsSync(join(lproj, d, 'Localizable.strings'))) : [];
let existingChecked = 0, existingFound = 0, runsOk = 0;
if (locales.length) {
  const tables = locales.filter(l => !l.startsWith('en')).map(l => [l, keysOf(join(lproj, l, 'Localizable.strings'))]);
  const formatted = k => /limits\.(text|image)\.old$/.test(k);   // built from a number at run time
  for (const [k, v] of Object.entries(spec.existingCopy)) {
    if (k === 'note' || formatted(k)) continue;
    existingChecked++;
    const key = v.replace(/\{[a-z]+\}/g, '%@'), missing = tables.filter(([, t]) => !t.has(key)).map(([l]) => l);
    if (!missing.length) { existingFound++; if (k in spec.untranslated) say('spec.json calls a string untranslated that every locale has', k); }
    else if (!(k in spec.untranslated)) say(`"existing" string missing from ${missing.length} locale(s)`, `${k}: ${missing.slice(0, 4).join(', ')}`);
  }
  const runs = s => (s.match(/\*\*(.+?)\*\*/g) || []).length;
  for (const loc of locales) {
    const table = loc.startsWith('en') ? null : keysOf(join(lproj, loc, 'Localizable.strings'));
    let ok = true;
    for (const w of [spec.settingsWords.keyboards, spec.settingsWords.appName, spec.settingsWords.allowFullAccess]) {
      const value = table ? table.get(w.sentence) : w.sentence;
      if (!value || runs(value) !== runs(w.sentence)) { ok = false; say('locale does not carry the bold runs', `${loc}: ${w.sentence}`); }
    }
    if (ok) runsOk++;
  }
  if (locales.length !== spec.settingsWords.locales) say('locale count', `${locales.length} folders, spec.json says ${spec.settingsWords.locales}`);
}

// 5. Motion. Events in order and inside the loop; the touch mark neither moves nor jumps across the seam.
const M = spec.motion;
for (const name of ['settings', 'fullAccess', 'globe']) {
  const loop = M[name], times = Object.values(loop.events);
  if (times.some((t, i) => i && t < times[i - 1])) say('loop events out of order', name);
  if (loop.events.dissolve + M.dissolve > loop.length + 1e-9) say('loop ends before its dissolve does', name);
  for (const t of [...loop.frames, loop.still]) if (t < 0 || t > loop.length) say('frame outside the loop', `${name}: ${t}`);
}
const slide = u => M.slide.poly.reduce((sum, k, i) => sum + k * Math.pow(Math.max(0, Math.min(1, u)), M.slide.powers[i]), 0);
const G = M.globe, pos = t => { const w = ((t % G.length) + G.length) % G.length; return slide((w - G.events.slide) / G.slideLength) - slide((w - G.events.back) / G.slideLength); };
let seamSpeed = 0, seamAccel = 0, seamJump = Math.abs(pos(G.length - 1e-6) - pos(1e-6));
for (let t = G.length - M.plot.seamWindow; t < G.length + M.plot.seamWindow; t += M.plot.dt) {
  const v = (pos(t + M.plot.dt) - pos(t)) / M.plot.dt, v2 = (pos(t + 2 * M.plot.dt) - pos(t + M.plot.dt)) / M.plot.dt;
  seamSpeed = Math.max(seamSpeed, Math.abs(v)); seamAccel = Math.max(seamAccel, Math.abs(v2 - v) / M.plot.dt);
}
if (seamSpeed > 1e-9 || seamAccel > 1e-9 || seamJump > 1e-9) say('touch mark moves across the globe loop seam', `speed ${seamSpeed}, acceleration ${seamAccel}, jump ${seamJump}`);
if (G.events.back < G.events.release + M.markOut) say('touch mark glides back while still visible', 'globe');

// 6. The build spec's value tables. Every number in a table whose header has a Mock column is in spec.json.
const docAt = process.argv.indexOf('--doc');
let docNumbers = 0;
if (docAt > 0) {
  const lines = readFileSync(process.argv[docAt + 1], 'utf8').split('\n');
  let inMock = false;
  lines.forEach((line, i) => {
    if (!line.startsWith('|')) { inMock = false; return; }
    if (/\|\s*Mock\s*\|/.test(line)) { inMock = true; return; }
    if (!inMock || /^\|[\s:|-]+$/.test(line)) return;
    for (const m of line.replace(/`[^`]*`/g, '').matchAll(/(?<![A-Za-z#])\d+(?:\.\d+)?/g)) {
      docNumbers++;
      if (!numbers.has(Number(m[0]))) say('number in the build spec not in spec.json', `${m[0]} at line ${i + 1}`);
    }
  });
}

// 7. Images.
const at = process.argv.indexOf('--images');
let imageCount = 0, imageWant = 0;
if (at > 0) {
  const dir = process.argv[at + 1];
  const files = [spec.flow.file, ...spec.sheets.map(s => s.file), spec.motionSheet.file, ...spec.screens.map(s => join('screens', s.id))];
  for (const file of files) for (const theme of ['light', 'dark']) {
    imageWant++;
    if (existsSync(join(dir, `${file}-${theme}.png`))) imageCount++; else say('image missing', `${file}-${theme}.png`);
  }
}

console.log(`numbers in mock.html: ${numberCount}, all in spec.json: ${!findings.some(f => f.startsWith('number not'))}`);
console.log(`sentences in mock.html: ${sentenceCount}`);
console.log(`new copy keys: ${Object.keys(spec.copy).length}, each on a screen: ${!findings.some(f => f.startsWith('copy key on no'))}`);
console.log(`existing strings in every one of the ${locales.filter(l => !l.startsWith('en')).length} other locales: ${existingFound} of ${existingChecked}; named as untranslated in spec.json: ${Object.keys(spec.untranslated).length - 1}`);
console.log(`locales carrying iOS's words as bold runs: ${runsOk} of ${locales.length}`);
console.log(`text styles: ${Object.keys(spec.text).length - 1}, screens: ${spec.screens.length}, sheets: ${spec.sheets.length + 2}` + (docAt > 0 ? `, numbers in the build spec's value tables: ${docNumbers}` : ''));
console.log(`globe loop seam: speed ${seamSpeed}, acceleration ${seamAccel}, jump ${seamJump}`);
if (at > 0) console.log(`images found: ${imageCount} of ${imageWant}`);
if (findings.length) { console.log(`\n${findings.length} finding(s):`); findings.forEach(f => console.log('  ' + f)); process.exit(1); }
console.log('nothing in the mock that spec.json lacks');
