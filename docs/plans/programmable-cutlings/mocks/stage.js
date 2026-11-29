// Scenery and the picture's furniture: the page, the stages, other apps (a chat, Apple's Shortcuts drawn as a labelled
// placeholder, macOS's own question), the phone and the iPad around Cutling's surfaces. Not Cutling's design; not checked.
(function () {
  const S = window.SPEC, D = S.seed, P = window.PRODUCT, X = window.PROG, { sym, esc, el } = P;
  const px = (v) => (typeof v === "number" ? v + "px" : v);

  function stage(w, h, cls, theme) {
    const s = el(`stage ${cls}`, "", { width: w + "px", height: h + "px" });
    P.colours(s, theme || "light");
    return s;
  }
  const sysBox = (b) => el("sysask at", `<b>${esc(b.t)}</b>${b.s ? esc(b.s) : ""}${b.ours ? `<span class="ours">${esc(b.ours)}</span>` : ""}${b.buttons ? `<span class="sbtns">${b.buttons.map((t) => `<i>${esc(t)}</i>`).join("")}</span>` : ""}${b.note ? `<em>${esc(b.note)}</em>` : ""}`, { left: b.x + "px", top: b.y + "px", width: (b.w || 300) + "px" });

  // ---- Mac ---------------------------------------------------------------------------------------------------
  const PANEL = { x: 540, y: 44 };
  // o: { name, bubbles [[dir, text]], typed }
  function chatWin(o) {
    return el("win", `<div class="wbar"><span class="tl r"></span><span class="tl y"></span><span class="tl g"></span><span class="ttl">WhatsApp</span></div><div class="wa"><div class="side">${[0, 1, 2, 3, 4, 5].map((i) => `<div class="c ${i === 0 ? "on" : ""}"><i></i><div><u></u><u></u></div></div>`).join("")}</div>
      <div class="conv"><div class="hd"><i></i><span>${esc(o.name)}</span></div><div class="msgs">${o.bubbles.map(([d, t]) => `<div class="b ${d}">${esc(t)}</div>`).join("")}</div><div class="inp tall"><div>${o.typed ? `<span class="pasted">${esc(o.typed)}</span>` : ""}<span class="ibeam"></span></div></div></div></div>`, { left: "24px", top: "56px", width: "640px", height: "540px" });
  }
  const pointer = (x, y) => el("ptr", `<svg viewBox="0 0 28 28" width="24" height="24"><path d="M6 3l15.5 10.5-7 1.4 4.3 8.4-3.2 1.6-4.3-8.5L6 21.5z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>`, { left: x - 6 + "px", top: y - 3 + "px" });
  // A Mac desktop: the chat being answered and, beside it, the picker.  o: { chat, panel, theme }
  function macScene(o) {
    const s = stage(960, 640, "wall", o.theme);
    s.appendChild(chatWin(o.chat));
    if (o.panel) { s.appendChild(pointer(PANEL.x - 12, PANEL.y - 12)); o.panel.style.left = PANEL.x + "px"; o.panel.style.top = PANEL.y + "px"; s.appendChild(o.panel); }
    return s;
  }
  // The picker alone on the wallpaper.
  function macPanel(panel, o = {}) {
    const s = stage(520, 640, "wall", o.theme);
    panel.style.left = "60px"; panel.style.top = "40px";
    s.appendChild(panel);
    for (const b of o.sys || []) s.appendChild(sysBox(b));
    return s;
  }
  // macOS's own step, as a placeholder: Apple's words and buttons are not Cutling's to draw.
  function sysStage(boxes) {
    const s = stage(520, 640, "wall");
    for (const b of boxes) s.appendChild(sysBox(b));
    return s;
  }
  // The Mac windows' tokens and colours on one subtree, so the editor window is drawn by its own stylesheet.
  function medVars(node, theme) {
    for (const [g, o] of Object.entries(S.win.tokens)) {
      if (g === "motion") continue;
      if (typeof o !== "object") { node.style.setProperty(`--${g}`, px(o)); continue; }
      for (const [k, v] of Object.entries(o)) node.style.setProperty(`--${g}-${k}`, g === "z" || g === "ic" ? v : px(v));
    }
    for (const [k, v] of Object.entries({ ...S.win.colors[theme], ...S.colors[theme] })) node.style.setProperty(`--c-${k}`, v);
    for (const [k, v] of Object.entries(S.tokens.prog)) node.style.setProperty(`--prog-${k}`, px(v));
    node.dataset.theme = theme;
  }
  // o: { window (element), over [[element, x, y, arrowX]], w, h }
  function macWindow(o) {
    const s = stage(o.w || 600, o.h || 700, "wall");
    const box = el("med", "", { position: "absolute", left: (o.x || 40) + "px", top: "40px" });
    medVars(box, "light");
    box.appendChild(o.window);
    for (const [node, x, y, ax] of o.over || []) {
      node.style.left = x + "px"; node.style.top = y + "px";
      const a = node.querySelector(".arrow");
      if (a) { a.style.left = ax + "px"; a.style.top = "-6px"; }
      box.appendChild(node);
    }
    s.appendChild(box);
    return s;
  }

  // ---- iPhone ------------------------------------------------------------------------------------------------
  const SCALE = 0.8, KBH = 15 + 294 + 78, SYSKB = 336;
  const statusBar = (crumb) => `<div class="status"><span>${D.phone.time}${crumb ? `<u class="crumb">◀ ${esc(crumb)}</u>` : ""}</span><span class="isl"></span><span class="r">${sym("cellularbars")}${sym("wifi")}${sym("battery.100percent")}</span></div>`;
  // The system keyboard, as a placeholder: rows of blank keys.
  function sysKeyboard() {
    const keys = (n, cls) => `<div class="kr ${cls || ""}">${Array.from({ length: n }, () => "<i></i>").join("")}</div>`;
    return el("syskb", keys(10) + keys(9, "in") + keys(7, "wide") + `<div class="kr last"><i class="s"></i><i class="sp"></i><i class="s"></i></div><div class="sysrow">${sym("globe")}${sym("mic")}</div>`);
  }
  // A chat in another app.  o: { chat (key of seed.chats), typed, kb }
  function chat(o) {
    const c = D.chats[o.chat], initials = c.contact.split(" ").map((w) => w[0]).join(""), bottom = o.kb ? KBH : 34;
    return `<div class="chat"><div class="back">${sym("chevron.backward", true)}</div><div class="hd"><div class="av">${initials}</div><div class="nm">${esc(c.contact)}</div></div>
      <div class="msgs" style="bottom:${bottom + 42 + 22 * Math.max(1, Math.ceil((o.typed || "").length / 31))}px">${c.bubbles.map((t) => `<div class="bub">${esc(t)}</div>`).join("")}</div>
      <div class="inrow" style="bottom:${bottom + 10}px"><div class="plus">${sym("plus", true)}</div><div class="tf ${o.typed ? "has" : ""}">${o.typed ? esc(o.typed) : "Message"}</div></div></div>`;
  }
  // Apple's Shortcuts app, as a labelled placeholder.
  const scLabel = `<div class="sclabel">Shortcuts · Apple’s app, drawn as a placeholder</div>`;
  const shortcutsRun = (name) => `<div class="scapp">${scLabel}<div class="sctile">${sym(X.MARK.r, true)}<b>${esc(name)}</b><i class="spin"></i></div></div>`;
  // o: { name, actions [{ t, ours }] }: a shortcut's actions, the last one Cutling's own.
  const shortcutsEditor = (o) => `<div class="scapp">${scLabel}<div class="scname">${esc(o.name)}</div><div class="scacts">${o.actions.map((a) => `<div class="scact ${a.ours ? "ours" : ""}">${a.ours ? `<i class="ci">${sym("doc.on.clipboard", true)}</i>` : `<i class="gi"></i>`}<span>${a.t}</span></div>`).join('<div class="scline"></div>')}</div></div>`;
  // o: { rows [{ t, s }] }: a personal automation.
  const automation = (o) => `<div class="scapp">${scLabel}<div class="scname">Automation</div>${o.rows.map((r) => `<div class="scauto"><b>${esc(r.t)}</b><span>${esc(r.s)}</span><em>${sym("checkmark", true)}Run Immediately</em></div>`).join("")}</div>`;
  // The iOS share sheet, as far as Cutling's two entries go.
  const shareSheet = (o) => `<div class="dim"></div><div class="ssheet"><div class="pv"><span class="pvi">${sym("doc.text")}</span><div><b>${esc(o.title)}</b><u>${esc(o.kind)}</u></div></div>
    <div class="apps">${["AirDrop", "Messages", "Mail", "Notes"].map((a) => `<div><i></i>${a}</div>`).join("")}<div><i style="background:#17BB8A">${sym("doc.on.clipboard", true)}</i>Cutling</div></div>
    <div class="acts" style="display:block"><div>Copy${sym("doc.on.doc")}</div><div class="on">${S.strings.actionName}${sym("character.textbox")}</div><div>Save to Files${sym("square.and.arrow.down")}</div></div></div>`;

  // o: { under (html), crumb, kb (Cutling keyboard state), syskb, sheet (element), sheetTop, sheetKb, over (html), taps [selector | {x, y}] }
  function phone(o) {
    const s = stage(Math.round(480 * SCALE), Math.round(996 * SCALE), "plain");
    const ph = el("phone", statusBar(o.crumb) + (o.under || ""));
    ph.style.transform = `scale(${SCALE})`;
    if (o.kb) {
      const wrap = el("kbwrap");
      wrap.appendChild(X.keyboard(o.kb));
      wrap.appendChild(el("sysrow", `${sym("globe")}${sym("mic")}`));
      ph.appendChild(wrap);
    }
    if (o.syskb) ph.appendChild(sysKeyboard());
    if (o.over) ph.insertAdjacentHTML("beforeend", o.over);
    if (o.sheet) {
      ph.appendChild(el("dim"));
      const w = el("sheetwrap", '<div class="grabber"></div>', { top: (o.sheetTop || 64) + "px" });
      w.appendChild(o.sheet);
      ph.appendChild(w);
      if (o.sheetKb) { const k = sysKeyboard(); k.style.zIndex = 7; ph.appendChild(k); }
    }
    s.appendChild(ph);
    // A tap ring is placed once the picture is laid out, on the element the selector names.
    s._after = () => {
      for (const t of o.taps || []) {
        let x = t.x, y = t.y;
        if (Array.isArray(t) || typeof t === "string") { const [sel, dx, dy] = [].concat(t), n = ph.querySelector(sel); if (!n) throw new Error("tap target " + sel + " not found"); const a = n.getBoundingClientRect(), b = ph.getBoundingClientRect(); x = (a.left + a.width / 2 - b.left) / SCALE + (dx || 0); y = (a.top + a.height / 2 - b.top) / SCALE + (dy || 0); }
        ph.appendChild(el("tapring", "", { left: x + "px", top: y + "px" }));
      }
    };
    return s;
  }
  // The lower part of an iPad in portrait, with Cutling's keyboard at KeyStyle's iPad sizes.  o: { chat, kb }
  function pad(o) {
    const s = stage(560, Math.round(996 * SCALE), "plain"), c = D.chats[o.chat];
    const body = el("padv", `<div class="padchat"><div class="bub">${esc(c.bubbles[c.bubbles.length - 1])}</div><div class="tf">Message</div></div>`);
    const wrap = el("kbwrap");
    for (const [k, v] of Object.entries(S.kbPad)) if (k !== "about") wrap.style.setProperty(`--kb-${k}`, px(v));
    wrap.appendChild(X.keyboard({ ...o.kb, globe: true }));
    body.appendChild(wrap);
    s.appendChild(body);
    return s;
  }

  // ---- the first picture's cards: a cutling as the editor shows it, and what it types -------------------------------
  // o: { cutling, ctx, when }
  function explain(o) {
    const s = stage(500, 420, "plain"), c = D.cutlings[o.cutling];
    s.appendChild(el("xcard", `<div class="xl">In the editor</div><div class="xt ttext">${X.editorHTML(c)}</div><div class="xarrow">${sym("arrow.right", true)}</div><div class="xl">${esc(o.when)}</div><div class="xbub">${esc(X.typed(o.cutling, o.ctx))}</div>`));
    return s;
  }
  // rows: [{ icon, t, s, tag }]: where a shortcut can run.
  function map(rows) {
    const s = stage(640, 420, "plain");
    s.appendChild(el("xmap", rows.map((r) => `<div class="mr"><i>${sym(r.icon, true)}</i><div><b>${esc(r.t)}</b><span>${esc(r.s)}</span></div><em class="${r.live ? "live" : ""}">${esc(r.tag)}</em></div>`).join("")));
    return s;
  }

  // ---- the page: one picture, its tiles left to right, wrapping at the picture's width ----------------------------
  function page(flow) {
    P.tokens(document.documentElement);
    P.colours(document.documentElement, "light");
    const h = document.createElement("h1"); h.textContent = flow.title; document.body.appendChild(h);
    const p = document.createElement("p"); p.className = "lede"; p.textContent = flow.note; document.body.appendChild(p);
    const row = el("tiles wrap", "", { maxWidth: (flow.wrap || 2300) + "px" });
    const stages = [];
    for (const t of flow.tiles) {
      const wrap = el("tile-wrap"), st = t.stage();
      wrap.style.width = st.style.width;
      wrap.appendChild(el("tcap", `<span class="badge ${t.badge[0]}">${esc(t.badge[1])}</span><span class="say">${esc(t.say)}</span>${t.kbd ? `<span class="kbdnote">${esc(t.kbd)}</span>` : ""}`));
      wrap.appendChild(st);
      row.appendChild(wrap);
      stages.push(st);
    }
    document.body.appendChild(row);
    // captions in one row of tiles share a height, so the stages line up
    const caps = [...row.querySelectorAll(".tcap")], tops = new Map();
    for (const c of caps) { const y = c.getBoundingClientRect().top; tops.set(y, Math.max(tops.get(y) || 0, c.offsetHeight)); }
    for (const c of caps) c.style.minHeight = tops.get(c.getBoundingClientRect().top) + "px";
    for (const st of stages) if (st._after) st._after();
    // a symbol with no mask file would draw as a filled square: say so on the picture instead
    const missing = new Set();
    Promise.all([...document.querySelectorAll(".sym")].map((n) => new Promise((done) => { const u = (n.style.getPropertyValue("--m").match(/url\((.*)\)/) || [])[1]; const i = new Image(); i.onload = done; i.onerror = () => { missing.add(u.split("/").slice(-2).join("/")); done(); }; i.src = u; }))).then(() => {
      if (missing.size) document.body.appendChild(el("missing", "MISSING SYMBOLS: " + [...missing].join(", ")));
    });
  }

  window.STAGE = { stage, macScene, macPanel, sysStage, macWindow, phone, pad, chat, shortcutsRun, shortcutsEditor, automation, shareSheet, explain, map, page };
})();
