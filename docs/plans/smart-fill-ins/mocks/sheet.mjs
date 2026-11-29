// Copies each rendered picture to the owner's folder under a numbered name and builds one contact sheet of them all.
//   bun sheet.mjs [destination]      default: ~/Downloads/Claude/cutling-smart-fill-ins
import { writeFileSync, mkdirSync, copyFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { homedir } from "node:os";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const OUT = join(HERE, "out"), DEST = process.argv.slice(2).find((a) => !a.startsWith("--")) || join(homedir(), "Downloads", "Claude", "cutling-smart-fill-ins");
const REFS = join(homedir(), "Shared", "inspo", "cutling-smart-fill-ins", "shots");
mkdirSync(DEST, { recursive: true });
const order = [
  ["mac-1-mail", "01 Mac - reply to an email"], ["mac-2-whatsapp", "02 Mac - reply in WhatsApp"], ["mac-3-date", "03 Mac - a date from the text"],
  ["mac-4-first-time", "04 Mac - the first time (permission)"], ["mac-5-nothing-found", "05 Mac - nothing found, never read, off"], ["mac-6-slow-model", "06 Mac - when finding the name is slow"],
  ["mac-7-dark", "07 Mac - dark"], ["iphone-1-dates", "08 iPhone keyboard - dates"], ["iphone-2-copied-message", "09 iPhone keyboard - copied message"],
  ["iphone-3-share-text", "10 iPhone - share text, Fill a Cutling"], ["iphone-4-screenshot", "11 iPhone - from a screenshot"], ["iphone-5-first-time-nothing", "12 iPhone keyboard - first time, nothing found"],
  ["iphone-6-app-form", "13 iPhone app - fill-in sheet"], ["settings", "14 Settings - Mac and iPhone"], ["editor-blank-kind", "15 Editor - a blank's kind"], ["alternatives", "16 Three ways to be bold"],
];
for (const [id, name] of order) copyFileSync(join(OUT, id + ".png"), join(DEST, name + ".png"));
const refs = [
  ["public-otp-from-messages.webp", "iOS: a code offered “From Messages”", "The source sits over the value and one tap takes it. Took: every suggested value names or marks its source."],
  ["calendly-missing-variables.webp", "Calendly: review before sending", "The finished message with a missing variable highlighted in place. Took: values are judged in the sentence; Return stops at a blank still empty."],
  ["spotlight-action-tahoe.jpg", "Spotlight filling an action’s blanks", "Blanks typed in the field, candidates in rows under it. Took: suggestions are rows in the picker’s own list, the likeliest written into the field selected."],
];
const html = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0} body{font-family:-apple-system,"SF Pro Text",sans-serif;background:#f3f3f5;color:#111;width:2460px;padding:60px 60px 80px;-webkit-font-smoothing:antialiased}
h1{font-size:56px;letter-spacing:-1px} .lede{font-size:25px;line-height:36px;color:#333;max-width:2200px;margin:16px 0 30px} .lede b{color:#006647}
h2{font-size:34px;margin:50px 0 14px} img.pic{display:block;margin:0 0 26px;border-radius:26px;box-shadow:0 0 0 1px rgba(0,0,0,.08);max-width:none}
.refs{display:grid;grid-template-columns:repeat(3,1fr);gap:30px} .refs img{width:100%;height:420px;object-fit:contain;background:#fff;border-radius:16px} .refs b{display:block;font-size:22px;margin-top:10px} .refs span{font-size:19px;line-height:27px;color:#555}
p.more{font-size:20px;line-height:29px;color:#555;margin-top:18px;max-width:2200px}
</style>
<h1>Cutling fills the blanks from what you are doing (ASG273)</h1>
<p class="lede">A saved reply has blanks for a name, an order number, a date. Today every blank is typed. In the design Cutling reads the window in front on the Mac, and what you copy or share on the iPhone, finds the values on the device, fills the blanks it is sure of, says where each came from, and one Return (or one tap) sends it. Nothing here is built. Recommended: <b>A, fills what it is sure of, shows where from, one Return</b> (last picture compares it with offering only and with pasting at once).</p>
<h2>Mac picker</h2>${order.slice(0, 7).map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}" style="zoom:.5">`).join("")}
<h2>iPhone keyboard, share sheet and app</h2>${order.slice(7, 13).map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}" style="zoom:.5">`).join("")}
<h2>Settings, the editor, and the choice of how bold</h2>${order.slice(13).map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}" style="zoom:.5">`).join("")}
<h2>Learned from</h2><div class="refs">${refs.map(([f, t, d]) => `<figure><img src="${join(REFS, f)}"><b>${t}</b><span>${d}</span></figure>`).join("")}</div>
<p class="more">Also read, with a comparing line each in ~/Shared/inspo/cutling-smart-fill-ins/notes.md: Magical (variables pulled from open browser tabs), Superhuman (the recipient’s first name filled, custom braces warned about), Apple’s “Siri found in Mail” and “Maybe:”, Wispr Flow’s context awareness (the consent wording and the two-switch split), and Raycast, TextExpander, Alfred and Espanso, none of which reads the app in front for a snippet.</p>
<script>addEventListener("load", async () => { await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))); setTimeout(() => { window.__done = true; }, 800); });</script>`;
// Version 2: the explanation and consent flow, each picture a before and after pair.
const skipV2 = process.argv.includes("--v3-only");
const V2 = join(DEST, "v2");
mkdirSync(V2, { recursive: true });
const order2 = [
  ["v2-01-mac-first-question", "01 Mac direct - the first question"], ["v2-02-mac-accessibility-handoff", "02 Mac direct - through the Accessibility prompt and back"],
  ["v2-03-mac-picture-question", "03 Mac direct - the picture question"], ["v2-04-mac-picture-return", "04 Mac - back from the Screen Recording prompt"],
  ["v2-05-mac-app-store-build", "05 Mac App Store build - its own question"], ["v2-06-mac-whatsapp", "06 Mac - WhatsApp, filled from text, listed from a picture"],
  ["v2-07-mac-line-states", "07 Mac - the line, every state, denial and revocation"], ["v2-08-mac-late-name", "08 Mac - a late name never fills"],
  ["v2-09-settings-mac", "09 Settings - Mac, per build"], ["v2-10-settings-iphone", "10 Settings - iPhone"],
  ["v2-11-iphone-copied-text", "11 iPhone keyboard - Look in Copied Text"], ["v2-12-iphone-fill-a-cutling", "12 iPhone - Fill a Cutling"],
];
if (!skipV2) for (const [id, name] of order2) copyFileSync(join(OUT, id + ".png"), join(V2, name + ".png"));
const html2 = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0} body{font-family:-apple-system,"SF Pro Text",sans-serif;background:#f3f3f5;color:#111;width:3400px;padding:60px 60px 80px;-webkit-font-smoothing:antialiased}
h1{font-size:56px;letter-spacing:-1px} .lede{font-size:25px;line-height:36px;color:#333;max-width:2600px;margin:16px 0 30px} .lede b{color:#006647}
img.pic{display:block;margin:0 0 26px;border-radius:26px;box-shadow:0 0 0 1px rgba(0,0,0,.08);max-width:none;zoom:.5}
</style>
<h1>Smart fill-ins: how it is explained, and when (version 2)</h1>
<p class="lede">The owner picked A and both Mac routes. This sheet redraws every place the feature is explained or asks for a yes, after the consent research, the engineering review and three people’s reactions. Each picture sets the first version (Before) beside the redesign (After). <b>What changed:</b> every sentence is now one the build can keep; macOS’s own prompts are announced in Cutling’s words before they appear and the half-written reply survives them; the App Store build has its own question; a picture of a window is only ever listed from, never filled from; and on the iPhone nothing looks at copied or shared text until the person taps.</p>
${order2.map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}">`).join("")}
<script>addEventListener("load", async () => { await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))); setTimeout(() => { window.__done = true; }, 800); });</script>`;
writeFileSync(join(OUT, "sheet2.html"), html2);
writeFileSync(join(OUT, "sheet2-job.json"), JSON.stringify([{ html: join(OUT, "sheet2.html"), png: join(V2, "00 Contact sheet v2.png"), w: 3400, scale: 1 }]));
if (!skipV2) execFileSync("bun", [join(HERE, "render.mjs"), join(OUT, "sheet2-job.json")], { stdio: "inherit" });
if (process.argv.includes("--v2-only")) process.exit(0);
// Version 3: the copy cut, each picture version 2 beside version 3.
const V3 = join(DEST, "v3");
mkdirSync(V3, { recursive: true });
const order3 = [
  ["v3-01-iphone-fill-a-cutling", "01 iPhone - Fill a Cutling without the reassurance"], ["v3-02-mac-question-and-handoff", "02 Mac direct - the two cards, trimmed"],
  ["v3-03-mac-picture-questions", "03 Mac - the picture questions, trimmed"], ["v3-04-mac-line-states", "04 Mac - the line, what stays and why"],
  ["v3-05-settings-mac", "05 Settings - Mac"], ["v3-06-settings-iphone", "06 Settings - iPhone"], ["v3-07-keyboard-and-editor", "07 iPhone - the keyboard key and the editor footnote"],
];
for (const [id, name] of order3) copyFileSync(join(OUT, id + ".png"), join(V3, name + ".png"));
const html3 = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0} body{font-family:-apple-system,"SF Pro Text",sans-serif;background:#f3f3f5;color:#111;width:3400px;padding:60px 60px 80px;-webkit-font-smoothing:antialiased}
h1{font-size:56px;letter-spacing:-1px} .lede{font-size:25px;line-height:36px;color:#333;max-width:2600px;margin:16px 0 30px} .lede b{color:#006647}
img.pic{display:block;margin:0 0 26px;border-radius:26px;box-shadow:0 0 0 1px rgba(0,0,0,.08);max-width:none;zoom:.5}
</style>
<h1>Smart fill-ins: the copy cut (version 3)</h1>
<p class="lede">The owner rejected the line under Fill a Cutling as junk text. It is gone, and every string in the design was then audited against one rule: <b>text that repeats on every use to reassure or explain goes.</b> The explanation lives once, in the first fill-in’s question, and in Settings. The line under the text stays because it carries data. Each picture sets version 2 (Before) beside version 3 (After).</p>
${order3.map(([id]) => `<img class="pic" src="${join(OUT, id + ".png")}">`).join("")}
<script>addEventListener("load", async () => { await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))); setTimeout(() => { window.__done = true; }, 800); });</script>`;
writeFileSync(join(OUT, "sheet3.html"), html3);
writeFileSync(join(OUT, "sheet3-job.json"), JSON.stringify([{ html: join(OUT, "sheet3.html"), png: join(V3, "00 Contact sheet v3.png"), w: 3400, scale: 1 }]));
execFileSync("bun", [join(HERE, "render.mjs"), join(OUT, "sheet3-job.json")], { stdio: "inherit" });
if (process.argv.includes("--v3-only")) process.exit(0);
writeFileSync(join(OUT, "sheet.html"), html);
writeFileSync(join(OUT, "sheet-job.json"), JSON.stringify([{ html: join(OUT, "sheet.html"), png: join(DEST, "00 Contact sheet.png"), w: 2460, scale: 1 }]));
execFileSync("bun", [join(HERE, "render.mjs"), join(OUT, "sheet-job.json")], { stdio: "inherit" });
console.log("pictures in " + DEST);
