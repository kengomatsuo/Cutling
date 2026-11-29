// Renders the pictures into ~/Downloads/Claude/cutling-symbol/v4/ (2 pixels per point), and puts the menu bar strips
// there at full resolution (menubar/: each strip at its own 2 pixels per point and enlarged 8 times).
// Before it: bun build.mjs, bun bar-shoot.mjs, bun window-shoot.mjs, bun match.mjs --all --data.
//   bun pictures.mjs [name ...]
import { writeFileSync, mkdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { homedir } from "node:os";
const here = import.meta.dir, dest = `${homedir()}/Downloads/Claude/cutling-symbol/v4`;
export const PICTURES = [["01-symbol", "symbol", 1500], ["02-mac-menu-bar", "menubar", 1560], ["03-control-center-iphone", "control", 940], ["04-share-sheet-iphone", "share", 940], ["05-mac-welcome-window", "welcome", 1240], ["06-shortcuts", "shortcuts", 920]];
if (import.meta.main) {
  mkdirSync(dest, { recursive: true }); mkdirSync(`${here}/out`, { recursive: true });
  const want = process.argv.slice(2);
  const jobs = PICTURES.filter(([n]) => !want.length || want.some((w) => n.includes(w))).map(([name, p, w]) => {
    writeFileSync(`${here}/page-${p}.html`, `<!doctype html><meta charset="utf-8"><title>${name}</title><link rel="stylesheet" href="places.css"><script src="ready.js"></script><body data-p="${p}" style="width:${w}px"><script src="glyphs.js"></script><script src="glyphs.shipped.js"></script><script src="sf.js"></script><script src="places.data.js"></script><script src="bar.data.js"></script><script src="win.data.js"></script><script src="match.data.js"></script><script src="places.js"></script>`);
    return { html: `${here}/page-${p}.html`, png: `${dest}/${name}.png`, w: w * 2, h: 0, scale: 2, rects: `${here}/out/${name}.rects.json`, glyphs: `${here}/out/${name}.glyphs.json` };
  });
  writeFileSync(`${here}/out/jobs.json`, JSON.stringify(jobs));
  const r = spawnSync("bun", [`${here}/render.mjs`, `${here}/out/jobs.json`], { stdio: "inherit" });
  if (r.status) process.exit(r.status);
  // the contact sheet: every picture on one page
  const order = PICTURES.map(([n]) => n);
  writeFileSync(`${here}/page-contact.html`, `<!doctype html><meta charset="utf-8"><script src="ready.js"></script><style>body{margin:0;padding:40px;background:#e6e6ea;font:600 22px system-ui;color:#1d1d1f;width:3760px;box-sizing:border-box}h1{font:700 44px system-ui;margin:0 0 6px}p{font:400 22px system-ui;color:#6e6e73;margin:0 0 30px}.g{columns:2;column-gap:40px}.g div{break-inside:avoid;margin-bottom:40px}.g img{width:100%;display:block;border-radius:18px;box-shadow:0 0 0 1px #d0d0d6}.g span{display:block;margin:0 0 10px}</style><h1>Cutling's symbol: contact sheet</h1><p>Each picture is also a file of its own beside this one, at 2 pixels per point. The menu bar, welcome window and hint are real captures with AppKit's render of the new symbol in place; the iPhone surfaces are drawn. menubar/ holds the bar strips at full resolution.</p><div class="g">${order.map((n) => `<div><span>${n}.png</span><img src="${dest}/${n}.png"></div>`).join("")}</div>`);
  writeFileSync(`${here}/out/jobs.json`, JSON.stringify([{ html: `${here}/page-contact.html`, png: `${dest}/00-contact-sheet.png`, w: 3760, h: 0, scale: 1 }]));
  const c = spawnSync("bun", [`${here}/render.mjs`, `${here}/out/jobs.json`], { stdio: "inherit" });
  if (c.status) process.exit(c.status);
  // crop sheets: every glyph of ours in every picture, cut from the finished PNG at 3 pixels per point, into v3/crops/
  const { readFileSync, existsSync } = await import("node:fs");
  mkdirSync(`${dest}/crops`, { recursive: true });
  const ajobs = [];
  for (const [name] of PICTURES) { const rf = `${here}/out/${name}.glyphs.json`; if (!existsSync(rf)) continue; const rects = JSON.parse(readFileSync(rf, "utf8")); if (!rects.length) continue;
    const k = 3;
    const cells = rects.map(([x, y, w, h], i) => { const pad = Math.max(4, Math.min(14, w * 0.25)); return `<div style="display:inline-block;vertical-align:top;margin:0 6px 6px 0"><div style="width:${(w + 2 * pad) * k}px;height:${(h + 2 * pad) * k}px;overflow:hidden;outline:1px solid #d0d0d6"><img src="${dest}/${name}.png" style="zoom:${k / 2};margin-left:${-(x - pad) * 2}px;margin-top:${-(y - pad) * 2}px;display:block;max-width:none"></div><div style="font:10px system-ui;color:#777">${i + 1} · ${w.toFixed(0)}×${h.toFixed(0)} pt</div></div>`; }).join("");
    writeFileSync(`${here}/page-crops-${name}.html`, `<!doctype html><meta charset="utf-8"><script src="ready.js"></script><body style="margin:12px;background:#fff;width:2400px"><div style="font:600 15px system-ui;margin-bottom:8px">${name}: every Cutling glyph in the picture, cut from the PNG at 3 pixels per point (${rects.length})</div>${cells}`);
    ajobs.push({ html: `${here}/page-crops-${name}.html`, png: `${dest}/crops/${name}.png`, w: 2424, h: 0, scale: 1 }); }
  writeFileSync(`${here}/out/jobs.json`, JSON.stringify(ajobs));
  const a = spawnSync("bun", [`${here}/render.mjs`, `${here}/out/jobs.json`], { stdio: "inherit" });
  if (a.status) process.exit(a.status);
  // the menu bar strips at full resolution: as captured or composed (2 pixels per point), and enlarged 8 times without smoothing
  const { loadPng, writePng, zoom } = await import("./bar.mjs"); const { readdirSync, copyFileSync } = await import("node:fs");
  mkdirSync(`${dest}/menubar`, { recursive: true });
  for (const f of readdirSync(`${here}/real`).filter((f) => /^bar-.*\.png$/.test(f))) { const name = f.replace(/^bar-/, "").replace(".png", ""); copyFileSync(`${here}/real/${f}`, `${dest}/menubar/${name}@2x.png`); const c = loadPng(`${here}/real/${f}`), z = zoom(c, 8); writePng(`${dest}/menubar/${name}-8x.png`, z.W, z.H, z.d); }
  // today's strip and the new one in one picture, today above: the real bar, the light redraw, the dark redraw
  for (const kind of ["", "-light", "-dark"]) { const a = loadPng(`${here}/real/bar-today${kind}.png`), b = loadPng(`${here}/real/bar-after${kind}.png`), gap = 4, W = Math.max(a.W, b.W), H = a.H + gap + b.H, d = new Uint8Array(W * H * 4);
    for (const [c, top] of [[a, 0], [b, a.H + gap]]) for (let y = 0; y < c.H; y++) d.set(c.d.subarray(y * c.W * 4, (y + 1) * c.W * 4), ((top + y) * W) * 4);
    writePng(`${dest}/menubar/today-over-after${kind}@2x.png`, W, H, d); const z = zoom({ W, H, d }, 8); writePng(`${dest}/menubar/today-over-after${kind}-8x.png`, z.W, z.H, z.d); }
  console.log(`${dest}/menubar: ${readdirSync(`${dest}/menubar`).length} files`);
  process.exit(0);
}
