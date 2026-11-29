// Directions B, C and D: drawn to be seen beside A, not specified. Sizes here are sketch values.
window.ALT = {
  B(F, x) {
    const { S, L, sym, esc, el, tile, px, W, H } = x;
    const p = el("panel glass altB", "", { left: px((W - 720) / 2), top: px((H - 480) / 2) });
    p.appendChild(el("top", `<div class="field">${sym("magnifyingglass", true)}<span class="in"><span class="caret"></span><span class="ph">${L.search}</span></span></div><div class="circle">${sym("plus", true)}</div><div class="circle">${sym("ellipsis", true)}</div>`));
    const saved = S.seed.saved.map((c, i) => ({ ...c, pinned: i < F.pins }));
    const rows = [...saved.slice(0, 3), F.fillB ? S.seed.reply : null, ...saved.slice(3)].filter(Boolean);
    let list = `<div class="scope"><div class="seg on">${L.saved}</div><div class="seg">${L.history}</div></div><div class="hdr"><span>${L.pinned}</span><span class="n">3</span></div>`;
    rows.forEach((c, i) => {
      if (i === 3) list += `<div class="hdr"><span>${L.cutlings}</span><span class="n">${rows.length - 3}</span></div>`;
      list += `<div class="row ${i === F.selected ? "sel" : ""}">${tile(c)}<div class="txt"><div class="t"><span>${esc(c.name)}</span></div></div></div>`;
    });
    const c = rows[F.selected];
    let detail;
    if (F.fillB) {
      const r = S.seed.reply;
      detail = `<div class="dh">${tile(r)}<div><div class="dn">${esc(r.name)}</div><div class="dm">2 blanks</div></div></div>
        <div class="card">${r.pieces.map(([k, v]) => (k === "b" ? `<span class="pill ${v === "Name" ? "now" : "idle"}">${v}</span>` : esc(v))).join("")}</div>
        <div class="fl">Name</div><div class="field f2"><span class="in"><span class="caret"></span></span></div><div class="chips"><span>Sarah</span><span>Alex Chen</span><span>Dr. Okafor</span></div>
        <div class="fl">Plan</div><div class="scope sc2"><div class="seg on">Basic</div><div class="seg">Pro</div></div>
        <div class="da"><div class="btn">${L.cancel}</div><div class="btn tint">${L.paste}<span class="kbd">${sym("return", true)}</span></div></div>`;
    } else {
      detail = `<div class="dh">${tile(c)}<div><div class="dn">${esc(c.name)}</div><div class="dm">${L.kindText} · 40 characters · Pinned</div></div></div>
        <div class="card big">Best regards,<br>Alex Chen<br>alex@example.com</div>
        <div class="facts"><div><span>Created</span><b>Mar 4, 2026</b></div><div><span>Edited</span><b>Nov 12, 2026</b></div><div><span>Suggested in</span><b>Email fields</b></div></div>
        <div class="da"><div class="btn">${L.edit}</div><div class="btn">${L.unpin}</div><div class="btn tint">${L.paste}<span class="kbd">${sym("return", true)}</span></div></div>`;
    }
    p.appendChild(el("cols", `<div class="lcol">${list}</div><div class="rcol">${detail}</div>`));
    document.body.appendChild(p);
  },
  C(F, x) {
    const { S, L, sym, esc, el, tint, px, W, H } = x;
    const saved = S.seed.saved;
    const item = (c, i) => `<div class="it ${i === 0 ? "on" : ""}"><i class="g" style="color:${i === 0 ? "inherit" : tint(c.color)}">${sym(c.icon, true)}</i><span>${esc(c.name)}</span><span class="k">⌘${i + 1}</span></div>`;
    const m = el("menu glass pop altC", `<div class="field mini">${sym("magnifyingglass", true)}<span class="ph">${L.search}</span></div>
      <div class="mh">${L.pinned}</div>${saved.slice(0, 3).map(item).join("")}
      <div class="mh">${L.cutlings}</div>${saved.slice(3).map((c, i) => item(c, i + 3)).join("")}
      <div class="sep"></div><div class="mh">${L.history}</div>
      ${S.seed.history.slice(0, 3).map((h) => `<div class="it"><i class="g">${sym(h.icon || "photo", true)}</i><span>${esc(h.value)}</span></div>`).join("")}
      <div class="it"><i class="g"></i><span>Show All…</span></div>
      <div class="sep"></div><div class="it"><span>${L.newText}…</span><span class="k">⌘N</span></div><div class="it"><span>${L.recentlyDeleted}</span></div><div class="it"><span>${L.settings}</span><span class="k">⌘,</span></div><div class="it"><span>${L.quit}</span><span class="k">⌘Q</span></div>`, { left: px((W - 300) / 2), top: px(40) });
    document.body.appendChild(m);
  },
  D(F, x) {
    const { S, L, sym, esc, el, tint, px, W, H } = x;
    const p = el("panel glass altD", "", { left: px((W - 440) / 2), top: px((H - 600) / 2) });
    p.appendChild(el("top", `<div class="field">${sym("magnifyingglass", true)}<span class="in"><span class="caret"></span><span class="ph">${L.search}</span></span></div><div class="circle">${sym("plus", true)}</div><div class="circle">${sym("ellipsis", true)}</div>`));
    p.appendChild(el("scope", `<div class="seg on">${L.saved}</div><div class="seg">${L.history}</div>`));
    const card = (c, i) => `<div class="cd ${i === 0 ? "sel" : ""}"><i class="g" style="color:${tint(c.color)}">${sym(c.icon, true)}</i><div class="cn">${esc(c.name)}</div><div class="cv">${esc(c.value)}</div></div>`;
    const saved = S.seed.saved;
    p.appendChild(el("grid", `<div class="hdr"><span>${L.pinned}</span><span class="n">2</span></div><div class="g2">${saved.slice(0, 2).map(card).join("")}</div><div class="hdr"><span>${L.cutlings}</span><span class="n">6</span></div><div class="g2">${saved.slice(2).map((c, i) => card(c, i + 2)).join("")}</div>`));
    document.body.appendChild(p);
  },
};
