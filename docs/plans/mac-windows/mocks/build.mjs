// Renders every frame in spec.json, light and dark, to out/<id>-<theme>.png at 2x through one headless Chrome.
//   bun build.mjs [id-prefix ...]        e.g. bun build.mjs S-01 E-
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const P = JSON.parse(readFileSync(join(HERE, S.inherits), "utf8"));   // the picker's tokens and colours come first; this file's win
const merged = { ...S, tokens: { ...P.tokens, ...S.tokens }, colors: { light: { ...P.colors.light, ...S.colors.light }, dark: { ...P.colors.dark, ...S.colors.dark }, tint: P.colors.tint, darkGlyphOn: P.colors.darkGlyphOn } };
writeFileSync(join(HERE, "spec.js"), "window.SPEC = " + JSON.stringify(merged) + ";\n");
mkdirSync(join(HERE, "out"), { recursive: true });
const only = process.argv.slice(2);
const jobs = [];
for (const f of S.frames) {
  if (only.length && !only.some((p) => f.id.startsWith(p))) continue;
  for (const theme of ["light", "dark"]) jobs.push({ html: join(HERE, "windows.html") + "?id=" + f.id + "&theme=" + theme, png: join(HERE, "out", f.id + "-" + theme + ".png"), auto: true, scale: 2 });
}
writeFileSync(join(HERE, "out", "jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(HERE, "render.mjs"), join(HERE, "out", "jobs.json")], { stdio: "inherit" });
