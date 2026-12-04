// Proves the mock draws nothing the data file lacks.
//   node check.mjs [--images <folder of rendered artboards>]
// Prints every number in mock.html that spec.json does not hold, every sentence written into mock.html
// instead of read from spec.json, every copy key with no screen or no entry, every straight quote in new
// copy, and every artboard that has no light or dark image. Exits 1 if it printed any.
import { readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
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

// 3. Keys. Each key the mock asks for exists; each new copy key is claimed by a screen; each claim exists.
const used = { copy: new Set(), old: new Set(), phrase: new Set() };
for (const m of mock.matchAll(/\b(copy|old|phrase)\('([^']+)'\)/g)) used[m[1]].add(m[2]);
for (const k of used.copy) if (!(k in spec.copy)) say('copy key missing from spec.json', k);
for (const k of used.old) if (!(k in spec.existingCopy)) say('existing key missing from spec.json', k);
for (const k of used.phrase) if (!spec.phrases[k]) say('phrase missing from spec.json', k);
const claimed = new Set(spec.screens.flatMap(s => s.copy));
for (const k of claimed) if (!(k in spec.copy)) say('screen claims a copy key spec.json lacks', k);
for (const k of Object.keys(spec.copy)) if (!claimed.has(k)) say('copy key on no screen', k);
for (const s of spec.screens) for (const p of s.phrases) if (!spec.phrases[p]) say('screen claims a phrase spec.json lacks', `${s.id} ${p}`);
const listed = [spec.shortcutsList.hero.id, ...spec.shortcutsList.groups.flatMap(g => g.rows.map(r => r.id))];
for (const id of listed) {
  if (!spec.phrases[id]) say('shortcut without a phrase', id);
  if (!(`shortTitle.${id}` in spec.existingCopy)) say('shortcut without a short title', id);
}
if (listed.length !== 10 || new Set(listed).size !== 10) say('shortcut list', `holds ${listed.length} shortcuts, the provider registers 10`);
for (const id of spec.map.order) if (!spec.screens.some(s => s.id === id)) say('map names an unknown screen', id);

// 3b. Text styles. Each built element's style comes from spec.text, and each entry there is drawn.
const styled = new Set([...mock.matchAll(/\btx\('([^']+)'/g)].map(m => m[1]));
for (const k of ['state.idle', 'state.ran']) styled.add(k);
for (const k of styled) if (!spec.text[k]) say('text style missing from spec.json', k);
for (const [k, t] of Object.entries(spec.text)) {
  if (k === 'note') continue;
  if (!styled.has(k) && k !== 'settings.row') say('text style drawn nowhere', k);
  if (!spec.type[t.style]) say('text style names an unknown type', `${k}: ${t.style}`);
  if (t.weight && !spec.type.weight[t.weight]) say('text style names an unknown weight', `${k}: ${t.weight}`);
  if (!['brand', 'white'].includes(t.color) && !(t.color in spec.color.light && t.color in spec.color.dark)) say('text style names an unknown colour', `${k}: ${t.color}`);
}

// 4. Typography of new copy.
for (const [k, v] of Object.entries(spec.copy)) if (/["']/.test(v)) say('straight quote in new copy', k);

// 4b. The build spec's value tables. Every number in a table whose header has a Mock column is in spec.json.
const docAt = process.argv.indexOf('--doc');
let docNumbers = 0;
if (docAt > 0) {
  const lines = readFileSync(process.argv[docAt + 1], 'utf8').split('\n');
  let inMock = false;
  lines.forEach((line, i) => {
    if (!line.startsWith('|')) { inMock = false; return; }
    if (/\|\s*Mock\s*\|/.test(line)) { inMock = true; return; }
    if (!inMock || /^\|[\s:|-]+$/.test(line)) return;
    for (const m of line.matchAll(/(?<![A-Za-z#])\d+(?:\.\d+)?/g)) {
      docNumbers++;
      if (!numbers.has(Number(m[0]))) say('number in the build spec not in spec.json', `${m[0]} at line ${i + 1}`);
    }
  });
}

// 5. Images.
const at = process.argv.indexOf('--images');
let imageCount = 0;
if (at > 0) {
  const dir = process.argv[at + 1];
  for (const file of [spec.map.file, ...spec.screens.map(s => s.file)]) for (const theme of ['light', 'dark']) {
    if (existsSync(join(dir, `${file}-${theme}.png`))) imageCount++; else say('image missing', `${file}-${theme}.png`);
  }
}

console.log(`numbers in mock.html: ${numberCount}, all in spec.json: ${!findings.some(f => f.startsWith('number'))}`);
console.log(`sentences in mock.html: ${sentenceCount}`);
console.log(`new copy keys: ${Object.keys(spec.copy).length}, each on a screen: ${!findings.some(f => f.startsWith('copy key on no'))}`);
console.log(`shortcuts listed: ${listed.length} of 10`);
console.log(`text styles: ${Object.keys(spec.text).length - 1}` + (docAt > 0 ? `, numbers in the build spec's value tables: ${docNumbers}` : ''));
console.log(`screens: ${spec.screens.length}, map steps: ${spec.map.order.length}` + (at > 0 ? `, images found: ${imageCount} of ${(spec.screens.length + 1) * 2}` : ''));
if (findings.length) { console.log(`\n${findings.length} finding(s):`); findings.forEach(f => console.log('  ' + f)); process.exit(1); }
console.log('nothing in the mock that spec.json lacks');
