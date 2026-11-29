// Draws one frame of the Mac windows from spec.json (window.SPEC, written by build.mjs). No size or colour lives here.
(function () {
  const S = window.SPEC, T = S.tokens, L = S.strings, D = S.seed;
  const q = new URLSearchParams(location.search);
  const F = S.frames.find((f) => f.id === q.get("id"));
  const theme = q.get("theme") || "light", dark = theme === "dark", C = S.colors[theme];
  const root = document.documentElement;
  root.dataset.theme = theme;
  const px = (v) => (typeof v === "number" ? v + "px" : v);
  for (const [g, o] of Object.entries(T)) {
    if (g === "motion") continue;
    if (typeof o !== "object") { root.style.setProperty(`--${g}`, px(o)); continue; }
    for (const [k, v] of Object.entries(o)) root.style.setProperty(`--${g}-${k}`, g === "ic" && k === "cols" ? v : px(v));
  }
  root.style.setProperty("--unl-roomCols", T.unl.roomCols);
  for (const [k, v] of Object.entries(C)) root.style.setProperty(`--c-${k}`, v);

  const sym = (name, semi, cls) => `<i class="sym ${cls || ""}" style="--m:url(${semi ? "semi" : "sym"}/${name}.png)"></i>`;
  const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;");
  const el = (cls, html, style) => { const d = document.createElement("div"); d.className = cls; if (html != null) d.innerHTML = html; if (style) Object.assign(d.style, style); return d; };
  const tint = (key) => S.colors.tint[key || "default"][dark ? 1 : 0];
  const tileBg = (color) => `background:linear-gradient(color-mix(in srgb, ${tint(color)} ${T.tile.sheen}, white), ${tint(color)})`;
  const darkGlyph = (color) => (S.colors.darkGlyphOn.includes(color) ? "dark" : "");
  const art = window.ART;
  const keys = (combo, inline) => `<span class="keys ${inline ? "in" : ""}">${combo.map((k) => `<span class="key">${k}</span>`).join("")}</span>`;
  const st = F.state || {};
  const combo = st.customCombo ? D.newCombo : D.combo;
  // %1 %2 take the arguments; %s is the shortcut as keycaps
  const fmt = (text, args) => esc(text).replace(/%(\d)/g, (_, n) => esc((args || [])[n - 1])).replace(/%s/g, keys(combo, true));
  const lights = (off) => `<div class="lights">${["r", "y", "g"].map((c) => `<i class="${off ? "off" : c}"></i>`).join("")}</div>`;
  const tog = (on) => `<div class="tog ${on ? "on" : ""}"></div>`;
  const pb = (label, cls) => `<div class="pb ${cls || ""}">${esc(label)}</div>`;
  const cb = (label, cls, extra) => `<div class="cb ${cls || ""}">${extra || ""}${esc(label)}</div>`;
  const cond = (expr) => !expr || expr.split("&").every((p) => (p[0] === "!" ? !st[p.slice(1)] : !!st[p]));
  const stile = (icon, color) => `<div class="stile ${darkGlyph(color)}" style="${tileBg(color)}">${sym(icon, true)}</div>`;

  // ---- Settings ---------------------------------------------------------------------------------------------
  function control(c) {
    if (!c) return "";
    const [kind, arg] = c.split(":");
    const disk = D.disk;
    switch (kind) {
      case "toggle": return tog(st[arg]);
      case "button": return pb(L[arg]);
      case "value": return `<span class="v">${fmt(L.slash, [st.counts[arg], D[{ textCount: "maxText", imageCount: "maxImages", totalCount: "maxTotal" }[arg]]])}</span>`;
      case "usedOf": return `<span class="v">${fmt(L.usedOf, [st.used, D.freeLimit])}</span>`;
      case "recorder":
        if (st.rec === "recording") return `<div class="rec on">${esc(L.pressKeys)}${sym("xmark.circle.fill")}</div>`;
        return (st.customCombo ? pb(L.reset) : "") + `<div class="rec">${keys(combo)}</div>`;
      case "access": return st.trusted ? `<span class="status ok">${sym("checkmark.circle.fill")}${esc(L.granted)}</span>` : `<span class="status warn">${sym("exclamationmark.triangle.fill")}${esc(L.notGranted)}</span>`;
      case "folderPopup": return `<span class="popup" data-anchor="folder">${st.folder ? sym("folder.fill") + esc(D.folder) : esc(L.askEachTimeSave)}<span class="chev">${sym("chevron.up.chevron.down", true)}</span></span>`;
      case "syncStatus": return st.syncing ? `<span class="status"><i class="spin"></i>${esc(L.syncing)}</span>` : `<span class="status ok">${sym("checkmark.circle.fill")}${esc(L.upToDate)}</span>`;
      case "historyCount": return `<span class="v">${fmt(L.slash, [st.counts.history, D.maxHistory])}</span>` + (st.clearArmed ? pb(L.clearHistoryAsk, "armed") : pb(L.clearHistory, st.counts.history ? "danger" : "danger off"));
      case "cleanUp": return `<span class="v">${disk.labels.orphaned}</span>` + pb(L.cleanUp);
      case "deletedOpen": return `<span class="v">${fmt(L.cutlingsCount, [st.deletedCount])}</span>` + pb(L.open);
      default: return "";
    }
  }
  function rowHTML(r) {
    const disk = D.disk;
    if (r.control === "slots") return `<div class="srow join"><div class="slots">${Array.from({ length: D.freeLimit }, (_, i) => `<i class="${i < st.used ? "on" : ""}"></i>`).join("")}</div></div>`;
    if (r.control === "unlockButtons") return `<div class="srow end join">${st.restoring ? pb(L.restoring, "off") : pb(L.restorePurchases)}${pb(L.unlockCutlingDots, "tint")}</div>`;
    if (r.control === "accessButtons") return `<div class="srow end join">${pb(L.showInFinder)}${pb(L.grantAccess, "tint")}</div>`;
    if (r.control === "diskBar") {
      if (st.noImages) return `<div class="srow col"><div class="sbar"></div><div class="legend"><span>${esc(L.noImages)}</span></div></div>`;
      const segs = [["saved", "accent", "segSaved"], ["history", "segHistory", "segHistory"], ["deleted", "segDeleted", "segDeleted"]];
      if (st.orphaned) segs.push(["orphaned", "segOther", "segOther"]);
      return `<div class="srow col"><div class="sbar">${segs.map(([k, c]) => `<i style="flex:${st.orphaned && k === "orphaned" ? disk.deleted : disk[k]} 0 0;background:var(--c-${c})"></i>`).join("")}</div>
        <div class="legend">${segs.map(([k, c, label]) => `<span><b style="background:var(--c-${c})"></b>${esc(L[label])} <em>${disk.labels[k]}</em></span>`).join("")}</div>
        <div class="d" style="margin:0">${esc(L.storageBody)}</div></div>`;
    }
    const dKey = { unlockedText: st.early ? "boughtEarly" : "unlockedOn", shortcutText: st.rec === "refused" ? "shortcutTaken" : "showCutlingBody", loginText: st.loginWaiting ? "loginWaiting" : "loginBody" }[r.d] || r.d;
    const warn = (r.d === "shortcutText" && st.rec === "refused") || (r.d === "loginText" && st.loginWaiting);
    const title = r.t === "version" ? esc(D.version) : esc(L[r.t]);
    const desc = dKey ? `<div class="d ${warn ? "warn" : ""}">${fmt(L[dKey])}${r.link ? ` <a>${esc(L[r.link])}</a>` : ""}</div>` : "";
    return `<div class="srow">${r.tile ? stile(r.tile[0], r.tile[1]) : ""}<div class="rt"><div class="t">${title}</div>${desc}</div><div class="rc">${control(r.control)}</div></div>`;
  }
  function settings() {
    const w = el("win settings");
    const onePage = F.pane === "all";
    const tabs = S.settings.tabs.map((t) => `<div class="tab ${t.id === F.pane ? "on" : ""}">${sym(t.icon)}${esc(L[t.label])}${cond(t.badgeWhen) && t.badgeWhen ? '<span class="badge">!</span>' : ""}</div>`).join("");
    w.innerHTML = lights() + (onePage ? `<div class="shead"><div class="ttl one">${esc(L.settingsTitle)}</div></div>` : `<div class="shead"><div class="ttl">${esc(L[F.pane])}</div><div class="tabs">${tabs}</div></div>`);
    let html = "";
    for (const pane of onePage ? S.settings.tabs.map((t) => t.id) : [F.pane]) {
      if (onePage && pane !== S.settings.tabs[0].id) html += `<div class="sec big">${esc(L[pane])}</div>`;
      for (const card of S.settings.panes[pane]) {
        if (!cond(card.when)) continue;
        if (card.header) html += `<div class="sec">${esc(L[card.header])}${card.headerValue ? `<span class="v">${st.noImages ? D.disk.labels.zero : D.disk.labels.total}</span>` : ""}</div>`;
        html += `<div class="scard">${card.rows.filter((r) => cond(r.when)).map(rowHTML).join("")}</div>`;
      }
    }
    w.appendChild(el("pane", html));
    return w;
  }
  function folderMenu() {
    const m = el("menu glass pop");
    m.innerHTML = `<div class="mi">${st.folder ? '<i class="chk"></i>' : sym("checkmark", true, "chk")}${esc(L.askEachTimeSave)}</div>
      <div class="mi sel">${st.folder ? sym("checkmark", true, "chk") : '<i class="chk"></i>'}${sym("folder.fill", false, "f")}${esc(D.folder)}</div><div class="msep"></div><div class="mi"><i class="chk"></i>${esc(L.changeFolder)}</div>`;
    return m;
  }

  // ---- the editor -------------------------------------------------------------------------------------------
  const pieces = (ps, selPill) => ps.map(([k, v], i) => {
    if (k === "b") return `<span class="pill ${i === selPill ? "sel" : ""}">${esc(v)}</span>`;
    if (k === "s") return `<b>${esc(v)}</b>`;
    if (k === "e") return `<i>${esc(v)}</i>`;
    if (k === "a") return `<a>${esc(v)}</a>`;
    if (k === "k" || k === "n") return `<span class="${k}">${esc(v)}</span>`;
    return esc(v);
  }).join("");
  function editor() {
    const w = el("win editor");
    const image = F.kind === "image";
    const c = F.cutling === "new" ? { name: "", icon: "doc.text", color: "default" } : D[F.cutling] || D.cutlings[0];
    const caret = '<span class="caret"></span>';
    let tile;
    if (image) tile = F.filled ? `<div class="btile img">${art[F.filled]("xMidYMid slice")}</div>` : `<div class="btile none">${sym("photo", true)}</div>`;
    else tile = `<div class="btile ${darkGlyph(F.color || c.color)}" style="${tileBg(F.color || c.color)}" data-anchor="tile">${sym(F.icon || c.icon, true)}<span class="chev">${sym("chevron.down", true)}</span></div>`;
    const nameText = F.name != null ? F.name : c.name;
    const name = `<div class="name ${F.focus === "name" ? "focus" : ""}">${nameText ? esc(nameText) : ""}${F.focus === "name" ? caret : ""}${nameText ? "" : `<span class="ph">${esc(image ? L.namePhImage : L.namePh)}</span>`}${F.fetching ? '<i class="spin"></i>' : ""}</div>`;
    let body = "";
    if (image) {
      const buttons = `<div class="wbtns">${pb(L.photosLibrary)}${pb(L.chooseFile)}${pb(L.paste, F.canPaste ? "" : "off")}${F.filled ? `<span class="meta">${esc(F.meta)}</span>` : ""}</div>`;
      body = F.filled ? `<div class="well has"><div class="pic">${art[F.filled]("xMidYMid meet")}</div>${buttons}</div>` : `<div class="well none">${sym("photo.badge.plus")}<div class="h">${esc(L.noImage)}</div><div class="b">${esc(L.dropImage)}</div>${buttons}</div>`;
    } else {
      let text = "", mono = "";
      if (F.cutling === "new") text = (F.focus === "text" ? caret : "") + `<span class="ph">${esc(L.textPh)}</span>`;
      else if (c.pieces) text = pieces(c.pieces, F.selPill) + (F.focus === "text" && F.selPill == null ? caret : "");
      else if (c.lines) { text = pieces(c.lines); mono = "mono"; }
      else text = esc(c.value) + (F.focus === "text" ? caret : "");
      const fmtChip = F.format ? `<span class="chip">${esc(F.format === "code" ? fmt(L.fmtCodeLang, [c.lang]) : L.fmtRich)}${sym("chevron.up.chevron.down", true)}</span>` : "";
      const count = F.cutling === "new" ? "0" : c.count || String(c.value.length);
      const strip = `<div class="strip">${F.format === "code" ? "" : `<span class="sb ${F.pop === "vars" ? "on" : ""}" data-anchor="vars">${sym("curlybraces", true)}${esc(L.addVariable)}${sym("chevron.down", true, "dn")}</span>`}<span class="sb ${F.canPaste ? "" : "off"}">${sym("doc.on.clipboard", true)}${esc(L.paste)}</span><span class="grow"></span>${fmtChip}<span class="count ${F.near ? "near" : ""}">${fmt(L.count, [count, D.textLimit])}</span></div>`;
      body = `<div class="tcard ${F.focus === "text" ? "focus" : ""}"><div class="tbody ${mono}">${text}</div>${strip}</div>`;
      for (const n of F.notes || []) body += `<div class="note">${sym(n === "trimmed" ? "scissors" : "exclamationmark.triangle.fill", true)}<span>${n === "trimmed" ? fmt(L.trimmed, [D.textLimit]) : esc(L.sensitiveCard)}</span></div>`;
    }
    const types = F.types || [];
    const suggest = image ? "" : `<div class="srow"><div class="rt"><div class="t">${esc(L.suggestFor)}</div><div class="d">${esc(L.suggestBody)}</div></div><div class="rc" data-anchor="suggest">${types.length ? `<span class="tags">${types.map((t) => `<span class="tag">${esc(L[t])}</span>`).join("")}</span>` : `<span class="v">${esc(L.none)}</span>`}<span class="popup"><span class="chev">${sym("chevron.up.chevron.down", true)}</span></span></div></div>`;
    const auto = `<div class="srow"><div class="rt"><div class="t">${esc(L.autoDelete)}</div>${F.autoDelete ? `<div class="d">${esc(L.autoDeleteBody)}</div>` : ""}</div><div class="rc">${F.autoDelete ? `<span class="datef">${esc(D.date)}</span>` : ""}${tog(F.autoDelete)}</div></div>`;
    const bar = `<div class="ebar">${F.isNew ? "" : cb(L.deleteCutling, "red")}<span class="grow"></span>${cb(L.cancel)}${cb(L.save, "tint " + (F.saveOff ? "off" : ""))}</div>`;
    w.innerHTML = lights() + `<div class="tbar"><div class="ttl">${esc(L[F.title])}</div><div class="tgroup">${sym("arrow.uturn.backward", true, F.canUndo ? "" : "off")}${sym("arrow.uturn.forward", true, "off")}</div></div>
      <div class="ed"><div class="ident">${tile}${name}</div>${body}<div class="scard opts">${suggest}${auto}</div></div>${bar}`;
    return w;
  }
  function popover() {
    const kind = F.pop, p = el("pv glass pop");
    let w = T.pop.wIcon;
    if (kind === "icon") {
      const cur = F.icon || D.cutlings[0].icon, col = F.color || D.cutlings[0].color;
      p.innerHTML = `<div class="ph">${esc(L.color)}</div><div class="swatches">${D.swatches.map((s) => `<i class="${s === col ? "on" : ""}" style="background:${tint(s)}"></i>`).join("")}<i class="wheel"></i></div>
        <div class="pfield">${sym("magnifyingglass", true)}${esc(L.searchIcons)}</div><div class="cats">${D.cats.map((c, i) => `<i class="${i === D.catOn ? "on" : ""}">${sym(c, true)}</i>`).join("")}</div>
        <div class="igrid">${D.icons.map((n) => `<i class="${n === cur ? "on" : ""}">${sym(n, true)}</i>`).join("")}</div>`;
    } else if (kind === "suggest") {
      w = T.pop.wSuggest;
      p.innerHTML = D.inputTypes.map(([k, icon], i) => `<div class="prow ${i === F.popSel ? "sel" : ""}">${sym(icon, true)}${esc(L[k])}<span class="grow"></span>${(F.types || []).includes(k) ? sym("checkmark", true, "tick") : ""}</div>`).join("");
    } else if (kind === "ask") {
      w = T.pop.wAsk;
      const choice = (v, first, focus) => `<div class="in ${focus ? "focus" : ""}">${v ? esc(v) : ""}${focus ? '<span class="caret"></span>' : ""}${v ? "" : `<span class="ph">${esc(L.choice)}</span>`}${sym("checkmark", true, "tick " + (first ? "" : "no"))}</div>`;
      p.innerHTML = `<div class="pt">${esc(L.askEachTime)}<span class="x">${cb(L.done, "tint")}</span></div>
        <div class="lf"><label>${esc(L.name)}</label><div class="in">Plan</div></div>
        <div class="lf"><label>${esc(L.choices)}</label>${choice("Basic", true)}${choice("Pro")}${choice("", false, true)}<div class="add">${sym("plus.circle.fill")}${esc(L.addChoice)}</div></div>
        <div class="foot">${esc(L.tickedFirst)}</div>`;
    } else if (kind === "allvars") {
      w = T.pop.wVars;
      let rows = `<div class="pfield">${sym("magnifyingglass", true)}${esc(L.search)}</div>`;
      D.vars.forEach((g, gi) => {
        rows += `<div class="plabel">${esc(L[g.group])}</div>`;
        g.rows.forEach(([icon, key, sample], i) => { rows += `<div class="prow tall ${!gi && !i ? "sel" : ""}"><span class="rtile">${sym(icon, true)}</span>${esc(L[key])}<span class="grow"></span><span class="s">${esc(sample)}</span></div>`; });
      });
      p.innerHTML = rows;
      p.style.gap = px(T.card.descGap);
    }
    p.style.width = px(w);
    p.appendChild(el("arrow"));
    return p;
  }
  function varsMenu() {
    const m = el("menu glass pop");
    m.innerHTML = `<div class="mhead">${esc(L.varsHead)}</div>` + ["askEachTime", "todaysDate", "time", "cursorPosition", "clipboardText"].map((k, i) => `<div class="mi ${i ? "" : "sel"}">${esc(L[k])}</div>`).join("") + `<div class="msep"></div><div class="mi">${esc(L.allVariables)}…</div>`;
    return m;
  }

  // ---- Recently Deleted ---------------------------------------------------------------------------------------
  function deleted() {
    const w = el("win deleted glass");
    let items = F.items === "empty" ? [] : D.deleted;
    if (F.items === "many") { items = []; for (let i = 0; i < D.deletedMany; i++) items.push({ ...D.deleted[i % D.deleted.length], days: Math.max(1, D.deleted[0].days - i * 2) }); }
    const more = `<div class="circle ${F.menu ? "on" : ""}" data-anchor="more">${sym("ellipsis", true)}</div>`;
    let html = lights() + `<div class="dbar"><div class="ttl">${esc(L.recentlyDeleted)}${items.length ? `<span class="n">${items.length}</span>` : ""}</div>${items.length ? more : ""}</div>`;
    if (!items.length) { w.innerHTML = html + `<div class="list"><div class="empty">${sym("trash")}<div class="h">${esc(L.noDeleted)}</div><div class="b">${esc(L.deletedCaption)}</div></div></div>`; return w; }
    html += `<div class="dcap">${esc(L.deletedCaption)}</div><div class="list">`;
    items.forEach((c, i) => {
      const sel = i === F.selected, hover = i === F.hover;
      const t = c.art ? `<div class="tile img">${art[c.art]("xMidYMid slice")}</div>` : `<div class="tile ${darkGlyph(c.color)}" style="${tileBg(c.color)}">${sym(c.icon, true)}</div>`;
      const days = `<span class="days ${c.days <= T.del.soonDays ? "soon" : ""}">${c.days <= T.del.soonDays ? sym("clock", true) : ""}${c.days === 1 ? esc(L.dayLeft) : fmt(L.daysLeft, [c.days])}</span>`;
      const trail = sel ? `<div class="trail">${esc(L.recover)}<span class="kbd">${sym("return", true)}</span></div>` : hover ? `<div class="acts"><div class="c" title="${esc(L.recover)}">${sym("arrow.uturn.backward", true)}</div><div class="c red" title="${esc(L.deleteForever)}">${sym("trash", true)}</div></div>` : days;
      html += `<div class="row ${sel ? "sel" : ""} ${hover ? "hover" : ""}">${t}<div class="txt"><div class="t">${esc(c.name)}</div><div class="s">${sel || hover ? (c.days === 1 ? esc(L.dayLeft) : fmt(L.daysLeft, [c.days])) + " · " : ""}${esc(c.art ? L.image : c.value || L.empty)}</div></div>${trail}</div>`;
    });
    html += `</div>`;
    w.innerHTML = html;
    if (F.items === "many") w.appendChild(el("scroller", "", { top: px(T.del.barH + T.del.scrollTop), height: px(T.del.scrollH) }));
    return w;
  }
  function deletedMenu() {
    const m = el("menu glass pop");
    m.innerHTML = `<div class="mi sel">${esc(L.deleteAll)}…</div>`;
    return m;
  }
  function notFound() {
    const w = el("win nf");
    w.innerHTML = lights() + `<div class="tbar"><div class="ttl">${esc(L.editCutling)}</div></div><div class="list"><div class="empty">${sym("doc.text")}<div class="h">${esc(L.notFound)}</div><div class="b">${esc(L.notFoundBody)}</div>${cb(L.close)}</div></div>`;
    return w;
  }

  // ---- Welcome ------------------------------------------------------------------------------------------------
  function welcome() {
    const w = el("win welcome glass");
    const icon = (cls) => `<img class="appicon ${cls || ""}" src="assets/appicon.png">`;
    if (F.page === 1) {
      const feat = (glyph, t, d) => `<div class="feat">${sym(glyph)}<div><div class="t">${fmt(L[t])}</div><div class="d">${esc(L[d])}</div></div></div>`;
      w.innerHTML = lights() + `<div class="wel">${icon()}<h1>${esc(L.welcomeTitle)}</h1><div class="lead">${esc(L.welcomeLead)}</div>
        <div class="feats">${feat("menubar.arrow.up.rectangle", "featMenuTitle", "featMenuBody")}${feat("keyboard", "featKeysTitle", "featKeysBody")}${feat("tray.full", "featSaveTitle", "featSaveBody")}</div>
        <span class="grow"></span><div class="ctas"><div class="cta">${esc(L.continue)}</div></div></div>`;
      return w;
    }
    const granted = st.access === "granted";
    const srow = (tileIcon, color, t, d, ctl) => `<div class="srow">${stile(tileIcon, color)}<div class="rt"><div class="t">${esc(L[t])}</div><div class="d">${esc(L[d])}</div></div><div class="rc">${ctl}</div></div>`;
    w.innerHTML = lights() + `<div class="wel">${icon("small")}<h1 class="small">${esc(granted ? L.setUpAllSet : L.setUpTitle)}</h1><div class="lead">${esc(L.setUpLead)}</div>
      <div class="setup"><div class="scard">${srow("icloud.fill", "blue", "enableICloud", "enableICloudBody", tog(st.sync))}${srow("power", "green", "launchLogin", "launchLoginBody", tog(st.login))}
      ${srow("hand.raised.fill", "default", "accessTitle", granted ? "accessGrantedBody" : "accessRowBody", granted ? sym("checkmark.circle.fill", false, "okmark") : pb(L.grant, "tint"))}
      ${st.direct ? srow("arrow.down.circle.fill", "indigo", "autoUpdateRow", "autoUpdateBody", tog(st.autoUpdate)) : ""}</div></div>
      <span class="grow"></span><div class="ctas"><div class="cta back">${esc(L.back)}</div><div class="cta">${esc(L.getStarted)}</div></div></div>`;
    return w;
  }

  // ---- Unlock -------------------------------------------------------------------------------------------------
  function unlock() {
    const w = el("win unlock glass");
    const used = F.used, all = used >= D.freeLimit, done = F.mode === "done" || F.mode === "restored";
    const five = T.unl.tile * D.freeLimit + T.unl.gap * (D.freeLimit - 1);
    const ht = (c) => `<div class="ht ${darkGlyph(c.color)}" style="${tileBg(c.color)}">${sym(c.icon, true)}</div>`;
    let html = lights();
    if (done) {
      const n = T.unl.roomCols * T.unl.roomRows, own = used + (F.mode === "done" && all ? 1 : 0);
      let cells = "";
      for (let i = 0; i < n; i++) cells += i < own ? `<i class="on" style="background:${tint((D.cutlings[i] || { color: "default" }).color)}"></i>` : "<i></i>";
      html += `<div class="unl"><div class="room">${cells}</div><h1 class="doneTitle">${esc(L.itsAllYours)}</h1><div class="sub doneSub">${esc(F.mode === "restored" ? L.welcomeBack : L.thankYou)}</div>
        <div class="ufoot" style="margin-top:0"><span class="grow"></span>${cb(F.continues ? L.continue : L.done, "tint")}</div></div>`;
      w.innerHTML = html;
      return w;
    }
    let hero = "";
    for (let i = 0; i < T.unl.cells; i++) {
      if (i < used) hero += ht(D.cutlings[i]);
      else if (i === D.freeLimit && all) hero += `<div class="ht wait">${sym(F.waiting || "plus", true)}</div>`;
      else hero += `<div class="ht ghost ${i === T.unl.cells - 1 ? "far" : ""}"></div>`;
    }
    const urow = (glyph, t, d) => `<div class="urow">${sym(glyph)}<div><div class="t">${t}</div><div class="d">${d}</div></div></div>`;
    const buying = F.mode === "buying", restoring = F.mode === "restoring";
    html += `<div class="unl"><div><div class="hero">${hero}</div><div class="bracket" style="width:${five}px"></div><div class="freecap" style="width:${five}px">${fmt(L.free, [D.freeLimit])}</div></div>
      <h1>${esc(L.keepSaving)}</h1><div class="sub">${all ? fmt(L.usedAll, [D.freeLimit]) : fmt(L.usedSome, [used, D.freeLimit])}</div>
      <div class="urows">${urow("square.stack.3d.up.fill", fmt(L.roomFor, [D.maxText]), fmt(L.roomBody, [D.maxText, D.maxImages]))}${urow("laptopcomputer.and.iphone", esc(L.allThree), esc(L.allThreeBody))}${urow("checkmark.seal.fill", esc(L.payOnce), esc(L.payOnceBody))}</div>
      <div class="ufoot">${cb(restoring ? L.restoring : L.restorePurchases, "link " + (buying || restoring ? "off" : ""))}<span class="grow"></span>${cb(L.notNow, buying ? "off" : "")}${cb(fmt(L.unlockFor, [D.price]), "tint", buying ? '<i class="spin"></i>' : "")}</div></div>`;
    w.innerHTML = html;
    return w;
  }

  // ---- the hint, alerts ---------------------------------------------------------------------------------------
  function hint() {
    const h = el("hintc glass pop");
    h.innerHTML = `<div class="ic" style="${tileBg("default")}">${sym("doc.on.clipboard", true)}</div><div class="grow"><div class="t">${esc(L.hintTitle)}</div><div class="d">${fmt(L.hintBody)}</div></div><div class="x">${sym("xmark", true)}</div>`;
    h.appendChild(el("arrow"));
    return h;
  }
  function alertBox(a) {
    const d = el("alert glass");
    d.innerHTML = `<div class="t">${esc(L[a.t])}</div><div class="d">${fmt(L[a.d], a.args)}</div><div class="bs">${a.buttons.map(([k, cls]) => `<div class="b ${cls || ""}">${esc(L[k])}</div>`).join("")}</div>`;
    return d;
  }

  // ---- the stage ----------------------------------------------------------------------------------------------
  document.body.classList.add("wall");
  const box = el("box");
  const make = { settings, editor, deleted, welcome, unlock, nf: notFound }[F.win];
  let win = null;
  if (F.win === "hint") {
    box.style.width = px(F.sceneW); box.style.height = px(F.sceneH);
    document.body.style.padding = "0";
    window.SCENE.menubar(box, theme, sym);
    const h = hint();
    box.appendChild(h);
  } else {
    win = make();
    box.appendChild(win);
  }
  document.body.appendChild(box);
  if (F.win === "hint") {
    // MenuBarHintController.positionBelowStatusItem: the beak under the icon's middle, the card kept on screen
    const h = box.querySelector(".hintc"), b = box.getBoundingClientRect(), i = box.querySelector(".mbar .st.on").getBoundingClientRect();
    const mid = i.left + i.width / 2 - b.left;
    const left = Math.min(Math.max(mid - T.hint.arrowX, T.hint.edge), F.sceneW - T.hint.w - T.hint.edge);
    h.style.left = px(left); h.style.top = px(T.hint.bar + T.hint.top);
    h.querySelector(".arrow").style.left = px(mid - left - T.pop.arrow / 2);
  }
  if (F.padRight) document.body.style.paddingRight = px(F.padRight);
  if (F.padBottom) document.body.style.paddingBottom = px(F.padBottom);
  // menus and popovers hang from the control named in data-anchor, by the offsets the frame gives
  const place = (node, anchor, at) => {
    const a = box.querySelector(`[data-anchor="${anchor}"]`).getBoundingClientRect(), b = box.getBoundingClientRect();
    box.appendChild(node);
    const side = at.side || "below";
    if (side === "below") { node.style.top = px(a.bottom - b.top + at.gap); node.style.left = px(a.left - b.left + (at.dx || 0)); }
    if (side === "right") { node.style.left = px(a.right - b.left + at.gap); node.style.top = px(a.top - b.top + (at.dy || 0)); }
    if (side === "belowEnd") { node.style.top = px(a.bottom - b.top + at.gap); node.style.left = px(a.right - b.left - node.offsetWidth + (at.dx || 0)); }
    const arrow = node.querySelector(".arrow");
    if (arrow) {
      const n = node.getBoundingClientRect();
      if (side === "right") { arrow.style.left = px(T.pop.arrowOut); arrow.style.top = px(a.top + a.height / 2 - n.top - T.pop.arrow / 2); }
      else { arrow.style.top = px(T.pop.arrowOut); arrow.style.left = px(a.left + a.width / 2 - n.left - T.pop.arrow / 2); }
    }
  };
  if (F.win === "settings" && st.folderMenu) place(folderMenu(), "folder", F.at);
  if (F.win === "editor" && F.pop === "vars") place(varsMenu(), "vars", F.at);
  else if (F.win === "editor" && F.pop) place(popover(), { icon: "tile", suggest: "suggest", ask: "vars", allvars: "vars" }[F.pop], F.at);
  if (F.win === "deleted" && F.menu) place(deletedMenu(), "more", F.at);
  if (F.alert) { win.classList.add("dimmed"); const a = alertBox(F.alert); if (F.alert.top) a.style.top = px(F.alert.top); box.appendChild(a); }
})();
