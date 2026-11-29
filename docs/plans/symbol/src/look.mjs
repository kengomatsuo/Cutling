// A quick look at any symbols: bun look.mjs out.html name[:weight[:scale]] ...
import { draw } from "./symbols.mjs";
import { writeFileSync } from "node:fs";
const [out, ...names] = process.argv.slice(2);
const cell = (spec) => { const [name, w = "Regular", s = "M"] = spec.split(":"); const { parts, box: b } = draw(name, w, s); const body = parts.map((q) => `<path d="${q.item.pathData}"/>`).join(""); const vb = `${b.x - 10} ${b.y - 10} ${b.width + 20} ${b.height + 20}`;
  return `<div style="text-align:center"><svg width="${(b.width + 20) * 2}" height="${(b.height + 20) * 2}" viewBox="${vb}">${body}</svg><br>${spec} ${b.width.toFixed(0)}×${b.height.toFixed(0)}<br>${[0.13, 0.17, 0.22].map((k) => `<svg style="margin:6px" width="${(b.width + 20) * k}" height="${(b.height + 20) * k}" viewBox="${vb}">${body}</svg>`).join("")}</div>`; };
writeFileSync(out, `<!doctype html><meta charset="utf-8"><script src="ready.js"></script><body style="margin:16px;font:12px -apple-system;display:flex;flex-wrap:wrap;gap:20px">` + names.map(cell).join(""));
process.exit(0);
