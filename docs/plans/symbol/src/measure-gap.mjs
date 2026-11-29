// Smallest distance between the two largest ink islands of each dumped symbol: Apple's knock-out gap, in template units.
import { readdirSync, readFileSync } from "node:fs";
const dir = process.argv[2], K = 6, out = {};
for (const f of readdirSync(dir).filter((f) => f.endsWith(".raw"))) {
  const [, name, weight, W, H] = f.match(/^(.*)_(\w+)_(\d+)x(\d+)\.raw$/); const w = +W, h = +H;
  const a = readFileSync(`${dir}/${f}`), lab = new Int32Array(w * h), sizes = [0];
  for (let i = 0; i < w * h; i++) if (a[i] > 127 && !lab[i]) {
    const id = sizes.length; let n = 0; const st = [i]; lab[i] = id;
    while (st.length) { const p = st.pop(); n++; const x = p % w, y = (p - x) / w;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const q = Y * w + X; if (a[q] > 127 && !lab[q]) { lab[q] = id; st.push(q); } } }
    sizes.push(n);
  }
  const order = sizes.map((n, i) => [n, i]).slice(1).sort((p, q) => q[0] - p[0]);
  if (order.length < 2) continue;
  const edge = (id) => { const r = []; for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) { const p = y * w + x; if (lab[p] === id && (lab[p - 1] !== id || lab[p + 1] !== id || lab[p - w] !== id || lab[p + w] !== id)) r.push([x, y]); } return r; };
  const A = edge(order[0][1]), B = edge(order[1][1]); let best = 1e9;
  for (const [x, y] of B) for (const [u, v] of A) { const d = (x - u) ** 2 + (y - v) ** 2; if (d < best) best = d; }
  (out[name] ||= {})[weight] = +((Math.sqrt(best) - 1) / K).toFixed(2);
}
console.log(JSON.stringify(out, null, 1));
