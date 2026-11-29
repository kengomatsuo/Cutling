// Inspection sheet: every weight and scale of the named symbols.  bun grid.mjs out.html name ...
import { draw } from "./symbols.mjs";
import { WEIGHTS, SCALES } from "./params.mjs";
import { writeFileSync } from "node:fs";
const [out, ...names] = process.argv.slice(2);
let html = `<!doctype html><meta charset="utf-8"><script src="../ready.js"></script><style>body{margin:16px;font:11px system-ui}td{padding:3px 6px;text-align:center}svg{display:block;margin:auto}</style>`;
for (const name of names) { html += `<h3>${name}</h3><table>`;
  for (const sc of SCALES) html += `<tr><td>${sc}</td>` + WEIGHTS.map((w) => { const { parts, box: b } = draw(name, w, sc); const body = parts.map((q) => `<path d="${q.item.pathData}"/>`).join(""); const vb = `${b.x - 6} ${b.y - 6} ${b.width + 12} ${b.height + 12}`;
    return `<td><svg width="${(b.width + 12) * 1.1}" height="${(b.height + 12) * 1.1}" viewBox="${vb}">${body}</svg>${w} ${b.width.toFixed(0)}×${b.height.toFixed(0)}<br><svg width="${(b.width + 12) * 0.13}" height="${(b.height + 12) * 0.13}" viewBox="${vb}">${body}</svg></td>`; }).join("") + `</tr>`;
  html += `</table>`; }
writeFileSync(out, html); process.exit(0);
