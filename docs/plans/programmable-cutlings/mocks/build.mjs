// Renders every picture in flows.js to out/<id>.png at 2x through one headless Chrome.
//   bun build.mjs [id-prefix ...]        e.g. bun build.mjs mac kb-1
// Writes spec.js: this folder's spec.json laid over the smart fill-ins spec (keyboard, iPhone sheets, the Mac picker's
// fill-in), plus the Mac picker's and the Mac windows' tokens and colours, which this design reuses and never copies.
// The Mac editor window is drawn with the Mac windows' own stylesheet, scoped under .med so its class names stay apart.
import { readFileSync, writeFileSync, mkdirSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const SMART = join(HERE, "../../smart-fill-ins/mocks"), PICKER = join(HERE, "../../mac-picker/mocks"), WINDOWS = join(HERE, "../../mac-windows/mocks");
const read = (p) => JSON.parse(readFileSync(p, "utf8"));
const M = read(join(HERE, "spec.json")), S = read(join(SMART, "spec.json")), P = read(join(PICKER, "spec.json")), W = read(join(WINDOWS, "spec.json"));
const { colors: kbColors, ...kb } = M.kb, { colors: iosColors, ...ios } = M.ios;
const spec = {
  ...S, timing: M.timing, rules: M.rules, everyUse: M.everyUse, kbPad: M.kbPad,
  tokens: { ...S.tokens, ...M.tokens },
  colors: { light: { ...S.colors.light, ...M.colors.light }, dark: { ...S.colors.dark, ...M.colors.dark } },
  kb: { ...S.kb, ...kb, colors: { light: { ...S.kb.colors.light, ...kbColors.light } } },
  ios: { ...S.ios, ...ios, colors: { light: { ...S.ios.colors.light, ...iosColors.light } } },
  strings: { ...S.strings, ...M.strings },
  seed: { ...S.seed, ...M.seed, cutlings: { ...S.seed.cutlings, ...M.seed.cutlings } },
  picker: { tokens: P.tokens, colors: P.colors },
  win: { tokens: { ...P.tokens, ...W.tokens }, colors: { light: { ...P.colors.light, ...W.colors.light }, dark: { ...P.colors.dark, ...W.colors.dark } } },
};
writeFileSync(join(HERE, "spec.js"), "window.SPEC = " + JSON.stringify(spec) + ";\n");
mkdirSync(join(HERE, "out"), { recursive: true });
writeFileSync(join(HERE, "out", "windows.scoped.css"), "/* Written by build.mjs from ../../mac-windows/mocks/windows.css. Do not edit. */\n.med {\n" + readFileSync(join(WINDOWS, "windows.css"), "utf8") + "\n}\n");

// SF Symbols as masks: every name the drawing code or spec.json names, regular in sym/ and semibold in semi/.
const names = new Set(M.symbols);
for (const f of [join(SMART, "product.js"), join(SMART, "scene.js"), join(HERE, "prog.js"), join(HERE, "stage.js"), join(HERE, "flows.js")]) {
  for (const m of readFileSync(f, "utf8").matchAll(/(?:sym\(|icon: ?|src: ?)"([a-z0-9]+(?:\.[a-z0-9]+)*)"/g)) names.add(m[1]);
}
for (const c of Object.values(spec.seed.cutlings)) names.add(c.icon);
for (const k of S.kinds) names.add(k.icon);
for (const [dir, weight] of [["sym", ""], ["semi", ":semibold"]]) {
  mkdirSync(join(HERE, dir), { recursive: true });
  const missing = [...names].filter((n) => !existsSync(join(HERE, dir, n + ".png")));
  if (missing.length) execFileSync("swift", [join(PICKER, "symbols.swift"), join(HERE, dir), ...missing.map((n) => n + weight)], { stdio: ["ignore", "ignore", "inherit"] });
}

const ids = [...readFileSync(join(HERE, "flows.js"), "utf8").matchAll(/\{ id: "([\w-]+)"/g)].map((m) => m[1]);
const only = process.argv.slice(2);
const jobs = ids.filter((id) => !only.length || only.some((p) => id.startsWith(p))).map((id) => ({
  html: join(HERE, "page.html") + "?id=" + id, png: join(HERE, "out", id + ".png"), w: 0, h: 0, scale: 2, id,
}));
writeFileSync(join(HERE, "out", "jobs.json"), JSON.stringify(jobs));
execFileSync("bun", [join(SMART, "render.mjs"), join(HERE, "out", "jobs.json")], { stdio: "inherit" });
