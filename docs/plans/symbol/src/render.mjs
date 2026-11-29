// Renders pages through one headless Chrome.
//   bun render.mjs jobs.json        jobs: [{"html": "/abs/x.html", "png": "/abs/x.png", "w": 1320, "h": 2868}, ...]
// Same page contract as ../render.mjs "page" mode: the page sets window.__done (../ready.js) when it is painted.
import { spawn } from "node:child_process";
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const jobs = JSON.parse(readFileSync(process.argv[2], "utf8"));
const CHROME = process.env.CHROME || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const port = 9400 + Math.floor(Math.random() * 300);
const profile = mkdtempSync(join(tmpdir(), "frames-"));
const chrome = spawn(CHROME, ["--headless=new", "--enable-unsafe-swiftshader", "--hide-scrollbars", "--no-sandbox",
  "--force-color-profile=srgb", "--allow-file-access-from-files", `--remote-debugging-port=${port}`,
  `--user-data-dir=${profile}`, "about:blank"], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let ws, nextId = 1, pageError = null;
const pending = new Map();
for (let i = 0; ; i++) {
  try {
    const v = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json();
    ws = new WebSocket(v.webSocketDebuggerUrl);
    await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
    break;
  } catch (e) { if (i > 300) throw new Error("chrome did not start"); await sleep(200); }
}
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { const { res, rej } = pending.get(m.id); pending.delete(m.id); m.error ? rej(new Error(m.error.message)) : res(m.result); }
  else if (m.method === "Runtime.exceptionThrown") { const d = m.params.exceptionDetails; pageError = `${d.exception?.description || d.text}`; }
};
const send = (method, params = {}, sessionId) => new Promise((res, rej) => {
  const id = nextId++; pending.set(id, { res, rej }); ws.send(JSON.stringify({ id, method, params, sessionId }));
});
let failed = 0;
try {
  for (const j of jobs) {
    const t0 = Date.now();
    const { targetId } = await send("Target.createTarget", { url: "about:blank" });
    const { sessionId } = await send("Target.attachToTarget", { targetId, flatten: true });
    const S = (m, p) => send(m, p, sessionId);
    try {
      // scale: a page laid out at (w, h) / scale CSS pixels and saved at w x h, so one layout serves two sizes (the Duo's)
      const k = j.scale || 1;
      await S("Emulation.setDeviceMetricsOverride", { width: Math.round(j.w / k), height: Math.round((j.h || 1200) / k), deviceScaleFactor: k, mobile: false });
      await S("Page.enable"); await S("Runtime.enable");
      pageError = null;
      await S("Page.navigate", { url: "file://" + j.html });
      const ev = async (expression) => (await S("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true })).result.value;
      for (;;) {
        if (await ev("!!window.__done")) break;
        if (pageError) throw new Error(pageError);
        if (Date.now() - t0 > 180000) throw new Error("timed out");
        await sleep(200);
      }
      if (!j.h) {   // h 0: the whole document, measured once it is painted
        const cssH = await ev("Math.ceil(document.documentElement.scrollHeight)");
        j.h = cssH * k;
        await S("Emulation.setDeviceMetricsOverride", { width: Math.round(j.w / k), height: cssH, deviceScaleFactor: k, mobile: false });
        await sleep(1200);
      }
      // structure: no glyph of ours sits in a box that can cut it (a clipping ancestor it pokes out of, a see-through ancestor layer, a viewport tighter than its ink)
      if (j.glyphs) writeFileSync(j.glyphs.replace(".glyphs.json", ".clip.json"), await ev(`JSON.stringify([...document.querySelectorAll("svg.g, img.g")].map((e, i) => { const r = e.getBoundingClientRect(), why = [];
        for (let a = e.parentElement; a && a !== document.body; a = a.parentElement) { const cs = getComputedStyle(a), b = a.getBoundingClientRect();
          if (cs.overflow !== "visible" && (r.left < b.left - 0.01 || r.top < b.top - 0.01 || r.right > b.right + 0.01 || r.bottom > b.bottom + 0.01)) why.push("pokes out of a clipping box");
          if (+cs.opacity < 1 || cs.filter !== "none" || cs.mixBlendMode !== "normal") why.push("inside a see-through or filtered layer"); }
        if (e.tagName === "svg") { const vb = e.viewBox.baseVal, bb = e.getBBox(); if (bb.x - vb.x < 1.99 || bb.y - vb.y < 1.99 || vb.x + vb.width - bb.x - bb.width < 1.99 || vb.y + vb.height - bb.y - bb.height < 1.99) why.push("viewport within 2 units of the ink"); }
        else if (Math.abs(r.width - Math.round(r.width)) > 0.01 && e.closest(".real") && getComputedStyle(e.closest(".real")).transform === "matrix(1, 0, 0, 1, 0, 0)") why.push("picture not on whole pixels");
        return why.length ? [i + 1, why.join("; ")] : null; }).filter(Boolean))`));
      if (j.glyphs) writeFileSync(j.glyphs, await ev(`JSON.stringify([...document.querySelectorAll("svg.g, img.g")].map((e) => { const r = e.getBoundingClientRect(); return [r.x, r.y + scrollY, r.width, r.height]; }))`));   // every glyph of ours, CSS px
      if (j.rects) writeFileSync(j.rects, await ev(`JSON.stringify([...document.querySelectorAll(".aud")].map((e) => { const r = e.getBoundingClientRect(); return [r.x, r.y + scrollY, r.width, r.height, e.dataset.aud || ""]; }))`));   // audit regions, CSS px
      const shots = j.crops || [[j.png, 0, j.w]];   // a double-width page is saved as two frames
      for (const [png, x, cw] of shots) {
        const b64 = (await S("Page.captureScreenshot", { format: "png", clip: { x: x / k, y: 0, width: cw / k, height: j.h / k, scale: 1 } })).data;
        writeFileSync(png, Buffer.from(b64, "base64"));
      }
      console.log(`${j.png} ${((Date.now() - t0) / 1000).toFixed(1)}s`);
    } catch (e) { failed++; console.error(`FAIL ${j.html}: ${e.message}`); }
    await send("Target.closeTarget", { targetId });
  }
} finally { chrome.kill(); await sleep(300); rmSync(profile, { recursive: true, force: true }); }
process.exit(failed ? 1 : 0);
