// Renders every frame in spec.json to out/<id>.png at 2x through one headless Chrome.
//   bun build.mjs [id-prefix ...]        e.g. bun build.mjs A-01 A-06
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
writeFileSync(join(HERE, "spec.js"), "window.SPEC = " + JSON.stringify(S) + ";\n");
mkdirSync(join(HERE, "out"), { recursive: true });
const only = process.argv.slice(2);
const jobs = S.frames.filter((f) => !only.length || only.some((p) => f.id.startsWith(p))).map((f) => ({
  html: join(HERE, "picker.html") + "?id=" + f.id,
  png: join(HERE, "out", f.id + ".png"),
  w: (f.w || S.tokens.stage.w) * 2, h: (f.h || S.tokens.stage.h) * 2, scale: 2,
}));
writeFileSync(join(HERE, "out", "jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out", "jobs.json")], { stdio: "inherit" });
