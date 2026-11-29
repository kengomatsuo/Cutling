// Writes the before-and-after pictures: one per sheet in spec.json's "sheets" (a window, or a pane of Settings) with every
// state as a row of Today light, New light, Today dark, New dark; and one per state under states/.
//   bun sheet.mjs [out-folder]          default ~/Downloads/Claude/cutling-mac-windows
// Today's side is the real app (today/*.png, shot by capture/cap.py); the new side is out/<id>-<theme>.png from build.mjs.
import { readFileSync, writeFileSync, mkdirSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";
import { homedir } from "node:os";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const OUT = process.argv[2] || join(homedir(), "Downloads/Claude/cutling-mac-windows");
mkdirSync(join(OUT, "states"), { recursive: true });
mkdirSync(join(HERE, "out/sheets"), { recursive: true });
const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");
const frame = (id) => S.frames.find((f) => f.id === id);

// one of today's captures
function capture(name, theme) {
  const one = join(HERE, "today", `${name}-${theme}.png`);
  if (existsSync(one)) return `<img class="cap" src="file://${one}">`;
  // a window with a sheet or an alert over it: screencapture -l returns the pair whichever of the two is asked for
  for (const i of [1, 0]) { const both = join(HERE, "today", `${name}-${theme}-${i}.png`); if (existsSync(both)) return `<img class="cap" src="file://${both}">`; }
  return "";
}
function todayCell(f, theme, cols) {
  const caps = (f.today || []).map((n) => capture(n, theme)).filter(Boolean);
  const note = f.todayNote ? `<div class="tnote">${esc(f.todayNote)}</div>` : "";
  if (!caps.length) return `<div class="cell today ${theme} empty">${note || '<div class="tnote">Not captured.</div>'}</div>`;
  return `<div class="cell today ${theme}"><div class="caps" style="grid-template-columns:repeat(${Math.min(cols, caps.length)}, max-content)">${caps.join("")}</div>${note}</div>`;
}
const newCell = (f, theme) => `<div class="cell new"><img class="shot" src="file://${join(HERE, "out", `${f.id}-${theme}.png`)}"></div>`;

const css = `
* { box-sizing: border-box; margin: 0; padding: 0; }
body { font-family: -apple-system, "SF Pro Text", sans-serif; -webkit-font-smoothing: antialiased; background: #F3F2EE; color: #1b1b1d; padding: 56px 56px 72px; width: max-content; }
h1 { font-size: 40px; font-weight: 700; letter-spacing: -0.5px; }
.kicker { font-size: 15px; color: #6b6b70; margin-bottom: 8px; }
.lead { font-size: 19px; line-height: 27px; color: #4a4a4f; margin-top: 10px; max-width: 1100px; }
.state { margin-top: 56px; }
.state h2 { font-size: 24px; font-weight: 650; }
.state .n { font-size: 16px; line-height: 23px; color: #4a4a4f; margin-top: 4px; max-width: 1100px; }
.grid { display: grid; grid-auto-flow: column; grid-auto-columns: max-content; gap: 14px; margin-top: 16px; align-items: start; }
.col h3 { font-size: 13px; font-weight: 600; letter-spacing: 0.4px; text-transform: uppercase; color: #6b6b70; margin-bottom: 8px; }
.col h3 b { color: #0a7d5b; }
.cell { border-radius: 18px; overflow: hidden; }
.cell.new img.shot { display: block; zoom: 0.5; }
.cell.today { padding: 56px; min-width: 520px; background:
  radial-gradient(60% 50% at 18% 12%, #f3e6cf 0%, transparent 70%), radial-gradient(55% 60% at 88% 20%, #9db4cc 0%, transparent 72%),
  radial-gradient(70% 60% at 70% 96%, #d79a62 0%, transparent 70%), radial-gradient(60% 60% at 8% 92%, #7f93ad 0%, transparent 70%),
  conic-gradient(from 210deg at 46% 54%, #e8d8bf, #c9b392, #b7c4d2, #efe2cb, #d9b88f, #e8d8bf); }
.cell.today.dark { background:
  radial-gradient(60% 50% at 18% 12%, #4a3a52 0%, transparent 70%), radial-gradient(55% 60% at 88% 20%, #1f3a5a 0%, transparent 72%),
  radial-gradient(70% 60% at 70% 96%, #7a4a26 0%, transparent 70%), radial-gradient(60% 60% at 8% 92%, #16263c 0%, transparent 70%),
  conic-gradient(from 210deg at 46% 54%, #2a2433, #1c2536, #3a2c2a, #232b3d, #40302a, #2a2433); }
.caps { display: grid; gap: 28px; align-items: start; }
img.cap { display: block; zoom: 0.5; filter: drop-shadow(0 24px 40px rgba(0,0,0,.34)) drop-shadow(0 0 1px rgba(0,0,0,.5)); }
.tnote { font-size: 15px; line-height: 22px; max-width: 408px; background: rgba(255,255,255,.82); color: #2a2a2e; border-radius: 12px; padding: 14px 16px; }
.cell.today.dark .tnote { background: rgba(30,30,34,.82); color: #f1f1f3; }
.caps + .tnote { margin-top: 28px; }
`;
const ready = `<script>window.READY_WAIT = 600;</script><script src="file://${join(HERE, "ready.js")}"></script>`;
const page = (body) => `<!doctype html><html><head><meta charset="utf-8"><style>${css}</style></head><body>${body}${ready}</body></html>`;

function stateBlock(f, cols, stacked) {
  const col = (title, cell) => `<div class="col"><h3>${title}</h3>${cell}</div>`;
  const light = col("Today · light", todayCell(f, "light", cols)) + col("<b>New</b> · light", newCell(f, "light"));
  const dark = col("Today · dark", todayCell(f, "dark", cols)) + col("<b>New</b> · dark", newCell(f, "dark"));
  const grids = stacked ? `<div class="grid">${light}</div><div class="grid">${dark}</div>` : `<div class="grid">${light}${dark}</div>`;
  return `<div class="state"><h2>${esc(f.label)}</h2>${f.note ? `<div class="n">${esc(f.note)}</div>` : ""}${grids}</div>`;
}

const jobs = [];
for (const sh of S.sheets) {
  const frames = sh.frames.map(frame);
  const html = page(`<div class="kicker">Cutling for Mac · the other windows, reimagined (ASG272) · today's app beside the new design</div><h1>${esc(sh.title)}</h1>${sh.lead ? `<div class="lead">${esc(sh.lead)}</div>` : ""}` + frames.map((f) => stateBlock(f, 2, false)).join(""));
  const file = join(HERE, "out/sheets", sh.file + ".html");
  writeFileSync(file, html);
  jobs.push({ html: file, png: join(OUT, sh.file + ".png"), auto: true, scale: 1.5, w: 9000 });
}
for (const f of S.frames) {
  const file = join(HERE, "out/sheets", f.id + ".html");
  writeFileSync(file, page(`<div class="state" style="margin-top:0">${stateBlock(f, 2, true).replace('<div class="state">', "")}`));
  jobs.push({ html: file, png: join(OUT, "states", f.id + ".png"), auto: true, scale: 2, w: 9000 });
}
const only = process.env.ONLY;
const run = only ? jobs.filter((j) => j.png.includes(only)) : jobs;
writeFileSync(join(HERE, "out/sheets/jobs.json"), JSON.stringify(run));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out/sheets/jobs.json")], { stdio: "inherit" });
