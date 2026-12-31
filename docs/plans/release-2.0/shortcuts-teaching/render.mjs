// Renders every artboard in spec.json, light and dark, into the folder given as the first argument.
//   node render.mjs ~/Downloads/Claude/cutling-shortcuts-teaching [screen ids...]
// Needs playwright-core (the house's playwright-cli brings it) and Google Chrome.
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, existsSync } from 'node:fs';
import { join, dirname, extname, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { homedir } from 'node:os';

const here = dirname(fileURLToPath(import.meta.url));
const out = process.argv[2];
if (!out) { console.error('usage: node render.mjs <output folder> [screen ids]'); process.exit(2); }
mkdirSync(out, { recursive: true });
const spec = JSON.parse(readFileSync(join(here, 'spec.json'), 'utf8'));
const only = process.argv.slice(3);

let pw;
try { pw = await import('playwright-core'); }
catch { pw = await import(join(homedir(), '.bun/install/global/node_modules/playwright-core/index.mjs')); }

const types = { '.html': 'text/html', '.json': 'application/json', '.png': 'image/png' };
const server = createServer((req, res) => {
  const file = join(here, normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)));
  if (!file.startsWith(here) || !existsSync(file)) { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': types[extname(file)] || 'application/octet-stream' }).end(readFileSync(file));
});
await new Promise(done => server.listen(0, '127.0.0.1', done));
const base = `http://127.0.0.1:${server.address().port}/mock.html`;

const browser = await pw.chromium.launch({ executablePath: `${process.env.HOME}/.claude/scripts/headless-chrome`, headless: true });
const jobs = [{ id: 'map', file: spec.map.file }, ...spec.screens.map(s => ({ id: s.id, file: s.file }))].filter(j => !only.length || only.includes(j.id));
let failed = 0;
for (const job of jobs) for (const theme of ['light', 'dark']) {
  // Measured on one page, shot on a second opened at that exact size: resizing a drawn page left tiles in the shot.
  const url = `${base}?screen=${job.id}&theme=${theme}`, errors = [];
  const drawn = async viewport => {
    const page = await browser.newPage({ deviceScaleFactor: spec.chrome.artboard.scale, viewport });
    page.on('pageerror', e => errors.push(e.message));
    await page.goto(url);
    await page.waitForFunction(() => document.documentElement.dataset.size, null, { timeout: 15000 });
    return page;
  };
  try {
    const probe = await drawn({ width: 4000, height: 3000 });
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
