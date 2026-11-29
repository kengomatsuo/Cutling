// Renders every flow in flows.js and readme.js to out/<id>.png at 2x through one headless Chrome, then copies the
// pictures to the owner's folder under their titles.
//   bun build.mjs [id-prefix ...]        e.g. bun build.mjs 02 08
import { readFileSync, writeFileSync, mkdirSync, copyFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";
import { homedir } from "node:os";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
writeFileSync(join(HERE, "spec.js"), "window.SPEC = " + JSON.stringify(S) + ";\n");
mkdirSync(join(HERE, "out"), { recursive: true });
const ids = ["flows.js", "readme.js"].flatMap((f) => [...readFileSync(join(HERE, f), "utf8").matchAll(/\{ id: "([\w-]+)"/g)].map((m) => m[1]));
const only = process.argv.slice(2);
const jobs = ids.filter((id) => !only.length || only.some((p) => id.startsWith(p))).map((id) => ({
  html: join(HERE, "page.html") + "?id=" + id, png: join(HERE, "out", id + ".png"), w: 0, h: 0, scale: 2, id,
}));
writeFileSync(join(HERE, "out", "jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out", "jobs.json")], { stdio: "inherit" });
const OWNER = join(homedir(), "Downloads/Claude/cutling-imessage");
mkdirSync(OWNER, { recursive: true });
const NAMES = { "00-readme": "README", "01-open-from-the-drawer": "01 Opened from the + menu", "02-a-picture-in-one-tap": "02 A picture in one tap",
  "03-a-text-cutling": "03 A text cutling", "04-a-fill-in": "04 A fill-in asks for its blank", "05-typing-a-blank": "05 Typing a blank, and two blanks",
  "06-expanded-and-search": "06 Expanded and search", "07-empty-and-edge-states": "07 Nothing saved yet, and the edges", "08-dark": "08 Dark" };
for (const j of jobs) if (NAMES[j.id]) copyFileSync(j.png, join(OWNER, NAMES[j.id] + ".png"));
console.log(`copied ${jobs.filter((j) => NAMES[j.id]).length} pictures to ${OWNER}`);
