// Draws one frame of direction A from spec.json (window.SPEC, written by build.mjs). No size or colour lives here.
(function () {
  const S = window.SPEC, T = S.tokens, L = { ...S.systemStrings, ...S.strings };
  const F = S.frames.find((f) => f.id === new URLSearchParams(location.search).get("id"));
  const theme = F.theme || "light", dark = theme === "dark", C = S.colors[theme];
  const root = document.documentElement;
  root.dataset.theme = theme;
  const px = (v) => (typeof v === "number" ? v + "px" : v);
  for (const [g, o] of Object.entries(T)) {
    if (g === "motion") continue;
    if (typeof o !== "object") { root.style.setProperty(`--${g}`, px(o)); continue; }
    for (const [k, v] of Object.entries(o)) root.style.setProperty(`--${g}-${k}`, px(v));
  }
  for (const [k, v] of Object.entries(C)) root.style.setProperty(`--c-${k}`, v);
  const chromeH = T.panel.pad + T.search.h + T.scope.top + T.scope.h + T.scope.bottom;
  root.style.setProperty("--chrome-h", px(chromeH));

  const sym = (name, semi) => `<i class="sym" style="--m:url(${semi ? "semi" : "sym"}/${name}.png)"></i>`;
  const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");
  const el = (cls, html, style) => { const d = document.createElement("div"); d.className = cls; if (html != null) d.innerHTML = html; if (style) Object.assign(d.style, style); return d; };
  const tint = (key) => S.colors.tint[key || "default"][dark ? 1 : 0];
  const art = window.ART;

  function tile(c, extra) {
    if (c.art) return `<div class="tile img ${extra || ""}">${art[c.art]("xMidYMid slice")}</div>`;
    if (c.plain) return `<div class="tile plain ${extra || ""}">${sym(c.icon)}</div>`;
    const base = tint(c.color), darkGlyph = S.colors.darkGlyphOn.includes(c.color);
    return `<div class="tile ${darkGlyph ? "dark" : ""} ${extra || ""}" style="background:linear-gradient(color-mix(in srgb, ${base} ${T.tile.sheen}, white), ${base})">${sym(c.icon, true)}</div>`;
  }
  const pills = (pieces) => pieces.map(([k, v]) => (k === "b" ? `<span class="pill">${esc(v)}</span>` : esc(v))).join("");

  // ---- the list model -------------------------------------------------------------------------------------
  const seedSaved = S.seed.saved.map((c, i) => ({ ...c, pinned: i < (F.pins || 0) }));
  const reply = { ...S.seed.reply, subHTML: pills(S.seed.reply.pieces) };
  function savedList() {
    if (F.list === "empty") return [];
    if (F.list === "images") return [...S.seed.images.map((c) => ({ ...c, value: c.sub, long: true })), ...seedSaved];
    if (F.list === "long") return [{ ...S.seed.long, long: true }, ...seedSaved];
    if (F.list === "many") {
      const out = [];
      for (let i = 0; out.length < S.seed.many.count; i++) {
        if (i === S.seed.many.replyAt) out.push(reply);
        if (i === S.seed.many.imageAt) out.push({ ...S.seed.images[0], value: S.seed.images[0].sub });
        out.push(seedSaved[i % seedSaved.length]);
      }
      return out;
    }
    return seedSaved;
  }
  const historyList = () => (F.list === "empty" ? [] : S.seed.history.map((h) => ({ ...h, history: true, plain: true })));
  const hit = (c, q) => (c.name || "").toLowerCase().includes(q) || (c.value || "").toLowerCase().includes(q);

  function model() {
    const out = [], q = (F.query || "").toLowerCase();
    const saved = savedList(), hist = historyList();
    const hdr = (title, n, act) => out.push({ hdr: title, n, act });
    if (q) {
      const s = saved.filter((c) => hit(c, q)), h = hist.filter((c) => hit(c, q));
      const parts = [[L.saved, s.map((c) => ({ ...c, mark: c.pinned }))], [L.history, h]];
      if (F.scope === "history") parts.reverse();
      for (const [title, rows] of parts) if (rows.length) { hdr(title, rows.length); out.push(...rows); }
      return out;
    }
    if (F.scope === "history") {
      for (const day of ["today", "yesterday"]) {
        const rows = hist.filter((c) => c.day === day);
        if (!rows.length) continue;
        hdr(L[day], null, day === "today" ? (F.clearArmed ? { text: L.clearHistory, armed: true } : { text: L.clearHistory }) : null);
        out.push(...rows);
      }
      return out;
    }
    const pinned = saved.filter((c) => c.pinned), rest = saved.filter((c) => !c.pinned);
    if (pinned.length) { hdr(L.pinned, pinned.length); out.push(...pinned); hdr(L.cutlings, rest.length); out.push(...rest); }
    else out.push(...rest);
    return out;
  }

  const returnKey = `<span class="kbd">${sym("return", true)}</span>`;
  const pastes = F.paste && F.bar !== "access";
  function rowHTML(c, state) {
    const title = c.history ? c.value : c.name;
    const sub = c.history ? `${L[c.kind]} · ${c.time}` : c.subHTML || esc(c.value);
    const mono = c.kind === "kindCode" ? " mono" : "";
    let trail = "";
    if (state.sel) trail = F.copied ? `<div class="trail">${sym("checkmark", true).replace('class="sym"', 'class="sym ok"')}${L.copied}</div>` : `<div class="trail">${pastes ? L.paste : L.copy}${returnKey}</div>`;
    else if (state.hover) {
      const first = c.history ? `<div class="c" title="${L.saveAsCutling}">${sym("plus", true)}</div>` : (c.long || (c.value || "").length > S.rules.previewLongerThan || c.art) ? `<div class="c ${state.peek ? "on" : ""}" title="${L.preview}">${sym("eye", true)}</div>` : "";
      trail = `<div class="acts">${first}<div class="c">${sym("ellipsis", true)}</div></div>`;
    }
    if (state.sel && state.peek) trail = `<div class="acts"><div class="c on">${sym("eye", true)}</div></div>` + trail;
    return `<div class="row ${state.sel ? "sel" : ""} ${state.hover ? "hover" : ""}">${tile(c)}<div class="txt ${c.history ? "one" : ""}"><div class="t${mono}"><span>${esc(title)}</span>${c.mark ? sym("pin.fill") : ""}</div><div class="s">${sub}</div></div>${trail}</div>`;
  }

  // ---- the panel ------------------------------------------------------------------------------------------
  const geo = { rows: [] };
  function panel() {
    const p = el("panel glass");
    if (F.fill) { fillIn(p); return p; }
    const q = F.query;
    p.appendChild(el("top", `<div class="field">${sym("magnifyingglass", true)}<span class="in">${q ? `<span class="typed">${esc(q)}</span><span class="caret"></span>` : `${F.scene || F.menu || F.tip || F.copied ? "" : '<span class="caret"></span>'}<span class="ph">${L.search}</span>`}</span>${q ? `<span class="grow"></span>${sym("xmark.circle.fill").replace('class="sym"', 'class="sym clear"')}` : ""}</div>
      <div class="circle ${F.menu === "plus" ? "on" : ""}" data-id="plus">${sym("plus", true)}</div><div class="circle ${F.menu === "more" ? "on" : ""}" data-id="more">${sym("ellipsis", true)}</div>`));
    const nSaved = savedList().filter((c) => !q || hit(c, q.toLowerCase())).length;
    p.appendChild(el("scope", `<div class="seg ${F.scope === "saved" ? "on" : ""}">${L.saved}<kbd>${nSaved}</kbd></div><div class="seg ${F.scope === "history" ? "on" : ""}">${L.history}</div>`));
    const list = el("list"), inner = el("inner");
    const items = model();
    if (!items.length) { list.appendChild(empty()); p.appendChild(list); return p; }
    let y = chromeH - (F.scroll || 0), i = 0, html = "";
    for (const it of items) {
      if (it.hdr) {
        html += `<div class="hdr"><span>${it.hdr}</span>${it.n != null ? `<span class="n">${it.n}</span>` : ""}<span class="grow"></span>${it.act ? `<span class="act ${it.act.armed ? "armed" : ""}">${it.act.text}${it.act.armed ? "?" : ""}</span>` : ""}</div>`;
        y += T.header.h;
      } else {
        geo.rows[i] = y;
        html += rowHTML(it, { sel: i === F.selected, hover: i === F.hover || (F.menu && i === F.menuRow), peek: !!F.peek && i === F.selected });
        y += T.row.h; i++;
      }
    }
    inner.innerHTML = html;
    if (F.scroll) inner.style.transform = `translateY(${-F.scroll}px)`;
    const masks = [];
    if (F.scroll) masks.push(`linear-gradient(transparent, black ${T.edge.h}px)`);
    if (F.bar) masks.push(`linear-gradient(black calc(100% - ${T.bar.h + T.bar.inset + T.fade.h}px), transparent calc(100% - ${T.bar.inset + T.bar.h / 2}px))`);
    if (masks.length) { list.style.webkitMaskImage = masks.join(","); list.style.webkitMaskComposite = "source-in"; list.style.maskImage = masks.join(","); list.style.maskComposite = "intersect"; }
    list.appendChild(inner);
    p.appendChild(list);
    if (F.scroll) {
      const total = y + (F.scroll || 0) - chromeH, view = T.panel.h - chromeH;
      p.appendChild(el("scroller", "", { top: px(chromeH + T.scroller.inset + (F.scroll / total) * view), height: px((view / total) * view - T.scroller.inset * 2) }));
    }
    if (F.bar === "access") p.appendChild(el("bar", `<div class="ic">${sym("accessibility", true)}</div><div class="m">${L.needsAccess}</div><div class="btn small tint">${L.grant}</div>`));
    return p;
  }

  function empty() {
    if (F.query) return el("empty", `${sym("magnifyingglass")}<div class="h">${L.noResults.replace("%@", esc(F.query))}</div><div class="b">${L.noResultsBody}</div>`);
    if (F.scope === "saved") return el("empty", `${sym("tray")}<div class="h">${L.emptySaved}</div><div class="btn">${L.newText}</div>`);
    if (F.historyOff) return el("empty", `${sym("clock")}<div class="h">${L.historyOff}</div><div class="btn">${L.settings}</div>`);
    return el("empty", `${sym("clock")}<div class="h">${L.emptyHistory}</div>`);
  }

  function fillIn(p) {
    const c = S.seed.reply, f = F.fill, field = c.fields[f.step], last = f.step === c.fields.length - 1;
    p.appendChild(el("top", `<div class="circle">${sym("chevron.left", true)}</div><div class="field"><span class="blank">${esc(field.label)}</span><span class="in">${f.typed ? `<span class="typed">${esc(f.typed)}</span>` : ""}<span class="caret"></span></span><span class="grow"></span><span class="step">${L.stepOf.replace("%lld", f.step + 1).replace("%lld", c.fields.length)}</span></div>`));
    p.appendChild(el("ftitle", `${tile(c)}<span>${esc(c.name)}</span>`));
    const text = c.pieces.map(([k, v]) => {
      if (k !== "b") return esc(v);
      if (v === field.label) return `<span class="pill now">${esc(f.typed || v)}</span>`;
      return f.values[v] ? `<span class="pill done">${esc(f.values[v])}</span>` : `<span class="pill idle">${esc(v)}</span>`;
    }).join("");
    p.appendChild(el("card", text));
    const choices = [...field.options.map((o) => [o, "circle"]), ...field.recent.map((o) => [o, "clock.arrow.circlepath"])];
    p.appendChild(el("choices", choices.map(([o, icon], i) => `<div class="choice ${f.chosen === i ? "sel" : ""}">${sym(f.chosen === i ? "checkmark" : icon, f.chosen === i)}<span>${esc(o)}</span></div>`).join("")));
    p.appendChild(el("foot", `<div class="hint"><span class="kbd plain">${sym("escape", true)}</span>${L.cancel}</div><div class="btn tint">${last ? (F.paste ? L.paste : L.copy) : L.next}${returnKey}</div>`));
  }

  // ---- what floats over the panel -------------------------------------------------------------------------
  const menus = Object.fromEntries(["row", "historyRow", "more", "plus"].map((k) => [k, S.menus[k].map((it) => it && [L[it[0]], it[1]])]));
  function menu(kind, x, y, on) {
    const m = el("menu glass pop", menus[kind].map((it, i) => (it ? `<div class="it ${i === on ? "on" : ""}"><span>${it[0]}</span><span class="k">${it[1]}</span></div>` : '<div class="sep"></div>')).join(""), { left: px(x), top: px(y) });
    return m;
  }

  function peek(x, rowY) {
    const img = F.peek === "image", c = img ? S.seed.images[0] : S.seed.long;
    const body = img ? `<div class="pic">${art[c.art]("xMidYMid meet")}</div>` : `<div class="body">${esc(c.value)}</div>`;
    const meta = img ? `<div class="f">${c.px}<b>${c.date}</b></div><div class="btn small">${sym("square.and.arrow.down", true)}${L.saveFile}</div>` : `<div class="f">${L.chars.replace("%lld", c.chars)}<b>${c.date}</b></div>`;
    const top = Math.max(rowY - T.peek.offset, T.peek.offset);
    const k = el("peek glass pop", `<div class="arrow" style="top:${rowY - top + T.row.h / 2 - T.peek.arrow2 / 2}px"></div><div class="name">${esc(c.name)}</div>${body}<div class="meta">${meta}</div>`, { left: px(x), top: px(top) });
    return k;
  }

  // ---- the stage ------------------------------------------------------------------------------------------
  const W = F.w || T.stage.w, H = F.h || T.stage.h;
  document.body.classList.add("wall");
  if (window.ALT && F.direction) { window.ALT[F.direction](F, { S, T, L, C, sym, esc, el, tile, tint, px, dark, art, W, H }); return; }
  let px0 = Math.round((W - T.panel.w) / 2), py0 = Math.round((H - T.panel.h) / 2);
  if (F.peek) px0 = T.stage.peekPanelX;
  if (F.scene) { const at = window.SCENE[F.scene](W, H, theme, sym); px0 = at.x; py0 = at.y; }
  const p = panel();
  p.style.left = px(px0); p.style.top = px(py0);
  document.body.appendChild(p);
  if (F.peek) document.body.appendChild(peek(px0 + T.panel.w + T.peek.offset, py0 + geo.rows[F.selected]));
  if (F.menu === "row" || F.menu === "historyRow") document.body.appendChild(menu(F.menu, px0 + T.panel.w / 2 - T.row.tile, py0 + geo.rows[F.menuRow] + T.row.h - T.row.padX, 0));
  if (F.menu === "more") document.body.appendChild(menu("more", px0 + T.panel.w - T.panel.pad - T.menu.w, py0 + T.panel.pad + T.circle.size + T.circle.gap, -1));
  if (F.menu === "plus") document.body.appendChild(menu("plus", px0 + T.panel.w - T.panel.pad - T.circle.size - T.circle.gap - T.menu.w, py0 + T.panel.pad + T.circle.size + T.circle.gap, 0));
  if (F.tip) {
    const segW = (T.panel.w - T.panel.pad * 2) / 2, segY = py0 + T.panel.pad + T.search.h + T.scope.top;
    document.body.appendChild(el("ring", "", { left: px(px0 + T.panel.pad), top: px(segY), width: px(segW), height: px(T.scope.h) }));
    document.body.appendChild(el("tipbox glass pop", `<div class="arrow" style="left:${segW / 2 - T.peek.arrow2 / 2}px"></div>${sym("tray.full")}<div class="w"><div class="h">${L.tipSavedTitle}</div><div class="b">${L.tipSavedBody}</div></div>${sym("xmark", true).replace('class="sym"', 'class="sym x"')}`, { left: px(px0 + T.panel.pad), top: px(segY + T.scope.h + T.tip.arrow) }));
  }
})();
