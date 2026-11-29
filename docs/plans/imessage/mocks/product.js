// Draws Cutling's own surface in Messages from window.SPEC (spec.json, written to spec.js by build.mjs).
// No size or colour lives here; check.mjs fails on a number above 2 and on a string key spec.json lacks.
(function () {
  const S = window.SPEC, L = S.strings, SYS = S.systemStrings, D = S.seed, Y = S.symbols;
  const UNITLESS = /(Weight|olumns|Cols|Max|Lines|Opacity)$/;
  const GROUPS = ["layout", "tile", "image", "scope", "circle", "search", "fill", "mark", "toast", "empty"];
  const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");
  const here = new URL(".", location.href).href;
  const sym = (name, semi, cls) => `<i class="sym ${cls || ""}" style="--m:url(${here}${semi ? "semi" : "sym"}/${name}.png)"></i>`;
  const el = (cls, html, style) => { const d = document.createElement("div"); d.className = cls; if (html != null) d.innerHTML = html; if (style) Object.assign(d.style, style); return d; };
  const say = (text, ...args) => args.reduce((t, a) => t.replace(/%@|%lld/, a), text);

  function tokens(root) {
    for (const g of GROUPS) for (const [k, v] of Object.entries(S[g])) {
      if (typeof v !== "number") continue;
      root.style.setProperty(`--${g}-${k}`, UNITLESS.test(k) ? String(v) : v + "px");
    }
  }
  function colours(node, theme) {
    node.dataset.theme = theme;
    for (const [k, v] of Object.entries(S.colors[theme])) if (k !== "about") node.style.setProperty(`--c-${k}`, v);
  }
  const tint = (key, dark) => S.colors.tint[key || "default"][dark ? 1 : 0];
  const byId = (id) => D.cutlings.find((c) => c.id === id);
  const pinnedFirst = (list) => [...list.filter((c) => c.pinned), ...list.filter((c) => !c.pinned)];
  const plain = (c, values) => c.text || c.pieces.map(([k, v]) => (k === "b" ? (values && values[v]) || v : v)).join("");
  const matches = (c, q) => (c.name + " " + (c.kind === "text" ? plain(c) : "")).toLowerCase().includes(q.toLowerCase());

  // ---- tiles ----------------------------------------------------------------------------------------------
  const mark = (only) => `<div class="veil ${only ? "only" : ""}">${sym(Y.inserted, true)}${only ? "" : `<span>${esc(L.inserted)}</span>`}</div>`;
  function textTile(c, st, dark) {
    const pv = c.text ? esc(c.text) : c.pieces.map(([k, v]) => (k === "t" ? esc(v) : `<span class="pillx">${esc(v)}</span>`)).join("");
    return `<div class="tile ${st.pressed === c.id ? "pressed" : ""}" data-id="${c.id}"><div class="hd"><i class="sym" style="--m:url(${here}sym/${c.icon}.png);color:${tint(c.color, dark)}"></i><span>${esc(c.name)}</span>${c.pinned ? sym(Y.pinned, false, "pin") : ""}</div><div class="pv">${pv}</div>${st.marked === c.id ? mark() : ""}</div>`;
  }
  const picture = (c, st) => (st.missing === c.id ? `<div class="ph">${sym(Y.missing)}</div>` : `<img src="${here}img/${c.img}.svg" alt="">`);
  function imageTile(c, st) {
    return `<div class="tile pic ${st.pressed === c.id ? "pressed" : ""} ${st.missing === c.id ? "blocked" : ""}" data-id="${c.id}"><div class="th">${picture(c, st)}</div><div class="tx"><div class="hd"><span>${esc(c.name)}</span>${c.pinned ? sym(Y.pinned, false, "pin") : ""}</div><div class="pv">${esc(c.gif ? L.gif : L.image)}</div></div>${st.marked === c.id ? mark() : ""}</div>`;
  }
  function square(c, st) {
    return `<div class="sq ${st.pressed === c.id ? "pressed" : ""} ${st.missing === c.id ? "blocked" : ""}" data-id="${c.id}">${picture(c, st)}${c.gif ? `<div class="badge">${esc(L.gif)}</div>` : ""}${st.marked === c.id ? mark(true) : ""}</div>`;
  }

  // ---- row A ----------------------------------------------------------------------------------------------
  const circle = (name, cls, m) => `<div class="circ ${cls || ""}" data-m="${m || name}">${sym(name, true)}</div>`;
  function scopeRow(st) {
    const seg = (key, label) => `<span class="${st.scope === key ? "on" : ""}" data-m="scope-${key}">${esc(label)}</span>`;
    return `<div class="scope">${seg("all", L.scopeAll)}${seg("images", L.scopeImages)}${seg("text", L.scopeText)}</div>${circle(Y.search, "", "search")}`;
  }
  function searchRow(q, open) {
    const body = q ? `<span class="typed">${esc(q)}</span><i class="caret"></i>${sym(Y.clear, false, "clear")}` : `${open ? '<i class="caret"></i>' : ""}<span>${esc(L.search)}</span>`;
    return `<div class="sfield" data-m="field">${sym(Y.search, true)}${body}</div>${open ? circle(Y.close, "", "close") : ""}`;
  }
  const toast = (t) => (t ? `<div class="toast">${sym(t.icon, true)}<span>${esc(L[t.key])}</span></div>` : "");

  // ---- the grid page ---------------------------------------------------------------------------------------
  // st: { library "both" | "text" | "none", scope "all" | "images" | "text", search { text } | undefined,
  //       marked, pressed, missing (cutling ids), toast { icon, key } }
  function gridPage(st, dark) {
    const v = el("cv");
    const all = pinnedFirst(D.cutlings.filter((c) => st.library !== "text" || c.kind === "text"));
    if (st.library === "none") {
      v.appendChild(el("emptyv", `${sym(Y.empty)}<div class="t">${esc(L.emptyTitle)}</div><div class="btn" data-m="open">${esc(L.openApp)}</div>`));
      return v;
    }
    const q = st.search && st.search.text;
    v.appendChild(el("rowa", (st.search ? searchRow(q, true) : st.library === "text" ? searchRow("", false) : scopeRow(st)) + toast(st.toast)));
    const scope = st.search ? "all" : st.scope;
    const shown = all.filter((c) => (scope === "all" || (scope === "images") === (c.kind === "image")) && (!q || matches(c, q)));
    if (q && !shown.length) {
      v.appendChild(el("emptyv top", `${sym(Y.search)}<div class="t">${esc(say(SYS.noResultsFor, q))}</div><div class="s">${esc(SYS.noResultsHint)}</div>`));
      return v;
    }
    const g = el(`grid ${scope === "images" ? "images" : ""}`);
    g.innerHTML = shown.map((c) => (scope === "images" ? square(c, st) : c.kind === "image" ? imageTile(c, st) : textTile(c, st, dark))).join("");
    v.appendChild(g);
    return v;
  }

  // ---- the fill-in page -------------------------------------------------------------------------------------
  // st: { cutling id, step, values { label: text }, typed, focused }
  function fillPage(st) {
    const c = byId(st.cutling), field = c.fields[st.step], last = st.step === c.fields.length - 1;
    const values = { ...(st.values || {}) };
    const chosen = st.typed || values[field.label] || (field.options ? field.options[0] : "");
    const v = el("cv");
    // The sentence as whole words and whole blanks, split around the waiting blank, so fit() can drop words from the ends.
    const side = { before: [], after: [] };
    let at = "before", now = "";
    for (const [k, t] of c.pieces) {
      if (k === "b" && t === field.label) { now = `<span class="blank now" data-m="now">${esc(chosen || t)}</span>`; at = "after"; continue; }
      if (k === "b") side[at].push(values[t] ? esc(values[t]) : `<span class="blank">${esc(t)}</span>`);
      else side[at].push(...t.match(/\S+\s*|\s+/g).map(esc));
    }
    const row = el("rowa", `${circle(Y.cancel, "", "cancel")}<div class="bar"></div>${circle(last ? Y.insert : Y.next, "go", "go")}`);
    const bar = row.querySelector(".bar");
    bar._draw = (b, a) => { bar.innerHTML = (b.length < side.before.length ? "…" : "") + b.join("") + now + a.join("").replace(a.length < side.after.length ? /\s+$/ : /$^/, "") + (a.length < side.after.length ? "…" : ""); };
    bar._side = side;
    bar._draw(side.before, side.after);
    v.appendChild(row);
    v.appendChild(el("ffield", `${st.typed ? `<span class="typed">${esc(st.typed)}</span>` : ""}${st.focused ? '<i class="caret"></i>' : ""}${st.typed ? "" : `<span>${esc(field.label)}</span>`}${st.focused ? (st.typed ? sym(Y.clear, false, "end") : "") : sym(Y.typeHere, false, "end")}`));
    const list = field.options || field.recent || [];
    const room = field.options ? S.fill.valueMax : S.fill.valueMax - 1;
    const keys = list.slice(0, room).map((t) => `<div class="vkey ${st.pressed === t ? "pressed" : ""}" data-m="value-${esc(t)}"><span>${esc(t)}</span>${field.options && t === chosen ? sym(Y.chosen, true) : ""}</div>`);
    if (!field.options) keys.push(`<div class="vkey" data-m="paste">${sym(Y.paste, false, "sec")}<span>${esc(SYS.paste)}</span></div>`);
    v.appendChild(el("values", keys.join("")));
    return v;
  }

  // FillInBar's rule: when the sentence is too long, whole words drop from the far end of the longer side, an ellipsis
  // marks each cut, and the waiting blank always shows whole. Called once the page is laid out.
  function fit(root) {
    for (const bar of root.querySelectorAll(".bar")) {
      let b = [...bar._side.before], a = [...bar._side.after];
      while (bar.scrollWidth > bar.clientWidth && (b.length || a.length)) {
        if (b.length >= a.length && b.length) b = b.slice(1); else a = a.slice(0, -1);
        bar._draw(b, a);
      }
    }
  }

  window.PRODUCT = { fit, tokens, colours, sym, esc, el, say, byId, plain, gridPage, fillPage };
})();
