// Renders every sheet and every screen in spec.json, light and dark, into the folder given as the first argument.
//   node render.mjs ~/Downloads/Claude/cutling-walkthrough [ids...]     ids: flow, motion, a sheet id (03) or a screen id (F2)
// Sheets land in the folder; single screens in its screens/ folder. Needs playwright-core (the house's playwright-cli
// brings it) and Google Chrome.
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, existsSync } from 'node:fs';
import { join, dirname, extname, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { homedir } from 'node:os';

const here = dirname(fileURLToPath(import.meta.url));
const out = process.argv[2];
if (!out) { console.error('usage: node render.mjs <output folder> [ids]'); process.exit(2); }
mkdirSync(join(out, 'screens'), { recursive: true });
const spec = JSON.parse(readFileSync(join(here, 'spec.json'), 'utf8'));
const only = process.argv.slice(3);

let pw;
try { pw = await import('playwright-core'); }
catch { pw = await import(join(homedir(), '.bun/install/global/node_modules/playwright-core/index.mjs')); }

const types = { '.html': 'text/html', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg' };
const server = createServer((req, res) => {
  const file = join(here, normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)));
  if (!file.startsWith(here) || !existsSync(file)) { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': types[extname(file)] || 'application/octet-stream' }).end(readFileSync(file));
});
await new Promise(done => server.listen(0, '127.0.0.1', done));
const base = `http://127.0.0.1:${server.address().port}/mock.html`;

const jobs = [
  { id: 'flow', query: 'sheet=flow', file: spec.flow.file },
  ...spec.sheets.map(s => ({ id: s.id, query: `sheet=${s.id}`, file: s.file })),
  { id: 'motion', query: 'sheet=motion', file: spec.motionSheet.file },
  ...spec.screens.map(s => ({ id: s.id, query: `screen=${s.id}`, file: join('screens', s.id) })),
].filter(j => !only.length || only.includes(j.id));

const browser = await pw.chromium.launch({ executablePath: `${process.env.HOME}/.claude/scripts/headless-chrome`, headless: true });
let failed = 0;
for (const job of jobs) for (const theme of ['light', 'dark']) {
  // Measured on one page, shot on a second opened at that exact size: resizing a drawn page left tiles in the shot.
  const url = `${base}?${job.query}&theme=${theme}`, errors = [];
  const drawn = async (viewport, scale = spec.chrome.artboard.scale) => {
    const page = await browser.newPage({ deviceScaleFactor: scale, viewport });
    page.on('pageerror', e => errors.push(e.message));
    await page.goto(url);
    await page.waitForFunction(() => document.documentElement.dataset.size, null, { timeout: 15000 });
    return page;
  };
  try {
    const probe = await drawn({ width: 6000, height: 3000 }, 1);
    const [w, h] = (await probe.evaluate(() => document.documentElement.dataset.size)).split('x').map(Number);
    await probe.close();
    const page = await drawn({ width: w, height: h });
    const file = join(out, `${job.file}-${theme}.png`);
    await page.screenshot({ path: file });
    await page.close();
    console.log(`${job.id} ${theme} ${w}x${h} ${file}`);
  } catch (e) { failed++; console.error(`FAILED ${job.id} ${theme}: ${errors.join('; ') || e.message}`); }
}
await browser.close();
server.close();
process.exit(failed ? 1 : 0);
