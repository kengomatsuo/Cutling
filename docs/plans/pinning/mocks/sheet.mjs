// Builds the labelled pictures and the contact sheet for the owner from out/png and spec.json.
//   bun sheet.mjs [destination folder]      default: ~/Downloads/Claude/cutling-pinning
// Each picture keeps its screen whole and prints its direction and screen above it (owner-pictures-labelled).
import { readFileSync, writeFileSync, mkdirSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { homedir } from "node:os";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const PNG = join(HERE, "out", "png");
const labels = JSON.parse(readFileSync(join(HERE, "out", "labels.json"), "utf8"));
const DEST = process.argv[2] || join(homedir(), "Downloads", "Claude", "cutling-pinning");
mkdirSync(DEST, { recursive: true });
const FONT = "/System/Library/Fonts/SFNS.ttf";

const rows = ["today", "A", "B", "C"];
const frames = readdirSync(PNG).filter((f) => !f.startsWith("cal-") && f.endsWith(".png")).sort();
const byRow = Object.fromEntries(rows.map((r) => [r, frames.filter((f) => f.startsWith(r + "-"))]));

// 1. Each picture on its own, with its label above it.
for (const f of frames) {
  const id = f.replace(/\.png$/, ""), label = labels[id];
  const real = id.startsWith("today") && !id.includes("menu");
  const sub = real ? "Real capture" : id.startsWith("today") ? "Drawn from the app's code (no capture exists)" : "Mock: drawn on the real capture of this screen";
  const w = Number(execFileSync("magick", ["identify", "-format", "%w", join(PNG, f)]).toString());
  const big = Math.round(w / 26), small = Math.round(w / 40), band = big + small + Math.round(w / 14);
  execFileSync("magick", [join(PNG, f), "-background", "white", "-alpha", "remove", "-gravity", "north", "-splice", `0x${band}`,
    "-font", FONT, "-fill", "#111", "-pointsize", String(big), "-annotate", `+0+${Math.round(w / 40)}`, label,
    "-fill", "#666", "-pointsize", String(small), "-annotate", `+0+${Math.round(w / 40) + big + Math.round(w / 90)}`, sub,
    join(DEST, f)]);
}

// 2. The contact sheet: one row per direction, its sources and tradeoffs printed above the row.
const H = 620;
const esc = (t) => t.replace(/&/g, "&amp;").replace(/</g, "&lt;");
let body = `<h1>Pinning for Cutling (ASG262): three directions</h1>
<p class="lede">Each row is one direction on every surface. Mocks are drawn on the app's real captures (drawn cards measured to within 1 px of the real ones). Recommended: <b>${esc(S.directions[S.recommended].name)}</b>.</p>`;
for (const r of rows) {
  const d = S.directions[r];
  body += `<section class="${r === S.recommended ? "rec" : ""}"><div class="head"><h2>${esc(d.name)}${r === S.recommended ? ' <span class="tag">Recommended</span>' : ""}</h2>
  <p class="from">Learned from: ${esc(d.from)}</p>
  <div class="pc">${d.pros.length ? `<ul class="pro">${d.pros.map((x) => `<li>${esc(x)}</li>`).join("")}</ul>` : ""}<ul class="con">${d.cons.map((x) => `<li>${esc(x)}</li>`).join("")}</ul></div></div><div class="row">`;
  for (const f of byRow[r]) {
    const id = f.replace(/\.png$/, "");
    body += `<figure><img src="${join(PNG, f)}" style="height:${H}px"><figcaption>${esc(labels[id].replace(/^[ABC] · |^Today · /, ""))}</figcaption></figure>`;
  }
  body += `</div></section>`;
}
const html = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0}
body{font-family:-apple-system,system-ui,sans-serif;background:#ECECEF;color:#111;padding:48px 56px;width:max-content}
h1{font-size:44px;font-weight:700;letter-spacing:-0.5px}
.lede{font-size:22px;color:#444;margin:10px 0 28px;max-width:1500px}
section{background:#fff;border-radius:28px;padding:28px 32px 30px;margin-bottom:28px}
section.rec{box-shadow:0 0 0 4px #00BC88}
h2{font-size:32px;font-weight:700}
.tag{font-size:18px;font-weight:600;color:#fff;background:#007350;border-radius:99px;padding:4px 12px;vertical-align:6px}
.from{font-size:19px;color:#555;margin:6px 0 10px}
.pc{display:flex;gap:40px;font-size:19px;line-height:1.4;margin-bottom:18px}
ul{padding-left:0;list-style:none;max-width:1100px}
li{padding-left:28px;position:relative}
.pro li:before{content:"+";position:absolute;left:4px;color:#007350;font-weight:700}
.con li:before{content:"–";position:absolute;left:4px;color:#B4232A;font-weight:700}
.row{display:flex;gap:22px;align-items:flex-start}
figure{display:flex;flex-direction:column;gap:10px}
img{border-radius:14px;box-shadow:0 0 0 1px rgba(0,0,0,0.12)}
figcaption{font-size:17px;color:#333;max-width:300px}
</style><body>${body}<script src="${join(HERE, "ready.js")}"></script>`;
writeFileSync(join(HERE, "out", "sheet.html"), html);
const jobs = [{ html: join(HERE, "out", "sheet.html"), png: join(DEST, "contact-sheet.png"), w: 2700, h: 0 }];
writeFileSync(join(HERE, "out", "sheet-jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out", "sheet-jobs.json")], { stdio: "inherit" });
console.log(`${frames.length} pictures and contact-sheet.png in ${DEST}`);
