// Draws Cutling's own surfaces for the smart fill-in pictures from window.SPEC (spec.json plus the Mac picker's spec,
// written by build.mjs). No size or colour lives here; check.mjs fails on a number above 2.
(function () {
  const S = window.SPEC, PK = S.picker, T = PK.tokens, K = S.kb, I = S.ios, D = S.seed;
  // The words in force. `using` draws one tile with an earlier version's words (spec.json stringsV1, stringsV2).
  let L = S.strings;
  function using(table, draw) { const keep = L; L = table || S.strings; try { return draw(); } finally { L = keep; } }
  const px = (v) => (typeof v === "number" ? v + "px" : v);
  const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");
  // The .sym rule lives in the Mac picker's stylesheet, and Chrome resolves a url() inside a variable against the sheet that uses it, so the address is made whole here.
  const here = new URL(".", location.href).href;
  const sym = (name, semi, cls) => `<i class="sym ${cls || ""}" style="--m:url(${here}${semi ? "semi" : "sym"}/${name}.png)"></i>`;
  const el = (cls, html, style) => { const d = document.createElement("div"); d.className = cls; if (html != null) d.innerHTML = html; if (style) Object.assign(d.style, style); return d; };
  const say = (key, ...args) => args.reduce((t, a) => t.replace(/%@|%lld/, a), L[key]);
  const fill = (text, ...args) => args.reduce((t, a) => t.replace(/%@|%lld/, a), text);

  // ---- variables: tokens on the root once, colours per stage so a light and a dark tile can share a page ----
  function tokens(root) {
    const set = (prefix, group) => { for (const [g, o] of Object.entries(group)) { if (g === "motion" || g === "about" || g === "colors") continue; if (typeof o !== "object") { root.style.setProperty(`--${prefix}${g}`, px(o)); continue; } for (const [k, v] of Object.entries(o)) root.style.setProperty(`--${prefix}${g}-${k}`, px(v)); } };
    set("", T); set("", S.tokens); set("kb-", K); set("ios-", I);
    for (const [k, v] of Object.entries(K.colors.light)) root.style.setProperty(`--k-${k}`, v);
    for (const [k, v] of Object.entries(I.colors.light)) root.style.setProperty(`--i-${k}`, v);
  }
  function colours(node, theme) {
    node.dataset.theme = theme;
    for (const [k, v] of Object.entries({ ...PK.colors[theme], ...S.colors[theme] })) node.style.setProperty(`--c-${k}`, v);
  }
  const tint = (key, dark) => PK.colors.tint[key || "default"][dark ? 1 : 0];
  function tile(c, cls, dark) {
    const base = tint(c.color, dark), darkGlyph = PK.colors.darkGlyphOn.includes(c.color);
    return `<div class="${cls} ${darkGlyph ? "dark" : ""}" style="background:linear-gradient(color-mix(in srgb, ${base} ${T.tile.sheen}, white), ${base})">${sym(c.icon, true)}</div>`;
  }
  const returnKey = `<span class="kbd">${sym("return", true)}</span>`;

  // ---- Mac picker: one fill-in state ----------------------------------------------------------------------
  // st: { cutling, step, values {label: text}, field {text, picked}, cap {icon, html, quiet, spin}, rows [...],
  //       offer {...}, bar {...}, undo, foot "paste" | "next" | "copy", tab }
  function macFill(st, dark) {
    const c = D.cutlings[st.cutling], label = c.fields[st.step], p = el("panel glass");
    const f = st.field || {};
    p.appendChild(el("top", `<div class="circle">${sym("chevron.left", true)}</div><div class="field"><span class="blank">${esc(label)}</span><span class="in">${f.text ? `<span class="typed ${f.picked ? "picked" : ""}" data-m="field">${esc(f.text)}</span>` : ""}<span class="caret"></span></span><span class="grow"></span><span class="step">${say("stepOf", st.step + 1, c.fields.length)}</span></div>`));
    p.appendChild(el("ftitle", `${tile(c, "tile", dark)}<span>${esc(c.name)}</span>`));
    const text = c.pieces.map(([k, v]) => {
      if (k !== "b") return esc(v);
      const value = (st.values || {})[v];
      if (v === label) return `<span class="pill now" data-m="pill-${esc(v)}">${esc(f.text || v)}</span>`;
      return value ? `<span class="pill done" data-m="pill-${esc(v)}">${esc(value)}</span>` : `<span class="pill idle" data-m="pill-${esc(v)}">${esc(v)}</span>`;
    }).join("");
    p.appendChild(el("card", text));
    if (st.cap) p.appendChild(el(`cap ${st.cap.quiet ? "quiet" : ""}`, `${st.cap.spin ? '<i class="spin"></i>' : sym(st.cap.icon, true)}<span>${st.cap.html}</span>${st.cap.link ? `<span class="lnk">${esc(st.cap.link)}</span>` : ""}`));
    if (st.offer) {
      const o = st.offer;
      p.appendChild(el("offer", `<div class="head"><div class="ic">${sym(o.icon, true)}</div><div class="h">${esc(o.title)}</div></div><div class="b">${o.body}</div>${o.foot ? `<div class="f">${sym("lock.fill", true)}<span>${esc(o.foot)}</span></div>` : ""}<div class="acts">${o.no ? `<div class="btn">${esc(o.no)}</div>` : ""}<div class="btn tint" data-m="yes">${esc(o.yes)}</div></div>`));
    }
    {
      const rows = (st.rows || []).map((r, i) => {
        if (r.k === "recent" || r.k === "option") return `<div class="choice ${r.sel ? "sel" : ""}">${sym(r.sel ? "checkmark" : r.k === "option" ? "circle" : "clock.arrow.circlepath", r.sel)}<span>${esc(r.t)}</span></div>`;
        if (r.k === "wait") return `<div class="sug wait"><div class="g"><i class="spin"></i></div><div class="w"><div class="t">${esc(r.t)}</div></div></div>`;
        return `<div class="sug ${r.sel ? "sel" : ""}" data-m="row-${i}"><div class="g">${sym(r.icon, true)}</div><div class="w"><div class="t">${esc(r.t)}</div><div class="s">${esc(r.s)}</div></div>${r.sel ? `<div class="trail">${returnKey}</div>` : ""}</div>`;
      }).join("");
      p.appendChild(el(`choices ${st.cap && !st.offer ? "tight" : ""}`, rows));
    }
    const main = st.foot === "next" ? L.next : st.foot === "copy" ? L.copy : L.paste;
    p.appendChild(el("foot", `<div class="hint first"><span class="kbd plain">${sym("escape", true)}</span>${L.cancel}</div>${st.tab ? `<div class="hint second"><span class="kbd plain">${sym("arrow.right.to.line", true)}</span>${L.nextBlank}</div>` : ""}<div class="btn tint" data-m="go">${main}${returnKey}</div>`));
    if (st.bar) p.appendChild(el("bar", `<div class="ic">${sym("accessibility", true)}</div><div class="m">${esc(st.bar.text)}</div><div class="btn small tint">${esc(st.bar.button)}</div>`));
    if (st.undo) p.appendChild(el("undo", `${sym("checkmark.circle.fill")}<span>${L.undoPasted}</span><span class="grow"></span><div class="btn small">${L.undo}<span class="kbd plain">${sym("command", true)}</span>Z</div>`));
    return p;
  }

  // ---- Mac Settings: the section ---------------------------------------------------------------------------
  // st: { rows [{t, on, note, status, help, link}], foot, never [names], neverNote }
  function macSettings(st) {
    const sw = (on) => `<i class="sw ${on ? "on" : ""}"></i>`;
    const row = (r) => `<div class="setrow"><span>${esc(r.t)}</span><span class="grow"></span>${sw(r.on)}</div>${r.note ? `<div class="setnote">${esc(r.note)}</div>` : ""}${r.status ? `<div class="setnote warn">${sym("exclamationmark.triangle.fill")}<span>${esc(r.status)} <b>${esc(r.link)}</b></span></div>${r.help ? `<div class="setnote">${esc(r.help)}</div>` : ""}` : ""}`;
    const w = el("setwin");
    w.innerHTML = `<h4>${L.setTitle}</h4>
      <div class="setgroup">${st.rows.map(row).join("")}</div>${st.foot ? `<div class="setnote">${esc(st.foot)}</div>` : ""}
      <h4>${L.setNever}</h4>
      <div class="setgroup">${st.never.map((a) => `<div class="setrow"><span class="app">${sym("lock.fill", true)}</span><span>${esc(a)}</span></div>`).join("")}<div class="setrow"><span class="act">${L.addApp}</span></div></div>
      ${st.neverNote ? `<div class="setnote">${esc(st.neverNote)}</div>` : ""}`;
    return w;
  }

  // ---- iPhone keyboard ---------------------------------------------------------------------------------------
  // st: { sent [[kind, text]...], keys [{t, src, tick, icon}], own, action {icon, text}, ret "next" | "insert" | "plain", cards [...] }
  function keyboard(st) {
    const k = el("kb");
    if (st.cards) {
      k.appendChild(el("kbar", `<div class="lead">${sym("doc.on.clipboard")}<span>${L.addFromClipboard}</span></div>`));
      k.appendChild(el("kgrid", `<div class="cards">${st.cards}</div>`));
    } else {
      const sent = st.sent.map(([kind, t]) => (kind === "t" ? esc(t) : `<span class="${kind}" data-m="bar-${esc(t)}">${esc(t)}</span>`)).join("");
      k.appendChild(el("kbar", `<div class="sent">${sent}</div><div class="x">${sym("xmark", true)}</div>`));
      const keys = (st.keys || []).map((v, i) => `<div class="val" data-m="key-${i}">${v.src ? sym(v.src, true, "src") : v.icon ? sym(v.icon) : ""}<span>${esc(v.t)}</span>${v.tick ? sym("checkmark", true, "tick") : ""}</div>`).join("");
      k.appendChild(el("kgrid", `<div class="own">${sym("keyboard", true)}<span>${L.typeOwn}</span></div>${st.action ? `<div class="own ${st.action.quiet ? "quiet" : ""}" data-m="action">${sym(st.action.icon, true)}<span>${esc(st.action.text)}</span></div>` : ""}<div class="vals">${keys}</div>`));
    }
    const ret = st.ret === "next" ? "arrow.right" : st.ret === "insert" ? "checkmark" : "return";
    k.appendChild(el("krow", `<div class="del">${sym("delete.left")}</div><div class="space"></div><div class="ret ${st.ret === "plain" ? "" : "go"}" data-m="ret">${sym(ret, true)}</div>`));
    return k;
  }

  // ---- iPhone sheets -------------------------------------------------------------------------------------------
  const pills = (c, values) => c.pieces.map(([k, v]) => (k !== "b" ? esc(v) : values[v] ? `<span class="ipill">${esc(values[v])}</span>` : `<span class="ipill idle">${esc(v)}</span>`)).join("");
  const chip = (c) => `<span class="ichip ${c.plain ? "plain" : ""} ${c.on ? "on" : ""}" ${c.m ? `data-m="${c.m}"` : ""}>${c.icon ? sym(c.icon, true) : ""}${esc(c.t)}${c.note ? `<em>${esc(c.note)}</em>` : ""}</span>`;
  const nav = (left, title, right) => `<div class="nav">${left}<div class="t">${esc(title)}</div>${right}</div>`;
  const xButton = `<div class="nb">${sym("xmark", true)}</div>`, spacer = `<div class="nb none"></div>`;

  // Fill a Cutling: what was found, then the cutlings it fills.
  function fillSheet(st) {
    const s = el("isheet");
    let html = nav(xButton, L.actionName, spacer);
    if (st.line) html += `<div class="ft top">${esc(st.line)}</div>`;
    if (st.none) {
      html += `${L.foundShared ? `<div class="sh">${st.shot ? L.foundScreenshot : L.foundShared}</div>` : '<div class="sh"></div>'}<div class="grp"><div class="irow"><div class="grow"><div class="name">${L.noFit}</div>${L.noFitBody ? `<div class="prev">${L.noFitBody}</div>` : ""}</div></div></div>`;
    } else {
      html += `<div class="sh">${(st.shot ? L.foundScreenshot : L.foundShared) || L.found}</div><div class="chips">${st.found.map(chip).join("")}</div>`;
      html += `<div class="sh">${st.listTitle}</div><div class="grp">${st.list.map((r) => { const c = D.cutlings[r.cutling]; return `<div class="irow">${tile(c, "itile")}<div class="grow"><div class="name">${esc(c.name)}</div><div class="prev">${pills(c, r.values)}</div></div>${r.copied ? `<span class="icopy quiet">${sym("checkmark", true)}${L.copied}</span>` : r.full ? `<span class="icopy" data-m="copy">${L.copy}</span>` : `<span class="v">${sym("chevron.right", true)}</span>`}</div>`; }).join("")}</div>`;
      if (st.kept) html += `<div class="ft">${esc(st.kept)}</div>`;
      if (st.offer) html += `<div class="sh"></div><div class="grp"><div class="irow" data-m="offer"><span class="grow">${esc(st.offer.t)}</span><i class="isw ${st.offer.on ? "on" : ""}"></i></div></div>${st.offer.note ? `<div class="ft">${esc(st.offer.note)}</div>` : ""}`;
      if (st.extra) html += `<div class="ft">${esc(st.extra)}</div>`;
    }
    s.innerHTML = html;
    return s;
  }

  // The blank's editor (FillInEditorForm), with the Suggest row this card adds.
  function editorSheet(st) {
    const s = el("isheet");
    const kind = S.kinds.find((k) => k.id === st.kind);
    s.innerHTML = nav(xButton, "", `<div class="nb go">${sym("checkmark", true)}</div>`) +
      `<div class="sh">${L.kindName}</div><div class="grp"><div class="irow">${esc(st.label)}</div></div>` +
      (st.suggest ? `<div class="sh"></div><div class="grp"><div class="irow" data-m="suggest"><span>${L.suggest}</span><span class="grow"></span><span class="v">${sym(kind.icon, true)}${st.auto ? `${L.automatic} · ` : ""}${L[kind.string]}${sym("chevron.up.chevron.down", true)}</span></div></div>${L.suggestFoot ? `<div class="ft">${L.suggestFoot}</div>` : ""}` : "") +
      `<div class="sh">${L.choices}</div><div class="grp"><div class="irow"><span class="v">${sym("plus.circle.fill", true)}</span><span class="ph">${L.choices}</span></div></div>`;
    return s;
  }
  // The kinds, as the Suggest menu lists them.
  function kindMenu(current) {
    const m = el("menu glass pop");
    m.innerHTML = [`<div class="it">${sym("checkmark", true, current === "auto" ? "" : "hide")}<span>${L.automatic}</span></div><div class="sep"></div>`]
      .concat(S.kinds.map((k) => `${k.id === "none" ? '<div class="sep"></div>' : ""}<div class="it">${sym("checkmark", true, current === k.id ? "" : "hide")}<span>${L[k.string]}</span><span class="k">${esc(k.sample)}</span></div>`)).join("");
    return m;
  }

  // The app's own fill-in sheet (FillInForm, iOS branch).
  function formSheet(st) {
    const c = D.cutlings[st.cutling], s = el("isheet");
    let html = nav(`<div class="nb">${L.cancel}</div>`, c.name, `<div class="nb go">${L.copy}</div>`);
    for (const label of c.fields) {
      const value = st.values[label], chips = st.chips[label] || [];
      html += `<div class="sh">${esc(label)}</div><div class="grp"><div class="irow" data-m="f-${esc(label)}">${value ? esc(value) : `<span class="ph">${esc(label)}</span>`}</div>${chips.length ? `<div class="irow"><div class="chips inrow">${chips.map((ch) => chip({ ...ch, plain: !ch.on })).join("")}</div></div>` : ""}</div>`;
    }
    html += `<div class="sh"></div><div class="grp"><div class="irow"><div class="grow">${pills(c, st.values)}</div></div></div>`;
    s.innerHTML = html;
    return s;
  }

  // st: { rows [{t, on, note}] }
  function iosSettings(st) {
    const s = el("isheet");
    s.innerHTML = nav(spacer, L.setTitle, `<div class="nb">${L.done}</div>`) +
      st.rows.map((r) => `<div class="sh"></div><div class="grp"><div class="irow"><span class="grow">${esc(r.t)}</span><i class="isw ${r.on ? "on" : ""}"></i></div></div>${r.note ? `<div class="ft">${esc(r.note)}</div>` : ""}`).join("");
    return s;
  }

  // One line of the source line's kind on its own, for the catalogue of its states.
  function capLine(c) {
    return el(`cap ${c.quiet ? "quiet" : ""}`, `${c.spin ? '<i class="spin"></i>' : sym(c.icon, true)}<span>${c.html}</span>${c.link ? `<span class="lnk">${esc(c.link)}</span>` : ""}`);
  }

  window.PRODUCT = { using, tokens, colours, macFill, macSettings, keyboard, fillSheet, editorSheet, kindMenu, formSheet, iosSettings, capLine, sym, esc, el, say, fill, tile };
})();
