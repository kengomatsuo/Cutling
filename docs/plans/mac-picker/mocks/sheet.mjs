// Builds the owner's pictures from out/: every frame with its label printed above it, and one contact sheet.
//   bun sheet.mjs [destination]      default: ~/Downloads/Claude/cutling-mac-picker
import { readFileSync, writeFileSync, mkdirSync, copyFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { homedir } from "node:os";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const OUT = join(HERE, "out"), DEST = process.argv[2] || join(homedir(), "Downloads", "Claude", "cutling-mac-picker");
const REFS = join(homedir(), "Shared", "inspo", "cutling-mac-picker", "shots");
mkdirSync(DEST, { recursive: true });
const FONT = "/System/Library/Fonts/SFNS.ttf";
const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");

const today = [
  ["today-saved", "Today · Saved", "Real capture (store screenshot 01_Picker)."],
  ["today-pinned", "Today · Saved with Pinned", "Real capture."],
  ["today-history", "Today · History", "Real capture (store screenshot 02_History)."],
  ["today-fill-in", "Today · Fill-in", "Real capture, Debug build of 29 Nov."],
  ["today-dark-pinned", "Today · Dark · Saved with Pinned", "Real capture; the pointer is over Wi-Fi Password."],
  ["today-dark-history", "Today · Dark · History", "Real capture."],
];

// 1. Each picture on its own with its label above it.
function label(src, dst, title, sub) {
  const w = Number(execFileSync("magick", ["identify", "-format", "%w", src]).toString());
  const big = Math.max(30, Math.round(w / 30)), small = Math.round(big * 0.62), pad = Math.round(big * 0.7);
  const band = pad + big + (sub ? Math.round(small * 1.9) : 0) + pad;
  const args = [src, "-background", "white", "-alpha", "remove", "-gravity", "north", "-splice", `0x${band}`, "-font", FONT, "-fill", "#111", "-pointsize", String(big), "-annotate", `+0+${pad}`, title];
  if (sub) args.push("-fill", "#666", "-pointsize", String(small), "-annotate", `+0+${pad + big + Math.round(small * 0.5)}`, sub);
  execFileSync("magick", [...args, dst]);
}
const fit = (t, n) => (t.length > n ? t.slice(0, t.lastIndexOf(" ", n)) + "\n" + t.slice(t.lastIndexOf(" ", n) + 1) : t);
for (const [id, title, sub] of today) label(join(OUT, "today", id + ".png"), join(DEST, id + ".png"), title, sub);
for (const f of S.frames) label(join(OUT, f.id + ".png"), join(DEST, f.id + ".png"), f.label, fit(f.note || "", (f.w || 520) > 600 ? 120 : 62));

// 2. The contact sheet.
const F = Object.fromEntries(S.frames.map((f) => [f.id, f]));
const img = (id, w) => `<img src="${join(OUT, id + ".png")}" style="width:${w}px">`;
const cell = (id, w) => `<figure>${img(id, w || (F[id].w || 520))}<figcaption><b>${esc(F[id].label)}</b>${F[id].note ? `<span>${esc(F[id].note)}</span>` : ""}</figcaption></figure>`;
const pair = (t, a, text) => `<div class="pair"><div class="two"><figure><img src="${join(OUT, "today", t + ".png")}" style="width:${t === "today-fill-in" ? 420 : 360}px" class="real"><figcaption><b>${esc(today.find((x) => x[0] === t)[1])}</b><span>Real capture</span></figcaption></figure><div class="to">→</div><figure>${img(a, 520)}<figcaption><b>${esc(F[a].label)}</b><span>Mock</span></figcaption></figure></div><p>${esc(text)}</p></div>`;
const D = S.directions;
const refs = [
  ["spotlight-clipboard-tahoe.jpg", "Spotlight's clipboard list (macOS 26, kept in 27)", "Field on top, More holds Clear History, two-line rows with kind and time, a round action per row, no footer."],
  ["spotlight-action-tahoe.jpg", "Spotlight filling an action's blanks", "The blanks are typed in the field; candidates list below; the chosen row is a rounded fill."],
  ["spotlight-search-tahoe.jpg", "Spotlight's modes", "Round buttons beside the field, Command-1 to 4."],
  ["macos27-macstories-1.png", "The Siri panel, macOS 27", "One glass sheet, large radius, round buttons, a capsule field."],
  ["macos27-9to5-a.jpg", "macOS 27 controls", "Capsules and circles; a rounded selection; coloured glyphs."],
  ["raycast-snippets.png", "Raycast snippets", "Every action with its key beside it: Return, Command-E, Command-D, Command-Shift-P."],
  ["raycast-clipboard-history.png", "Raycast clipboard history", "List and detail side by side (direction B)."],
  ["alfred-clipboard-viewer.png", "Alfred clipboard viewer", "A Return glyph on the selected row; the copy time under the preview."],
  ["maccy-instructions.png", "Maccy", "A plain menu with Command-number keys (direction C)."],
  ["paste-hero.png", "Paste", "A shelf of cards (direction D)."],
  ["cutling-ios-grid.png", "Cutling on iPhone", "Symbol and colour identify a cutling; glass search capsule; + and More top right."],
];
const keys = (rows) => rows.map(([k, v]) => `<tr><td class="k">${esc(k)}</td><td>${esc(v)}</td></tr>`).join("");
const html = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0} body{font-family:-apple-system,"SF Pro Text",sans-serif;background:#f3f3f5;color:#111;width:3440px;padding:70px 80px 90px;-webkit-font-smoothing:antialiased}
h1{font-size:64px;letter-spacing:-1px} .lede{font-size:30px;line-height:42px;color:#333;max-width:2600px;margin:18px 0 6px} .lede b{color:#006647}
h2{font-size:44px;margin:84px 0 8px;letter-spacing:-.5px} .sub{font-size:25px;line-height:36px;color:#555;max-width:2700px;margin-bottom:26px}
.row{display:flex;flex-wrap:wrap;gap:34px 30px;align-items:flex-start}
figure{display:flex;flex-direction:column;gap:12px} figure img{display:block;border-radius:22px;box-shadow:0 2px 14px rgba(0,0,0,.12)} figure img.real{border-radius:14px;box-shadow:0 0 0 1px rgba(0,0,0,.12),0 8px 30px rgba(0,0,0,.14)}
figcaption{font-size:20px;line-height:27px;max-width:520px} figcaption b{display:block;font-size:22px} figcaption span{color:#666;display:block}
.pairs{display:grid;grid-template-columns:repeat(3,1fr);gap:50px 40px} .pair{background:#fff;border-radius:30px;padding:28px 28px 24px} .two{display:flex;align-items:center;justify-content:center;gap:18px} .to{font-size:44px;color:#999} .pair p{font-size:22px;line-height:31px;color:#333;margin-top:16px}
.wide figcaption{max-width:1100px}
table{border-collapse:collapse;font-size:23px;line-height:32px} td{padding:7px 26px 7px 0;vertical-align:top;border-top:1px solid #ddd} td.k{white-space:nowrap;font-weight:600;font-size:24px;min-width:150px}
.cols{display:flex;gap:90px} .cols h3{font-size:27px;margin-bottom:10px}
.dir{background:#fff;border-radius:30px;padding:28px;display:flex;flex-direction:column;gap:14px} .dir h3{font-size:28px} .dir p{font-size:21px;line-height:30px;color:#444;max-width:900px} .dir p b{color:#111}
.refs{display:grid;grid-template-columns:repeat(6,1fr);gap:30px} .refs figure img{width:100%;height:300px;object-fit:contain;background:#fff;border-radius:16px} .refs figcaption{max-width:none}
.badge{display:inline-block;background:#17BB8A;color:#04130D;font-size:22px;font-weight:700;border-radius:20px;padding:5px 16px;vertical-align:8px;margin-left:14px}
</style>
<h1>Cutling's Mac picker, reimagined (ASG271)</h1>
<p class="lede">The job: from anywhere on the Mac, put one saved cutling or one recent copy into the text being written, in a few keystrokes. Today's picker cannot be driven from the keyboard at all (no arrow keys, no Return), keeps five unlabelled icons on screen for commands used once a month, and says nothing after it copies. Nothing below is built. Recommended: <b>${esc(D.A.name)}</b>.</p>

<h2>Today beside A</h2><p class="sub">Left of each arrow is the app as it runs today (real captures of the 29 November Debug build and the store screenshots); right is the mock, on the same seed data.</p>
<div class="pairs">
${pair("today-saved", "A-01-saved", "Five footer icons become New and More beside the search field. Each row gets a solid tile in the cutling's colour and its whole value on one line. The first row is selected and says what Return does.")}
${pair("today-pinned", "A-02-pinned", "The same Pinned and Cutlings groups. The grey header bars and the row hairlines go; selection and hover are rounded fills. Hovering a row offers Preview and its menu.")}
${pair("today-history", "A-03-history", "Every copy says what it is and when it was copied, grouped by day. Clear History moves from the footer to the Today header. Hover offers Save as Cutling, which today hides in the right-click menu.")}
${pair("today-fill-in", "A-06-fill-in-1", "Today the form covers the list while the search field stays above it, idle. In A the blank is typed in that field, the text shows where the blank sits, and saved values are an arrow key away.")}
${pair("today-dark-pinned", "A-30-dark-pinned", "Dark. The selection keeps Cutling's green with dark text (8:1), as the fill-in chips already do.")}
${pair("today-dark-history", "A-31-dark-history", "Dark history.")}
</div>

<h2>A in place <span class="badge">recommended</span></h2><p class="sub"><b>Learned from:</b> ${esc(D.A.from)} <b>Its own:</b> ${esc(D.A.own)}</p>
<div class="row wide">${cell("A-00-in-place-shortcut", 1120)}${cell("A-00-in-place-menu-bar", 1120)}</div>

<h2>A · every state</h2><p class="sub">One panel, 400 by 560 points, the same from the menu bar and from the shortcut.</p>
<div class="row">${["A-01-saved", "A-02-pinned", "A-03-history", "A-04-search", "A-05-search-none", "A-21-many"].map((i) => cell(i)).join("")}</div>
<h2>A · fill-in, images, preview</h2>
<div class="row">${["A-06-fill-in-1", "A-07-fill-in-2"].map((i) => cell(i)).join("")}${cell("A-08-image", 860)}${cell("A-09-text-preview", 860)}</div>
<h2>A · menus, empty, permission, tour, feedback</h2>
<div class="row">${["A-10-row-menu", "A-11-history-menu", "A-12-more-menu", "A-13-new-menu", "A-14-empty-saved", "A-15-empty-history", "A-16-history-off", "A-17-permission", "A-18-tour", "A-19-copied", "A-20-clear-history"].map((i) => cell(i)).join("")}</div>
<h2>A · dark</h2>
<div class="row">${["A-30-dark-pinned", "A-31-dark-history", "A-32-dark-fill-in", "A-35-dark-search", "A-34-dark-permission", "A-36-dark-empty"].map((i) => cell(i)).join("")}${cell("A-33-dark-image", 860)}</div>

<h2>A · the keys</h2><p class="sub">${esc(S.keys.about)}</p>
<div class="cols"><div><h3>In the list</h3><table>${keys(S.keys.list)}</table></div><div><h3>In a fill-in</h3><table>${keys(S.keys.fillIn)}</table></div></div>

<h2>Three other shapes</h2><p class="sub">Each is a different kind of answer to the same job, drawn once to be compared; none is specified.</p>
<div class="row">
<div class="dir"><h3>${esc(D.B.name)}</h3><div class="row">${img("B-01-two-pane", 780)}${img("B-02-two-pane-fill-in", 780)}</div><p><b>From:</b> ${esc(D.B.from)} <b>For:</b> the whole cutling is always in view, and the fill-in sits beside the list. <b>Against:</b> 720 points wide beside the pointer covers the text you are writing; under the menu bar icon it is the widest thing on the bar; the detail pane is empty work for a one-line cutling.</p></div>
<div class="dir"><h3>${esc(D.C.name)}</h3>${img("C-01-menu", 520)}<p><b>From:</b> ${esc(D.C.from)} <b>For:</b> the smallest and most familiar. <b>Against:</b> names only, so two cutlings with like names cannot be told apart; no place for a fill-in, a picture or a preview.</p></div>
<div class="dir"><h3>${esc(D.D.name)}</h3>${img("D-01-cards", 560)}<p><b>From:</b> ${esc(D.D.from)} <b>For:</b> one look on iPhone and Mac. <b>Against:</b> six in view where A shows nine; arrow keys in two directions; text cutlings look alike as cards.</p></div>
</div>

<h2>Learned from</h2><p class="sub">Saved in ~/Shared/inspo/cutling-mac-picker with a comparing line each (notes.md).</p>
<div class="refs">${refs.map(([f, t, d]) => `<figure><img src="${join(REFS, f)}"><figcaption><b>${esc(t)}</b><span>${esc(d)}</span></figcaption></figure>`).join("")}</div>
<script>addEventListener("load", async () => { await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))); setTimeout(() => { window.__done = true; }, 800); });</script>`;
writeFileSync(join(OUT, "sheet.html"), html);
writeFileSync(join(OUT, "sheet-job.json"), JSON.stringify([{ html: join(OUT, "sheet.html"), png: join(DEST, "contact-sheet.png"), w: 3440, h: 0 }]));
execFileSync("bun", [join(HERE, "render.mjs"), join(OUT, "sheet-job.json")], { stdio: "inherit" });
console.log("pictures in " + DEST);
