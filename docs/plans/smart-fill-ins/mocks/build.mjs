// Renders every flow in flows.js to out/<id>.png at 2x through one headless Chrome (the Mac picker's render.mjs).
//   bun build.mjs [id-prefix ...]        e.g. bun build.mjs mac-1 iphone
// Writes spec.js from spec.json plus the Mac picker's tokens and colours, which this design reuses and never copies.
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const PICKER = join(HERE, "../../mac-picker/mocks");
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const P = JSON.parse(readFileSync(join(PICKER, "spec.json"), "utf8"));
S.picker = { tokens: P.tokens, colors: P.colors };
writeFileSync(join(HERE, "spec.js"), "window.SPEC = " + JSON.stringify(S) + ";\n");
mkdirSync(join(HERE, "out"), { recursive: true });
const ids = ["flows.js", "flows2.js", "flows3.js"].flatMap((f) => [...readFileSync(join(HERE, f), "utf8").matchAll(/\{ id: "([\w-]+)"/g)].map((m) => m[1]));
const only = process.argv.slice(2);
const jobs = ids.filter((id) => !only.length || only.some((p) => id.startsWith(p))).map((id) => ({
  html: join(HERE, "page.html") + "?id=" + id, png: join(HERE, "out", id + ".png"), w: 0, h: 0, scale: 2, id,
}));
writeFileSync(join(HERE, "out", "jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out", "jobs.json")], { stdio: "inherit" });
