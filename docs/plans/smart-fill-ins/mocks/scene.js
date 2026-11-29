// Scenery and the picture's furniture: stages, other apps' windows, the phone around Cutling's keyboard and sheets, and
// the dashed lines that tie a value to where it was read. Not Cutling's design; not checked.
(function () {
  const S = window.SPEC, D = S.seed, P = window.PRODUCT, { sym, esc, el } = P;
  const hl = (t, id) => `<span class="hl" data-m="${id}">${esc(t)}</span>`;
  const mark = (text, word, id) => esc(text).replace(esc(word), hl(word, id));

  // ---- Mac ---------------------------------------------------------------------------------------------------
  const WIN = { left: 24, top: 56, w: 640, h: 540 }, PANEL = { x: 540, y: 44 };
  const win = (cls, title, body) => el(`win ${cls}`, `<div class="wbar"><span class="tl r"></span><span class="tl y"></span><span class="tl g"></span>${title}</div>${body}`, { left: WIN.left + "px", top: WIN.top + "px", width: WIN.w + "px", height: WIN.h + "px" });
  const APPS = {
    mail(o) {
      const m = D.mail;
      return win("", `<span class="ttl">${esc(m.subject)}</span>`, `<div class="ln"><b>To:</b> <span class="tok" data-m="src-name">${esc(m.to)}</span></div><div class="ln"><b>Subject:</b> ${esc(m.subject)}</div>
        <div class="bd">${o.pasted ? esc(o.pasted) : '<span class="ibeam"></span>'}<div class="q"><div class="h">${esc(m.quoteHead)}</div>${m.quote.map((l) => `<div>${o.marks ? mark(l, m.order, "src-order") : esc(l)}</div>`).join("")}</div></div>`);
    },
    whatsapp(o) {
      const c = D.chat;
      const w = win("", `<span class="ttl">WhatsApp</span>`, `<div class="wa"><div class="side">${[0, 1, 2, 3, 4, 5].map((i) => { const named = o.side && o.side[i]; return `<div class="c ${i === 0 ? "on" : ""}"><i></i><div>${named ? `<b>${esc(named[0])}</b><em>${o.marks && named[2] ? mark(named[1], named[2], "src-side") : esc(named[1])}</em>` : "<u></u><u></u>"}</div></div>`; }).join("")}</div>
        <div class="conv"><div class="hd"><i></i><span data-m="src-name">${esc(c.name)}</span></div><div class="msgs">${c.bubbles.map(([d, t]) => `<div class="b ${d}">${o.marks ? mark(t, c.order, "src-order") : esc(t)}</div>`).join("")}</div><div class="inp"><div><span class="ibeam"></span></div></div></div></div>`);
      if (o.crop) { w.querySelector(".conv").appendChild(el("crop", "", { inset: "3px" })); }
    if (o.cropAll) { w.appendChild(el("crop", "", { inset: "3px" })); }
      return w;
    },
    safari(o) {
      const p = D.web;
      return win("web", `<div class="url">helpdesk.example.com/tickets/4471</div>`, `<div class="pg"><h3>Ticket 4471</h3><div class="meta">Delivery · opened Nov 28, 2026</div>
        <div class="msg"><b><span data-m="src-name">${esc(p.name)}</span></b>${o.marks ? mark(p.message, p.phrase, "src-date") : esc(p.message)}</div><div class="rep"><span class="ibeam"></span></div></div>`);
    },
    notes() {
      return win("", `<span class="ttl">Notes</span>`, `<div class="bd"><b>${esc(D.notes.title)}</b><br>Mon to Fri 9:00 to 17:00<br>Sat 9:00 to 13:00<br>Closed on public holidays<br><span class="ibeam"></span></div>`);
    },
  };
  const pointer = (x, y) => el("ptr", `<svg viewBox="0 0 28 28" width="24" height="24"><path d="M6 3l15.5 10.5-7 1.4 4.3 8.4-3.2 1.6-4.3-8.5L6 21.5z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>`, { left: x - 6 + "px", top: y - 3 + "px" });

  function stage(w, h, cls, theme) {
    const s = el(`stage ${cls}`, "", { width: w + "px", height: h + "px" });
    P.colours(s, theme || "light");
    return s;
  }
  // A Mac desktop: another app's window, the pointer, and the picker beside it.
  function macScene(app, st, o = {}) {
    const s = stage(960, 640, "wall", o.theme);
    s.appendChild(APPS[app](o));
    if (st) {
      s.appendChild(pointer(PANEL.x - 12, PANEL.y - 12));
      const p = P.macFill(st, o.theme === "dark");
      p.style.left = PANEL.x + "px"; p.style.top = PANEL.y + "px";
      s.appendChild(p);
    }
    if (o.undo) {
      const u = el("panel glass", "", { left: "250px", top: "330px", height: "64px", width: "380px" });
      u.appendChild(el("undo", `${sym("checkmark.circle.fill")}<span>${S.strings.undoPasted}</span><span class="grow"></span><div class="btn small">${S.strings.undo}</div>`));
      s.appendChild(u);
    }
    for (const n of o.notes || []) s.appendChild(el("note", esc(n.t), { left: n.x + "px", top: n.y + "px" }));
    for (const b of o.sys || []) s.appendChild(el("sysask at", `<b>${esc(b.t)}</b>${esc(b.s)}`, { left: b.x + "px", top: b.y + "px", width: (b.w || 300) + "px" }));
    s._links = o.links;
    return s;
  }
  // macOS's own steps, as placeholders: Apple's words and buttons are not Cutling's to draw.
  function sysStage(boxes) {
    const s = stage(520, 640, "wall");
    boxes.forEach((b, i) => s.appendChild(el("sysask at", `<b>${esc(b.t)}</b>${esc(b.s)}`, { left: "50px", top: 70 + i * 150 + "px", width: "420px" })));
    return s;
  }
  // Every state of the line under the text, one under another, each with when it shows.
  function lineCatalogue(items, theme) {
    const s = stage(880, 640, "wall", theme);
    const p = el("panel glass", "", { left: "40px", top: "40px", width: "800px", height: "auto", padding: "14px 0" });
    for (const it of items) {
      const r = el("catrow");
      if (it.cap) r.appendChild(P.capLine(it.cap)); else r.appendChild(el("cap none", "<span>(no line)</span>"));
      r.appendChild(el("when", esc(it.when)));
      p.appendChild(r);
    }
    s.appendChild(p);
    return s;
  }
  // The picker alone on the wallpaper.
  function macPanel(st, o = {}) {
    const s = stage(520, 640, "wall", o.theme);
    const p = P.macFill(st, o.theme === "dark");
    p.style.left = "60px"; p.style.top = "40px";
    s.appendChild(p);
    if (o.sysask) s.appendChild(el("sysask", `<b>macOS’s own Screen Recording prompt appears here</b>Apple’s wording and buttons, not Cutling’s.`, { top: (o.sysaskTop || 452) + "px" }));
    return s;
  }
  function macSettings(st) {
    const s = stage(600, 640, "wall");
    const w = P.macSettings(st);
    w.style.position = "relative"; w.style.margin = "34px 40px";
    s.style.height = "auto"; s.style.minHeight = "640px"; s.style.display = "flow-root";
    s.appendChild(w);
    return s;
  }

  // ---- iPhone ------------------------------------------------------------------------------------------------
  const SCALE = 0.8;
  const statusBar = `<div class="status"><span>${D.phone.time}</span><span class="isl"></span><span class="r">${sym("cellularbars")}${sym("wifi")}${sym("battery.100percent")}</span></div>`;
  const KBH = 15 + 294 + 78;
  function chatUnder(o) {
    const c = D.phone, initials = c.contact.split(" ").map((w) => w[0]).join("");
    const bottom = o.kb ? KBH : 34;
    const msgs = c.bubbles.map(([, t], i) => `<div class="bub ${o.picked === i ? "picked" : ""}" data-m="bub-${i}">${o.marks && i === 1 ? mark(t, D.chat.order, "src-order") : esc(t)}</div>`).join("");
    return `<div class="chat"><div class="back">${sym("chevron.backward", true)}</div><div class="hd"><div class="av">${initials}</div><div class="nm" data-m="src-name">${esc(c.contact)}</div></div>
      <div class="msgs" style="bottom:${bottom + 64}px">${msgs}</div>
      <div class="inrow" style="bottom:${bottom + 10}px"><div class="plus">${sym("plus", true)}</div><div class="tf ${o.typed ? "has" : ""}">${o.typed ? esc(o.typed) : "Message"}</div></div></div>`;
  }
  function mailUnder(o) {
    const m = D.mail, body = m.quote.join(" ");
    if (o.compose) return `<div class="mailp"><div class="to">To: <b>${esc(m.to)}</b></div><div class="to">Subject: <b>${esc(m.subject)}</b></div><div style="padding-top:14px" data-m="pasted">${esc(o.compose)}</div></div>`;
    return `<div class="mailp"><h2>Where is my order?</h2><div class="fr"><i>SW</i><div><b>${esc(m.to)}</b><u>To: Me · Nov 28</u></div></div><div><span class="${o.selected ? "selx" : ""}">${m.quote.map((l) => esc(l)).join("<br>")}</span></div></div>`;
  }
  const UNDER = { chat: chatUnder, mail: mailUnder };
  // o: { under, kb (keyboard state), sheet (element) + sheetTop, share, emenu {x, y, items, on}, thumb, taps [{x, y}], picked, typed, marks }
  function phone(o) {
    const s = stage(Math.round(480 * SCALE), Math.round(996 * SCALE), "plain");
    const ph = el("phone", statusBar + UNDER[o.under || "chat"](o));
    ph.style.transform = `scale(${SCALE})`;
    if (o.kb) {
      const wrap = el("kbwrap");
      const st = { ...o.kb };
      if (st.cardList) st.cards = st.cardList.map((c) => `<div class="card ${c.tap ? "tap" : ""}"><b>${sym(c.icon, true)}${esc(c.name)}</b><span>${esc(c.sub)}</span></div>`).join("");
      wrap.appendChild(P.keyboard(st));
      wrap.appendChild(el("sysrow", `${sym("globe")}${sym("mic")}`));
      ph.appendChild(wrap);
    }
    if (o.emenu) ph.appendChild(el("emenu", o.emenu.items.map((t) => `<span class="${t === o.emenu.on ? "on" : ""}">${esc(t)}</span>`).join(""), { left: o.emenu.x + "px", top: o.emenu.y + "px" }));
    if (o.share) {
      ph.appendChild(el("dim"));
      ph.appendChild(el("ssheet", `<div class="pv"><span class="pvi">${sym(o.share.icon || "doc.text")}</span><div><b>${esc(o.share.title)}</b><u>${esc(o.share.kind)}</u></div></div>
        <div class="apps">${["AirDrop", "Messages", "Mail", "Notes"].map((a) => `<div><i></i>${a}</div>`).join("")}<div><i style="background:#17BB8A">${sym("doc.on.clipboard", true)}</i>Cutling</div></div>
        <div class="acts" style="display:block"><div>Copy${sym("doc.on.doc")}</div><div class="on" data-m="fill-action">${S.strings.actionName}${sym("character.textbox")}</div><div>Save to Files${sym("square.and.arrow.down")}</div></div>`));
    }
    if (o.sheet) {
      ph.appendChild(el("dim"));
      const w = el("sheetwrap", '<div class="grabber"></div>', { top: (o.sheetTop || 64) + "px" });
      w.appendChild(o.sheet);
      ph.appendChild(w);
      if (o.menu) { o.menu.style.left = o.menu.x + "px"; o.menu.style.top = o.menu.y + "px"; o.menu.style.zIndex = 8; P.colours(o.menu, "light"); ph.appendChild(o.menu); }
    }
    if (o.thumb) ph.appendChild(el("shotthumb", `<div class="mini">${chatUnder({})}</div>`));
    for (const t of o.taps || []) ph.appendChild(el("tapring", "", { left: t.x + "px", top: t.y + "px" }));
    s.appendChild(ph);
    s._links = o.links;
    return s;
  }
  const miniChat = () => `<div class="mini">${chatUnder({})}</div>`;

  // ---- the dashed lines from where a value was read to where it went ------------------------------------------
  function drawLinks(s) {
    if (!s._links) return;
    const box = s.getBoundingClientRect(), ns = "http://www.w3.org/2000/svg";
    const svg = document.createElementNS(ns, "svg"); svg.setAttribute("class", "links");
    for (const [a, b] of s._links) {
      const A = s.querySelector(`[data-m="${a}"]`), B = s.querySelector(`[data-m="${b}"]`);
      if (!A || !B) throw new Error(`link ${a} -> ${b} has no end`);
      const ra = A.getBoundingClientRect(), rb = B.getBoundingClientRect();
      const x1 = ra.right - box.left + 4, y1 = ra.top + ra.height / 2 - box.top, x2 = rb.left - box.left - 4, y2 = rb.top + rb.height / 2 - box.top;
      const mid = (x1 + x2) / 2, path = document.createElementNS(ns, "path");
      path.setAttribute("d", `M${x1},${y1} C${mid},${y1} ${mid},${y2} ${x2},${y2}`);
      path.setAttribute("fill", "none"); path.setAttribute("stroke", "#0a9b70"); path.setAttribute("stroke-width", "2"); path.setAttribute("stroke-dasharray", "5 4");
      svg.appendChild(path);
      for (const [x, y] of [[x1, y1], [x2, y2]]) { const c = document.createElementNS(ns, "circle"); c.setAttribute("cx", x); c.setAttribute("cy", y); c.setAttribute("r", 3.5); c.setAttribute("fill", "#0a9b70"); svg.appendChild(c); }
    }
    s.appendChild(svg);
  }

  // ---- the page: one flow, its tiles left to right -------------------------------------------------------------
  function page(flow) {
    P.tokens(document.documentElement);
    P.colours(document.documentElement, "light");
    const h = document.createElement("h1"); h.textContent = flow.title; document.body.appendChild(h);
    const p = document.createElement("p"); p.className = "lede"; p.textContent = flow.note; document.body.appendChild(p);
    const row = el("tiles");
    let linked = false;
    for (const t of flow.tiles) {
      const wrap = el("tile-wrap"), st = P.using(t.strings || flow.strings, () => t.stage());
      wrap.style.width = st.style.width;
      wrap.appendChild(el("tcap", `<span class="badge ${t.badge[0]}">${esc(t.badge[1])}</span><span class="say">${esc(t.say)}</span>`));
      wrap.appendChild(st);
      row.appendChild(wrap);
      t._stage = st; linked = linked || !!st._links;
    }
    document.body.appendChild(row);
    if (linked) document.body.appendChild(el("legend", `<i></i>A dashed line is a note on this picture: it shows where a value was read. Cutling draws nothing over other apps.`));
    // captions sit above stages of one height, so stages line up
    const tall = Math.max(...[...row.querySelectorAll(".tcap")].map((c) => c.offsetHeight));
    for (const c of row.querySelectorAll(".tcap")) c.style.minHeight = tall + "px";
    for (const t of flow.tiles) drawLinks(t._stage);
  }

  window.SCENE = { macScene, macPanel, macSettings, lineCatalogue, sysStage, phone, page, miniChat };
})();
