// Copies each rendered picture to the owner's folder under a numbered name and builds one contact sheet of them all.
//   bun sheet.mjs [destination]      default: ~/Downloads/Claude/cutling-programmable
import { writeFileSync, mkdirSync, copyFileSync, readdirSync, unlinkSync } from "node:fs";
import { dirname, join } from "node:path";
import { homedir } from "node:os";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const OUT = join(HERE, "out"), DEST = process.argv[2] || join(homedir(), "Downloads", "Claude", "cutling-programmable");
mkdirSync(DEST, { recursive: true });
const groups = [
  ["The three new parts", "What a cutling can now hold, and where a shortcut can run.", [["overview", "01 What a programmable cutling is"]]],
  ["Mac picker (⌘⇧V)", "Runs the shortcut each time, in the background.", [["mac-1-runs", "02 Mac picker - the shortcut runs and is pasted"], ["mac-2-input", "03 Mac picker - a shortcut that reads a blank"], ["mac-3-first-time", "04 Mac picker - the first time, macOS asks"], ["mac-4-fails", "05 Mac picker - when the shortcut gives nothing back"]]],
  ["If and Lookup Table, in every place", "No shortcut, no permission, no waiting.", [["logic", "06 If and Lookup Table - they decide as you fill in"]]],
  ["iPhone and iPad keyboard", "Never runs a shortcut: types the latest value. Its look is the one it has today.", [["kb-1-latest", "07 iPhone keyboard - a fresh value is typed"], ["kb-2-old", "08 iPhone and iPad keyboard - an old value, no value"]]],
  ["iPhone and iPad app", "Runs the shortcut each time, by way of Apple’s Shortcuts.", [["app-1-runs", "09 iPhone app - Shortcuts opens and hands the result back"], ["app-2-fails", "10 iPhone app - when Shortcuts gives nothing back"]]],
  ["Share sheet", "Like the keyboard: the latest value.", [["share-1", "11 Share sheet - Fill a Cutling"]]],
  ["Writing one: the editors", "The same three parts on iPhone and Mac.", [["edit-ios-1", "12 Editor on iPhone - add a Shortcut result"], ["edit-ios-2", "13 Editor on iPhone - If and a lookup table"], ["edit-mac", "14 Editor on Mac - the three in Edit Cutling"]]],
  ["Keeping the value fresh, and older versions", "", [["fresh", "15 Keeping the keyboard fresh - Update Cutling Value"], ["older", "16 Cutling 1.6 shows the new parts as text"]]],
];
const names = new Set(["00 Contact sheet.png"]);
for (const [, , pics] of groups) for (const [id, name] of pics) { copyFileSync(join(OUT, id + ".png"), join(DEST, name + ".png")); names.add(name + ".png"); }
// One folder, one version: a picture this script wrote under an earlier name goes.
for (const f of readdirSync(DEST)) if (/^\d\d .*\.png$/.test(f) && !names.has(f)) unlinkSync(join(DEST, f));
const changes = [
  ["A pill is green with the Shortcuts mark, not Shortcuts-coloured.", "Every pill that becomes text is green today. A second brand’s colour would be the only thing telling them apart, and colour alone is no signal. Pills that decide (If, Otherwise, End If) are grey."],
  ["On the keyboard a fresh value is typed with no age shown.", "The plan put the age on a key every time. Inside its limit the age is not a decision, and text that repeats on every use was cut from fill-ins before. The age shows when it matters: on an old value, a chip, a failure row."],
  ["An old value has its own full-width key.", "A value key is a third of the keyboard’s width; a value and its age do not fit. The full-width key already exists (Look in Copied Text)."],
  ["A card says what macOS will ask before macOS asks.", "The plan showed macOS’s question alone. Clicking that alert closes the picker on a half-written reply, and “Shortcuts Events” is a name nobody knows. This is the card already approved for the other macOS questions."],
  ["On the iPhone the shortcut’s name is typed, not picked.", "The plan’s editor had a shortcut picker everywhere. iOS lets an app run a shortcut by name and gives no way to list them, so only the Mac can list. Run Now proves the name."],
  ["When a run fails, the last value is offered with its age.", "The plan left an empty blank. The device already holds the last value; a row or chip that is never typed for you costs nothing and often is the answer."],
  ["A result that arrives after you typed is a row.", "Not in the plan. Same rule as smart fill-ins: what arrives late never replaces what you typed."],
  ["The lookup pill reads “Courier → Table”.", "The plan had “Courier → Lookup (3)”. The count is not something you read a sentence for."],
];
const refs = [
  ["Apple Shortcuts", "If, Otherwise and End If as three markers around what they govern, and a condition built from three choices. Took the words, the three-choice form, and deleting one marker removing all three."],
  ["TextExpander, Conditional and Optional Sections", "A branch that is not chosen leaves no stray spacing, and fill-ins inside it are not asked. Took both rules. Did not take picking the branch by hand each time: Cutling’s condition reads a value you already gave, or the day."],
  ["Keyboard Maestro and Alfred, Run Shortcut", "On the Mac a shortcut’s result can be typed or pasted, with the input handed in. Took the model; put it inside a snippet instead of a separate workflow."],
  ["TextExpander script snippets", "A script that takes too long times out (5 seconds by default). Took a give-up time, and made the wait escapable: you can type the value while it runs."],
  ["Raycast, dynamic placeholders", "Braces it does not recognise stay plain text. Same rule here for a device still on 1.6."],
];
// Chrome captures at most 16,384 px of height and repeats the page from the top beyond that, so the sheet is rendered
// one section per page and the pages are joined top to bottom.
const page = (body) => `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0} body{font-family:-apple-system,"SF Pro Text",sans-serif;background:#f3f3f5;color:#111;width:2900px;padding:0 60px 30px;-webkit-font-smoothing:antialiased}
h1{font-size:56px;letter-spacing:-1px;padding-top:60px} .lede{font-size:25px;line-height:36px;color:#333;max-width:2500px;margin:16px 0 0} .lede b{color:#006647}
h2{font-size:36px;padding-top:40px;margin:0 0 6px} h2+p{font-size:22px;color:#555;margin-bottom:18px}
img.pic{display:block;margin:0 0 26px;border-radius:26px;box-shadow:0 0 0 1px rgba(0,0,0,.08);max-width:none;zoom:.5}
.two{display:grid;grid-template-columns:1fr 1fr;gap:26px 40px;max-width:2700px;padding-bottom:50px} .two div{background:#fff;border-radius:18px;padding:20px 24px} .two b{display:block;font-size:23px;margin-bottom:8px} .two span{font-size:20px;line-height:29px;color:#444}
</style>${body}<script>addEventListener("load", async () => { await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))); setTimeout(() => { window.__done = true; }, 800); });</script>`;
const head = `<h1>Programmable cutlings: snippets that think (ASG156)</h1>
<p class="lede">Cutling 2.0 lets a cutling type the result of one of your Shortcuts, type a piece of text only if a condition holds, and pick a value from a table. These pictures show every place a cutling is used and both editors: what it looks like when it works, when the value is old or missing, and when the shortcut fails or permission is refused. <b>Nothing here is built.</b> The Mac picker, the keyboard and the fill-in sheets are drawn from the mocks already approved for fill-ins; the keyboard has no new kind of key. Other apps and macOS’s own alert are placeholders.</p>`;
const parts = groups.map(([title, sub, pics], i) => (i ? "" : head) + `<h2>${title}</h2><p>${sub}</p>${pics.map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}">`).join("")}`);
parts.push(`<h2>Changed from the plan (docs/plans/programmable-cutlings/README.md)</h2><p>Each within the plan’s platform facts.</p><div class="two">${changes.map(([t, d]) => `<div><b>${t}</b><span>${d}</span></div>`).join("")}</div>
<h2>Learned from</h2><p>Sources saved in docs/research/programmable-cutlings/.</p><div class="two">${refs.map(([t, d]) => `<div><b>${t}</b><span>${d}</span></div>`).join("")}</div>`);
const jobs = parts.map((body, i) => { const html = join(OUT, `sheet-${i}.html`); writeFileSync(html, page(body)); return { html, png: join(OUT, `sheet-${i}.png`), w: 2900, scale: 1 }; });
writeFileSync(join(OUT, "sheet-job.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "../../smart-fill-ins/mocks/render.mjs"), join(OUT, "sheet-job.json")], { stdio: "inherit" });
execFileSync("magick", [...jobs.map((j) => j.png), "-append", "+repage", join(DEST, "00 Contact sheet.png")], { stdio: "inherit" });
for (const j of jobs) unlinkSync(j.png);
console.log("pictures in " + DEST);
