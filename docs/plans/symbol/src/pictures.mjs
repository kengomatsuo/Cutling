// Renders the pictures into ~/Downloads/Claude/cutling-symbol/ (2 pixels per point).
//   bun pictures.mjs [name ...]
import { writeFileSync, mkdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { homedir } from "node:os";
const here = import.meta.dir, dest = `${homedir()}/Downloads/Claude/cutling-symbol`;
export const PICTURES = [["01-symbol", "symbol", 1500], ["02-directions", "directions", 1500], ["03-mac-menu-bar", "menubar", 1560], ["04-control-center-iphone", "control", 1340], ["05-share-sheet-iphone", "share", 1340], ["06-shortcuts", "shortcuts", 920], ["07-mac-welcome-window", "welcome", 1720]];
if (import.meta.main) {
  mkdirSync(dest, { recursive: true }); mkdirSync(`${here}/out`, { recursive: true });
  const want = process.argv.slice(2);
  const jobs = PICTURES.filter(([n]) => !want.length || want.some((w) => n.includes(w))).map(([name, p, w]) => {
    writeFileSync(`${here}/page-${p}.html`, `<!doctype html><meta charset="utf-8"><title>${name}</title><link rel="stylesheet" href="places.css"><script src="ready.js"></script><body data-p="${p}" style="width:${w}px"><script src="glyphs.js"></script><script src="sf.js"></script><script src="places.data.js"></script><script src="places.js"></script>`);
    return { html: `${here}/page-${p}.html`, png: `${dest}/${name}.png`, w: w * 2, h: 0, scale: 2 };
  });
  writeFileSync(`${here}/out/jobs.json`, JSON.stringify(jobs));
  const r = spawnSync("bun", [`${here}/render.mjs`, `${here}/out/jobs.json`], { stdio: "inherit" });
  if (r.status) process.exit(r.status);
  // the contact sheet: every picture on one page
  const order = ["01-symbol", "03-mac-menu-bar", "04-control-center-iphone", "05-share-sheet-iphone", "07-mac-welcome-window", "06-shortcuts", "02-directions"];
  writeFileSync(`${here}/page-contact.html`, `<!doctype html><meta charset="utf-8"><script src="ready.js"></script><style>body{margin:0;padding:40px;background:#e6e6ea;font:600 22px system-ui;color:#1d1d1f;width:3760px;box-sizing:border-box}h1{font:700 44px system-ui;margin:0 0 6px}p{font:400 22px system-ui;color:#6e6e73;margin:0 0 30px}.g{columns:2;column-gap:40px}.g div{break-inside:avoid;margin-bottom:40px}.g img{width:100%;display:block;border-radius:18px;box-shadow:0 0 0 1px #d0d0d6}.g span{display:block;margin:0 0 10px}</style><h1>Cutling's symbol: contact sheet</h1><p>Each picture is also a file of its own beside this one, at 2 pixels per point. Recommended: A, the fan.</p><div class="g">${order.map((n) => `<div><span>${n}.png</span><img src="${dest}/${n}.png"></div>`).join("")}</div>`);
  writeFileSync(`${here}/out/jobs.json`, JSON.stringify([{ html: `${here}/page-contact.html`, png: `${dest}/00-contact-sheet.png`, w: 3760, h: 0, scale: 1 }]));
  const c = spawnSync("bun", [`${here}/render.mjs`, `${here}/out/jobs.json`], { stdio: "inherit" });
  process.exit(c.status ?? 1);
}
