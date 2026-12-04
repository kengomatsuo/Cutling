// Proves the mock draws nothing the data file lacks, and that the data file's claims about the app hold.
//   node check.mjs [--images <folder of rendered sheets>] [--doc <the build spec .md>]
// Prints: every number in mock.html that spec.json does not hold; every sentence written into mock.html instead of read
// from spec.json; every copy key with no screen or no entry; every "existing" string the app's or the keyboard's strings
// files lack; every new string the app already has under the same words; every reused string also listed as retired;
// every lesson, strip line, sample, screen or sheet that names something missing; every symbol, shot or reference file
// that is missing; any motion whose events are out of order; every sheet with no light or dark image. Exits 1 if it printed any.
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

// 3. Keys, text styles, builders, and everything the data names.
const used = { copy: new Set(), old: new Set(), tx: new Set() };
for (const m of mock.matchAll(/\b(copy|old|tx)\('([^']+)'/g)) used[m[1]].add(m[2]);
const refs = [];   // every { copy | existing | other | sample } the data holds
(function walk(v) {
  if (v && typeof v === 'object') { if (typeof v.copy === 'string') refs.push(['copy', v.copy]); if (typeof v.existing === 'string') refs.push(['existing', v.existing]); if (typeof v.other === 'string') refs.push(['other', v.other]); if (typeof v.sample === 'string') refs.push(['sample', v.sample]); Object.values(v).forEach(walk); }
})([spec.lessons, spec.samples, spec.practice, spec.ideas, spec.strip]);
for (const [kind, k] of refs) {
  if (kind === 'copy' && !(k in spec.copy)) say('data names a copy key spec.json lacks', k);
  if (kind === 'existing' && !(k in spec.existingCopy)) say('data names an existing key spec.json lacks', k);
  if (kind === 'other' && !(k in spec.fromOtherCards)) say('data names another card\'s key spec.json lacks', k);
  if (kind === 'sample' && !(k in spec.sample)) say('data names a sample spec.json lacks', k);
}
for (const k of used.copy) if (!(k in spec.copy)) say('copy key missing from spec.json', k);
for (const k of used.old) if (!(k in spec.existingCopy)) say('existing key missing from spec.json', k);
const claimed = new Set(spec.screens.flatMap(s => s.copy));
for (const k of claimed) if (!(k in spec.copy)) say('screen claims a copy key spec.json lacks', k);
for (const k of Object.keys(spec.copy)) if (!claimed.has(k)) say('copy key on no screen', k);
for (const [k, v] of Object.entries(spec.copy)) if (/["']/.test(v)) say('straight quote in new copy', k);
const existingUsed = new Set([...used.old, ...refs.filter(r => r[0] === 'existing').map(r => r[1])]);
for (const k of Object.keys(spec.existingCopy)) if (k !== 'note' && !existingUsed.has(k)) say('existing string drawn nowhere', k);
for (const k of used.tx) if (!spec.text[k]) say('text style missing from spec.json', k);
for (const [k, t] of Object.entries(spec.text)) {
  if (k === 'note') continue;
  if (!used.tx.has(k)) say('text style drawn nowhere', k);
  if (!spec.type[t.style]) say('text style names an unknown type', `${k}: ${t.style}`);
  if (t.weight && !spec.type.weight[t.weight]) say('text style names an unknown weight', `${k}: ${t.weight}`);
  if (!['brand', 'white'].includes(t.color) && !(t.color in spec.color.light && t.color in spec.color.dark)) say('text style names an unknown colour', `${k}: ${t.color}`);
}
for (const k of Object.keys(spec.color.light)) if (!(k in spec.color.dark)) say('colour with no dark value', k);
const builders = new Set([...mock.slice(mock.indexOf('const BUILD = {')).matchAll(/\b(\w+): \(?t\b/g)].map(m => m[1]));
const screenIds = new Set(spec.screens.map(s => s.id)), lessonIds = new Set(spec.lessons.map(l => l.id));
for (const s of spec.screens) {
  if (!builders.has(s.build)) say('screen names a builder mock.html lacks', `${s.id}: ${s.build}`);
  if (!spec.breakpoints[s.device]) say('screen names an unknown device', `${s.id}: ${s.device}`);
  if (s.state?.strip && !spec.strip.lines[s.state.strip]) say('screen names an unknown strip line', `${s.id}: ${s.state.strip}`);
  if (s.state?.lesson && !spec.practice[s.state.lesson]) say('screen names an unknown practice lesson', `${s.id}: ${s.state.lesson}`);
  if (s.state?.state && !spec.practice.states[s.state.state]) say('screen names an unknown practice state', `${s.id}: ${s.state.state}`);
  for (const id of [...(s.state?.done || []), ...(s.state?.card?.done || [])]) if (!lessonIds.has(id) && !spec.strip.tasks.includes(id)) say('screen names an unknown lesson', `${s.id}: ${id}`);
  for (const id of s.state?.cards || []) if (!spec.samples[id]) say('screen names an unknown sample', `${s.id}: ${id}`);
}
for (const l of spec.lessons) {
  if (!(l.title in spec.copy)) say('lesson title missing', l.id);
  if (!(l.storage in spec.storage)) say('lesson storage key missing', l.id);
  if (!spec.symbols[`lesson.${l.id}`]) say('lesson symbol missing', l.id);
}
for (const [k, l] of Object.entries(spec.strip.lines)) {
  if (!spec.symbols[l.symbol]) say('strip line names an unknown symbol', k);
  if (!spec.strip.tasks.includes(k.split('.')[0]) && !k.startsWith('done.')) say('strip line names an unknown task', k);
}
for (const k of [spec.motion.strip.from, spec.motion.strip.to]) if (!spec.strip.lines[k]) say('motion names an unknown strip line', k);
for (const it of spec.ideas) if (!spec.symbols[it.symbol]) say('idea names an unknown symbol', it.id);
for (const sh of spec.sheets) for (const c of sh.columns) {
  if (c.kind === 'new' && !screenIds.has(c.screen)) say('sheet names an unknown screen', `${sh.id}: ${c.screen}`);
  if (c.kind === 'now' && c.old && !builders.has(c.old)) say('sheet names a builder mock.html lacks', `${sh.id}: ${c.old}`);
  if (c.kind === 'now' && c.shot && !existsSync(join(here, 'shots', `${c.shot}.jpg`))) say('shot missing', `${c.shot}.jpg`);
  if (c.kind === 'ref' && !existsSync(join(here, 'refs', `${c.src}.jpg`))) say('reference missing', `${c.src}.jpg`);
}
for (const id of spec.flow.order) { if (!screenIds.has(id)) say('flow names an unknown screen', id); if (!spec.flow.captions[id]) say('flow screen has no caption', id); }
const shown = new Set([...spec.flow.order, ...spec.sheets.flatMap(sh => sh.columns.filter(c => c.kind === 'new').map(c => c.screen))]);
for (const id of screenIds) if (!shown.has(id)) say('screen on no sheet', id);
const symbolNames = Object.entries(spec.symbols).filter(([k, v]) => typeof v === 'string' && k !== 'note').map(([, v]) => v);
for (const n of new Set([...symbolNames, ...Object.values(spec.samples).filter(v => v.symbol).map(v => v.symbol), ...Object.values(spec.inline).filter(v => v.symbol).map(v => v.symbol), 'cellularbars', 'wifi', 'battery.100percent'])) {
  if (!existsSync(join(here, 'sym', `${n}.png`))) say('symbol file missing', `${n}.png`);
}

// 4. The app. Each "existing" string is a key of the app's strings today in every locale; the keyboard's words are the
// keyboard's; no reused string is also retired; no new string is one the app already has.
const unescape = s => s.replace(/\\"/g, '"').replace(/\\n/g, '\n');
const keysOf = file => new Map([...readFileSync(file, 'utf8').matchAll(/^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";/gm)].map(m => [unescape(m[1]), unescape(m[2])]));
const tablesOf = target => { const dir = join(repo, target); return existsSync(dir) ? readdirSync(dir).filter(d => d.endsWith('.lproj') && !d.startsWith('en') && existsSync(join(dir, d, 'Localizable.strings'))).map(l => [l, keysOf(join(dir, l, 'Localizable.strings'))]) : []; };
const app = tablesOf('Cutling'), keyboard = tablesOf('CutlingKeyboard');
let existingChecked = 0, existingFound = 0, keyboardFound = 0, alreadyThere = 0;
const swiftKey = (k, v) => spec.copyNotes.swiftKeys[k] || v;
if (app.length) {
  for (const [k, v] of Object.entries(spec.existingCopy)) {
    if (k === 'note') continue;
    existingChecked++;
    const missing = app.filter(([, t]) => !t.has(v)).map(([l]) => l);
    if (!missing.length) existingFound++;
    else if (!(k in spec.untranslated)) say(`"existing" string missing from ${missing.length} locale(s)`, `${k}: ${missing.slice(0, 4).join(', ')}`);
    if (!k.endsWith('.old') && spec.retired.strings.includes(v)) say('reused string is also listed as retired', k);
  }
  for (const [k, v] of Object.entries(spec.keyboardCopy)) {
    if (k === 'note') continue;
    const missing = keyboard.filter(([, t]) => !t.has(v)).map(([l]) => l);
    if (!missing.length) keyboardFound++; else say(`keyboard string missing from ${missing.length} locale(s)`, `${k}: ${missing.slice(0, 4).join(', ')}`);
  }
  for (const [k, v] of Object.entries(spec.copy)) if (app.some(([, t]) => t.has(swiftKey(k, v)))) { alreadyThere++; say('new string the app already has', `${k}: "${swiftKey(k, v)}"`); }
}
const setup = join(here, '..', 'keyboard-setup', 'spec.json');
if (existsSync(setup) && JSON.parse(readFileSync(setup, 'utf8')).copy['try.next'] !== spec.fromOtherCards['try.next']) say('another card\'s words have changed', 'try.next differs from keyboard-setup/spec.json');

// 5. Motion. Nothing loops but GlobeDemo, which is reused; its seam is measured again here.
const M = spec.motion;
for (const name of ['tick', 'strip', 'globe']) for (const t of M[name].frames) if (t < 0 || t > M[name].length) say('frame outside the motion', `${name}: ${t}`);
const E = M.strip.events;
if (!(E.enter + M.strip.enter <= E.done && Math.abs(E.done + M.strip.dwell - E.swap) < 1e-9 && Math.abs(E.swap + M.strip.swapOut + M.strip.swapIn - E.settled) < 1e-9)) say('strip events do not follow their own lengths', JSON.stringify(E));
if (M.tick.wait + M.tick.out + M.tick.in > M.tick.length) say('tick ends after its length', 'tick');
const slide = u => M.slide.poly.reduce((sum, k, i) => sum + k * Math.pow(Math.max(0, Math.min(1, u)), M.slide.powers[i]), 0);
const G = M.globe, pos = t => { const w = ((t % G.length) + G.length) % G.length; return slide((w - G.events.slide) / G.slideLength) - slide((w - G.events.back) / G.slideLength); };
let seamSpeed = 0, seamAccel = 0, seamJump = Math.abs(pos(G.length - 1e-6) - pos(1e-6));
for (let t = G.length - M.plot.seamWindow; t < G.length + M.plot.seamWindow; t += M.plot.dt) {
  const v = (pos(t + M.plot.dt) - pos(t)) / M.plot.dt, v2 = (pos(t + 2 * M.plot.dt) - pos(t + M.plot.dt)) / M.plot.dt;
  seamSpeed = Math.max(seamSpeed, Math.abs(v)); seamAccel = Math.max(seamAccel, Math.abs(v2 - v) / M.plot.dt);
}
if (seamSpeed > 1e-9 || seamAccel > 1e-9 || seamJump > 1e-9) say('touch mark moves across the globe loop seam', `speed ${seamSpeed}, acceleration ${seamAccel}, jump ${seamJump}`);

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
  const doc = lines.join('\n');
  for (const [k, v] of Object.entries(spec.copy)) if (!doc.includes(`\`${k}\``)) say('new string missing from the build spec\'s Words table', k);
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
console.log(`new strings: ${Object.keys(spec.copy).length}, each on a screen: ${!findings.some(f => f.startsWith('copy key on no'))}, already in the app under the same words: ${alreadyThere}`);
console.log(`reused strings in every one of the app's ${app.length} other locales: ${existingFound} of ${existingChecked}; the keyboard's own in its ${keyboard.length}: ${keyboardFound} of ${Object.keys(spec.keyboardCopy).length - 1}`);
console.log(`lessons: ${spec.lessons.length}, strip lines: ${Object.keys(spec.strip.lines).length}, text styles: ${Object.keys(spec.text).length - 1}, screens: ${spec.screens.length}, sheets: ${spec.sheets.length + 2}` + (docAt > 0 ? `, numbers in the build spec's value tables: ${docNumbers}` : ''));
console.log(`loops added: 0; GlobeDemo's seam, reused: speed ${seamSpeed}, acceleration ${seamAccel}, jump ${seamJump}`);
if (at > 0) console.log(`images found: ${imageCount} of ${imageWant}`);
if (findings.length) { console.log(`\n${findings.length} finding(s):`); findings.forEach(f => console.log('  ' + f)); process.exit(1); }
console.log('nothing in the mock that spec.json lacks');
