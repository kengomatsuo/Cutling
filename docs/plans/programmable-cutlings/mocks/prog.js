// Cutling's own surfaces for programmable cutlings, drawn from window.SPEC (spec.json laid over the smart fill-ins spec
// by build.mjs). The Mac picker's panel, the keyboard's keys and the iPhone sheets reuse the classes and tokens of the
// approved fill-in mocks; what is new is the Shortcut mark, the logic pills, the latest-value key and the editor forms.
(function () {
  const S = window.SPEC, P = window.PRODUCT, { sym, esc, el, tile } = P, D = S.seed, L = S.strings, WT = S.win.tokens, PT = S.tokens.prog;
  const say = (key, ...args) => args.reduce((t, a) => t.replace(/%(\d\$)?@/, a), L[key]);
  const MARK = { r: "square.2.layers.3d.fill", if: "arrow.triangle.branch", lk: "tablecells" };
  const mark = (k) => sym(MARK[k], true, "mk");
  const spin = '<i class="spin"></i>', caret = '<span class="icaret"></span>';
  const returnKey = `<span class="kbd">${sym("return", true)}</span>`;
  const tint = (c, dark) => S.picker.colors.tint[c.color || "default"][dark ? 1 : 0];

  // ---- what a cutling types: its pieces, with the branches decided and the lookups read ---------------------------
  // pieces: ["t", text] ["b", blank] ["c", choice] ["r", shortcut result] ["lk", key blank] ["if", {s, op, v}] ["else"] ["end"]
  const choice = (label, values) => (values || {})[label] || (D.choices[label] || [""])[0];
  const lookup = (key, v) => { const t = D.lookups[key], row = t.rows.find((r) => r[0] === v); return row ? row[1] : t.other; };
  const condText = (q) => [L[{ Day: "subjDay", Time: "subjTime" }[q.s]] || q.s, L[q.op], L[{ Weekend: "dayWeekend", Weekday: "dayWeekday" }[q.v]] || q.v].join(" ");
  function resolve(c, ctx = {}) {
    const out = [], stack = [];
    let live = true;
    for (const p of c.pieces) {
      const k = p[0];
      if (k === "if") { const q = p[1], hit = q.s === "Day" ? (ctx.weekend ?? D.weekend) === (q.v === "Weekend") : choice(q.s, ctx.values) === q.v; stack.push({ up: live, hit }); live = live && hit; }
      else if (k === "else") { const f = stack[stack.length - 1]; live = f.up && !f.hit; }
      else if (k === "end") live = stack.pop().up;
      else if (live) out.push(k === "lk" ? ["t", lookup(p[1], choice(p[1], ctx.values))] : p);
    }
    return out;
  }
  const steps = (c, ctx) => [...new Set(resolve(c, ctx).filter((p) => "bcr".includes(p[0])).map((p) => p[1]))];
  const isResult = (c, name) => c.pieces.some((p) => p[0] === "r" && p[1] === name);
  // The finished text, as it lands in the other app.
  const typed = (id, ctx = {}) => resolve(D.cutlings[id], ctx).map(([k, v]) => (k === "t" ? v : k === "r" ? (ctx.results || {})[v] : choice(v, ctx.values))).join("");

  // The text as the editor draws it: every fill-in a pill, the text an If governs on a faint band.
  function editorHTML(c, o = {}) {
    const cls = o.cls || "epill";
    let depth = 0;
    return c.pieces.map((p, i) => {
      const k = p[0], on = i === o.sel ? " sel" : "";
      let h;
      if (k === "t") h = depth ? `<span class="cond">${esc(p[1])}</span>` : esc(p[1]);
      else if (k === "b") h = `<span class="${cls}${on}">${esc(p[1])}</span>`;
      else if (k === "c") h = `<span class="${cls}${on}">${esc(p[1])} ▾</span>`;
      else if (k === "r") h = `<span class="${cls}${on}">${mark("r")}${esc(p[1])}</span>`;
      else if (k === "lk") h = `<span class="${cls}${on}">${mark("lk")}${esc(say("lookupPill", p[1]))}</span>`;
      else if (k === "if") { depth++; h = `<span class="${cls} logic${on}">${mark("if")}${esc(say("ifWord", condText(p[1])))}</span>`; }
      else if (k === "else") h = `<span class="${cls} logic${on}">${esc(L.otherwise)}</span>`;
      else { depth--; h = `<span class="${cls} logic${on}">${esc(L.endIf)}</span>`; }
      return h + (i === o.caret ? '<span class="caret"></span>' : "");
    }).join("");
  }
  // A one-line preview (a card, a row, a key): the text as it would be typed now, blanks as pills by name, a Shortcut
  // result as its latest value where `results` holds one and as its name where it does not.
  function previewHTML(c, o = {}) {
    const cls = o.cls || "pill", empty = o.empty || cls;
    return resolve(c, o).map(([k, v]) => {
      if (k === "t") return esc(v);
      if (k === "r") return (o.results || {})[v] ? `<span class="${cls}">${esc(o.results[v])}</span>` : `<span class="${empty}">${mark("r")}${esc(v)}</span>`;
      const value = (o.values || {})[v];
      return value ? `<span class="${cls}">${esc(value)}</span>` : `<span class="${empty}">${esc(v)}</span>`;
    }).join("");
  }

  // ---- Mac picker: the list, and one fill-in state --------------------------------------------------------------
  // st: { query, count, rows [{ cutling, sel }] }
  function macList(st, dark) {
    const p = el("panel glass");
    p.appendChild(el("top", `<div class="field">${sym("magnifyingglass", true)}<span class="in">${st.query ? `<span class="typed">${esc(st.query)}</span><span class="caret"></span>` : `<span class="ph">${L.searchCutlings}</span>`}</span></div><div class="circle">${sym("plus", true)}</div><div class="circle">${sym("ellipsis", true)}</div>`));
    p.appendChild(el("scope", `<div class="seg on">${L.saved}<kbd>${st.count}</kbd></div><div class="seg">${L.history}</div>`));
    p.appendChild(el("list", `<div class="inner">${st.rows.map((r) => { const c = D.cutlings[r.cutling]; return `<div class="row ${r.sel ? "sel" : ""}">${tile(c, "tile", dark)}<div class="txt"><div class="t"><span>${esc(c.name)}</span></div><div class="s">${previewHTML(c)}</div></div>${r.sel ? `<div class="trail">${L.paste}${returnKey}</div>` : ""}</div>`; }).join("")}</div>`));
    return p;
  }
  // st: { cutling, at (the blank or result being edited), values {label: text}, results {name: {s: "run" | "done" | "none", v}},
  //       field {text, picked}, cap {icon, html, quiet, spin, link}, rows [...], offer {...}, foot "paste" | "next" | "copy", tab, busy }
  function macFill(st, dark) {
    const c = D.cutlings[st.cutling], ctx = { values: st.values || {}, weekend: st.weekend }, all = steps(c, ctx), at = st.at, f = st.field || {}, res = st.results || {};
    const p = el("panel glass"), running = (res[at] || {}).s === "run";
    p.appendChild(el("top", `<div class="circle">${sym("chevron.left", true)}</div><div class="field"><span class="blank">${isResult(c, at) ? mark("r") : ""}${esc(at)}</span><span class="in">${f.text ? `<span class="typed ${f.picked ? "picked" : ""}">${esc(f.text)}</span>` : ""}<span class="caret"></span></span><span class="grow"></span><span class="step">${P.say("stepOf", all.indexOf(at) + 1, all.length)}</span></div>`));
    p.appendChild(el("ftitle", `${tile(c, "tile", dark)}<span>${esc(c.name)}</span>`));
    p.appendChild(el("card", resolve(c, ctx).map(([k, v]) => {
      if (k === "t") return esc(v);
      if (v === at) return `<span class="pill now">${k === "r" ? (running ? spin : mark("r")) : ""}${esc(f.text || v)}</span>`;
      if (k === "r") { const r = res[v] || {}; return r.s === "done" ? `<span class="pill done">${mark("r")}${esc(r.v)}</span>` : r.s === "run" ? `<span class="pill idle wait">${spin}${esc(v)}</span>` : `<span class="pill idle">${mark("r")}${esc(v)}</span>`; }
      const value = ctx.values[v] || (k === "c" ? choice(v) : "");
      return value ? `<span class="pill done">${esc(value)}</span>` : `<span class="pill idle">${esc(v)}</span>`;
    }).join("")));
    if (st.cap) p.appendChild(P.capLine(st.cap));
    if (st.offer) {
      const o = st.offer;
      p.appendChild(el("offer", `<div class="head"><div class="ic">${sym(o.icon, true)}</div><div class="h">${esc(o.title)}</div></div><div class="b">${o.body}</div><div class="acts">${o.no ? `<div class="btn">${esc(o.no)}</div>` : ""}<div class="btn tint">${esc(o.yes)}</div></div>`));
    }
    p.appendChild(el(`choices ${st.cap && !st.offer ? "tight" : ""}`, (st.rows || []).map((r) => {
      if (r.k === "recent" || r.k === "option") return `<div class="choice ${r.sel ? "sel" : ""}">${sym(r.sel ? "checkmark" : r.k === "option" ? "circle" : "clock.arrow.circlepath", r.sel)}<span>${esc(r.t)}</span></div>`;
      return `<div class="sug ${r.sel ? "sel" : ""}"><div class="g">${sym(r.icon || MARK.r, true)}</div><div class="w"><div class="t">${esc(r.t)}</div><div class="s">${esc(r.s)}</div></div>${r.sel ? `<div class="trail">${returnKey}</div>` : ""}</div>`;
    }).join("")));
    const main = st.foot === "next" ? L.next : st.foot === "copy" ? L.copy : L.paste;
    p.appendChild(el("foot", `<div class="hint first"><span class="kbd plain">${sym("escape", true)}</span>${L.cancel}</div>${st.tab ? `<div class="hint second"><span class="kbd plain">${sym("arrow.right.to.line", true)}</span>${L.nextBlank}</div>` : ""}<div class="btn tint ${st.busy ? "waiting" : ""}">${main}${st.busy ? `<span class="kbd">${spin}</span>` : returnKey}</div>`));
    return p;
  }

  // ---- iPhone and iPad keyboard: Cutling's own keys, unchanged, and one key of the existing full-width kind ----------
  // st: { cards [{ cutling, tap, results }] } or { sent [[kind, text]...], keys [{t, src, tick, icon}], latest {v, age, tick}, quiet, ret }
  function keyboard(st) {
    const k = el("kb");
    if (st.cards) {
      k.appendChild(el("kbar", `<div class="lead">${sym("doc.on.clipboard")}<span>${L.addFromClipboard}</span></div><div class="x">${sym("arrow.up.forward.square")}</div>`));
      k.appendChild(el("kgrid", `<div class="kcards" style="${st.cols ? `grid-template-columns:repeat(${st.cols},1fr)` : ""}">${st.cards.map((r) => { const c = D.cutlings[r.cutling]; return `<div class="kcard ${r.tap ? "tap" : ""}"><b><i style="color:${tint(c)}">${sym(c.icon)}</i><span>${esc(c.name)}</span></b><span class="pv">${previewHTML(c, { cls: "kpill", results: r.results })}</span></div>`; }).join("")}</div>`));
    } else {
      k.appendChild(el("kbar", `<div class="sent">${st.sent.map(([kind, t]) => (kind === "t" ? esc(t) : `<span class="${kind}">${esc(t)}</span>`)).join("")}</div><div class="x">${sym("xmark", true)}</div>`));
      const keys = (st.keys || []).map((v) => `<div class="val">${v.src ? sym(v.src, true, "src") : v.icon ? sym(v.icon) : ""}<span>${esc(v.t)}</span>${v.tick ? sym("checkmark", true, "tick") : ""}</div>`).join("");
      const second = st.latest ? `<div class="own latest ${st.latest.tap ? "tap" : ""}">${sym(MARK.r, true, "src")}<span class="v">${esc(st.latest.v)}</span><span class="age">· ${esc(st.latest.age)}</span>${st.latest.tick ? sym("checkmark", true, "tick") : ""}</div>` : st.quiet ? `<div class="own quiet">${sym(MARK.r, true)}<span>${esc(st.quiet)}</span></div>` : "";
      k.appendChild(el("kgrid", `<div class="own">${sym("keyboard", true)}<span>${L.typeOwn}</span></div>${second}<div class="vals">${keys}</div>`));
    }
    const ret = st.ret === "next" ? "arrow.right" : st.ret === "insert" ? "checkmark" : "return";
    k.appendChild(el("krow", `${st.globe ? `<div class="del">${sym("globe")}</div>` : ""}<div class="del">${sym("delete.left")}</div><div class="space"></div><div class="ret ${st.ret && st.ret !== "plain" ? "go" : ""}">${sym(ret, true)}</div>`));
    return k;
  }

  // ---- iPhone sheets: a SwiftUI Form; only the marks, pills, chips and the green are Cutling's ------------------------
  const nb = { x: `<div class="nb">${sym("xmark", true)}</div>`, back: `<div class="nb">${sym("chevron.left", true)}</div>`, check: `<div class="nb go">${sym("checkmark", true)}</div>`, none: `<div class="nb none"></div>`, text: (t) => `<div class="nb">${esc(t)}</div>` };
  const row = {
    field: (v, ph, o = {}) => `${o.mark ? sym(MARK[o.mark], true, "rm") : ""}${v ? `<span>${esc(v)}</span>` : ""}${o.caret ? caret : ""}${v ? "" : `<span class="ph">${esc(ph)}</span>`}${o.spin ? `<span class="grow"></span>${spin}` : ""}`,
    pick: (label, v, o = {}) => `<span>${esc(label)}</span><span class="grow"></span><span class="v ${o.on ? "on" : ""}">${esc(v)}${sym(o.nav ? "chevron.right" : "chevron.up.chevron.down", true)}</span>`,
    link: (label, o = {}) => `<span class="${o.red ? "red" : "act"}">${o.icon ? sym(o.icon, true) : ""}${esc(label)}</span>${o.nav ? `<span class="grow"></span><span class="v">${sym("chevron.right", true)}</span>` : ""}`,
    toggle: (label, on) => `<span class="grow">${esc(label)}</span><i class="isw ${on ? "on" : ""}"></i>`,
    value: (label, v, note) => `<span>${esc(label)}</span><span class="grow"></span><span class="v">${esc(v)}${note ? ` · ${esc(note)}` : ""}</span>`,
    chips: (list) => `<div class="chips inrow">${list.map((c) => `<span class="ichip plain ${c.on ? "on" : ""}">${c.icon ? sym(c.icon, true) : ""}${esc(c.t)}${c.note ? `<span class="age">· ${esc(c.note)}</span>` : ""}</span>`).join("")}</div>`,
    kind: (icon, name, sample, o = {}) => `<div class="irow vrow ${o.on ? "on" : ""}"><i class="vi">${sym(icon, true)}</i><div class="grow"><div>${esc(name)}</div><div class="sub">${esc(sample)}</div></div></div>`,
  };
  // o: { left, title, right, body [ {h} | {g: [row html]} | {ft, warn} | {html} ] }
  function sheet(o) {
    const s = el("isheet");
    s.innerHTML = `<div class="nav">${o.left || nb.none}<div class="t">${esc(o.title || "")}</div>${o.right || nb.none}</div>` + o.body.map((b) => (b.h != null ? `<div class="sh">${esc(b.h)}</div>` : b.g ? `<div class="grp">${b.g.map((r) => (r.startsWith('<div class="irow') ? r : `<div class="irow">${r}</div>`)).join("")}</div>` : b.ft ? `<div class="ft ${b.warn ? "warn" : ""}">${b.warn ? sym("exclamationmark.triangle.fill", true) : ""}<span>${b.ft}</span></div>` : b.html)).join("");
    return s;
  }
  // The app's own fill-in sheet (FillInForm) with a Shortcut result among the blanks.
  // st: { cutling, values, results {name: {s, v}}, chips {label: [...]}, focus, notes {label: text} }
  function fillForm(st) {
    const c = D.cutlings[st.cutling], ctx = { values: st.values || {} }, res = st.results || {}, body = [];
    for (const label of steps(c, ctx)) {
      const isR = isResult(c, label), r = res[label] || {}, v = isR && r.s === "done" ? r.v : ctx.values[label];
      const rows = [row.field(v, isR ? L.fromShortcuts : label, { mark: isR ? "r" : null, caret: st.focus === label, spin: r.s === "run" })];
      if ((st.chips || {})[label]) rows.push(row.chips(st.chips[label]));
      body.push({ h: label }, { g: rows });
      if ((st.notes || {})[label]) body.push({ ft: esc(st.notes[label]), warn: true });
    }
    const text = resolve(c, ctx).map(([k, v]) => {
      if (k === "t") return esc(v);
      if (k === "r") { const r = res[v] || {}; return r.s === "done" ? `<span class="ipill">${esc(r.v)}</span>` : ctx.values[v] ? `<span class="ipill">${esc(ctx.values[v])}</span>` : `<span class="ipill idle">${mark("r")}${esc(v)}</span>`; }
      const value = ctx.values[v] || (k === "c" ? choice(v) : "");
      return value ? `<span class="ipill">${esc(value)}</span>` : `<span class="ipill idle">${esc(v)}</span>`;
    }).join("");
    body.push({ h: "" }, { g: [`<div class="grow">${text}</div>`] });
    return sheet({ left: nb.text(L.cancel), title: c.name, right: st.copied ? `<div class="nb">${sym("checkmark", true)}${L.copied}</div>` : nb.text(L.copy), body });
  }
  // Fill a Cutling (the action extension): what was found, then the cutlings it fills.
  // st: { found [{icon, t}], list [{ cutling, values, results, full, copied }], offer }
  function fillSheet(st) {
    const rows = st.list.map((r) => { const c = D.cutlings[r.cutling]; return `<div class="irow">${tile(c, "itile")}<div class="grow"><div class="name">${esc(c.name)}</div><div class="prev">${previewHTML(c, { cls: "fv", empty: "fu", values: r.values, results: r.results })}</div></div>${r.copied ? `<span class="icopy quiet">${sym("checkmark", true)}${L.copied}</span>` : r.full ? `<span class="icopy">${L.copy}</span>` : `<span class="v">${sym("chevron.right", true)}</span>`}</div>`; });
    return sheet({ left: nb.x, title: L.actionName, body: [{ h: L.found }, { g: [row.chips(st.found)] }, { h: L.cutlings }, { g: rows }, { h: "" }, { g: [row.toggle(L.sheetOffer, st.offer)] }] });
  }
  // The app's main screen, as far as a card goes.
  // st: { cards [{ cutling, copied, tap }], toast }
  function appGrid(st) {
    const cards = st.cards.map((r) => { const c = D.cutlings[r.cutling]; return `<div class="acard ${r.tap ? "tap" : ""}"><div class="r1"><i style="color:${tint(c)}">${sym(c.icon)}</i><span class="more">${sym("ellipsis", true)}</span></div><div class="nm">${esc(c.name)}</div><div class="pv">${r.raw ? esc(r.raw) : previewHTML(c, { cls: "ipill" })}</div>${r.copied ? `<div class="done">${sym("checkmark", true)}${L.copied}</div>` : ""}</div>`; }).join("");
    return `<div class="app"><div class="apptop"><div class="lt">${L.cutlings}</div><div class="tools">${sym("plus", true)}${sym("keyboard", true)}${sym("ellipsis", true)}</div></div><div class="agrid">${cards}</div>${st.toast ? `<div class="atoast">${sym("checkmark.circle.fill")}<span>${esc(st.toast)}</span></div>` : ""}<div class="asearch">${sym("magnifyingglass", true)}${L.searchCutlings}</div></div>`;
  }
  // The text page (TextPageView): the cutling's text as a note, its fill-ins as pills, the bar above the keyboard.
  // st: { cutling, sel, caret, on (the bar button pressed), resting }
  function textPage(st) {
    const bar = ["textformat", "character.textbox", "calendar", "curlybraces", "doc.on.clipboard", "bold", "italic", "underline"];
    return `<div class="tpage"><div class="tnav"><div class="nb">${sym("chevron.left", true)}</div><span class="grow"></span><div class="nb">${sym("arrow.uturn.backward", true)}</div><div class="nb go">${sym("checkmark", true)}</div></div><div class="ttext">${editorHTML(st.pieces ? { pieces: st.pieces } : D.cutlings[st.cutling], st)}</div><div class="tpbar" style="bottom:${st.barBottom}px">${bar.map((n) => `<i class="${n === st.on ? "on" : ""}">${sym(n, true)}</i>`).join("")}</div></div>`;
  }
  // The editor's sheets. Variables is the searchable picker (FillInPicker) with its new group.
  const forms = {
    variables: (o = {}) => sheet({ left: nb.x, title: L.variables, body: [
      { html: `<div class="isearch">${sym("magnifyingglass", true)}${L.search}</div>` },
      { h: L.grpBlanks }, { g: [row.kind("character.textbox", L.askEachTime, L.name), row.kind("filemenu.and.selection", L.choice, "Plan ▾")] },
      { h: L.grpLogic }, { g: [row.kind(MARK.r, L.kShortcut, L.sampleShortcut, { on: o.on === "r" }), row.kind(MARK.if, L.kIf, L.sampleIf, { on: o.on === "if" }), row.kind(MARK.lk, L.kLookup, L.sampleLookup, { on: o.on === "lk" })] },
      { h: L.grpDates }, { g: [row.kind("calendar", L.todaysDate, "Nov 29, 2026"), row.kind("clock", L.time, "9:41 AM")] }] }),
    // o: { name, focus, input, fresh, latest [value, age], menu }
    shortcut: (o) => sheet({ left: nb.back, title: L.kShortcut, right: nb.check, body: [
      { h: L.scShortcut }, { g: [row.field(o.name, L.scNamePh, { mark: "r", caret: o.focus })] }, { ft: L.scNoListFoot },
      { h: "" }, { g: [row.pick(L.scInput, o.input || L.scNone, { on: o.menu === "input" }), row.pick(L.scFresh, o.fresh || L.fresh1h)] }, { ft: L.scFreshFoot },
      { h: "" }, { g: [row.link(L.scRunNow, { icon: "play.fill" })].concat(o.latest ? [row.value(L.scLatest, o.latest[0], o.latest[1])] : []) },
      ...(o.fail ? [{ ft: esc(o.fail), warn: true }] : []),
      { h: "" }, { g: [row.link(L.scKeepFresh, { nav: true })] }] }),
    // o: { q {s, op, v}, otherwise }
    cond: (o) => sheet({ left: nb.x, title: L.kIf, right: nb.check, body: [
      { h: "" }, { g: [row.pick(L.kIf, L[{ Day: "subjDay" }[o.q.s]] || o.q.s), row.pick(L.ifCondition, L[o.q.op]), row.pick(L.ifValue, L[{ Weekend: "dayWeekend" }[o.q.v]] || o.q.v)] }, { ft: L.ifFoot },
      { h: "" }, { g: [row.toggle(L.ifAddOtherwise, o.otherwise)] },
      { h: "" }, { g: [row.link(L.ifRemove, { red: true })] }] }),
    // o: { key, focus }
    lookup: (o) => { const t = D.lookups[o.key]; return sheet({ left: nb.x, title: L.kLookup, right: nb.check, body: [
      { h: "" }, { g: [row.pick(L.lkBy, o.key)] },
      { html: `<div class="sh two"><span>${esc(say("lkWhen", o.key))}</span><span>${L.lkType}</span></div>` },
      { g: t.rows.map(([k, v], i) => `<div class="irow trow"><i class="minus">${sym("minus.circle.fill")}</i><span class="tk">${esc(k)}</span><span class="tv">${esc(v)}${o.focus === i ? caret : ""}</span></div>`).concat([`<div class="irow trow"><i class="minus"></i><span class="tk any">${L.lkElse}</span><span class="tv">${esc(t.other)}</span></div>`, row.link(L.lkAdd, { icon: "plus.circle.fill" })]) },
      { ft: esc(say("lkFoot", o.key)) }] }); },
    keepFresh: (o) => sheet({ left: nb.back, title: L.kfTitle, body: [
      { h: "" }, { g: [say("kf1", o.name), L.kf2, L.kf3].map((t, i) => `<div class="irow kstep"><b>${i + 1}</b><span class="grow">${esc(t)}</span></div>`) },
      { h: "" }, { g: [row.link(L.kfOpen)] }] }),
  };

  // ---- Mac editor window (drawn with the Mac windows' stylesheet, under .med) --------------------------------------
  // st: { cutling, sel, caret, sbOn }
  function macEditor(st) {
    const c = st.pieces ? { ...D.cutlings[st.cutling], pieces: st.pieces } : D.cutlings[st.cutling], n = c.pieces.reduce((a, p) => a + (p[0] === "t" ? p[1].length : 1), 0);
    const w = el("win editor"), base = tint(c);
    w.innerHTML = `<div class="lights"><i class="r"></i><i class="y"></i><i class="g"></i></div><div class="tbar"><div class="ttl">${L.editTitle}</div><div class="tgroup">${sym("arrow.uturn.backward", true)}${sym("arrow.uturn.forward", true, "off")}</div></div>
      <div class="ed"><div class="ident"><div class="btile" style="background:linear-gradient(color-mix(in srgb, ${base} ${S.win.tokens.tile.sheen}, white), ${base})">${sym(c.icon, true)}<span class="chev">${sym("chevron.down", true)}</span></div><div class="name">${esc(c.name)}</div></div>
      <div class="tcard focus"><div class="tbody">${editorHTML(c, { cls: "pill", sel: st.sel, caret: st.caret })}</div><div class="strip"><span class="sb ${st.sbOn ? "on" : ""}">${sym("curlybraces", true)}${L.addVariable}</span><span class="sb">${sym("doc.on.clipboard", true)}${L.paste}</span><span class="grow"></span><span class="count">${say("count", String(n), D.textLimit)}</span></div></div>
      <div class="scard opts"><div class="srow"><div class="rt"><div class="t">${L.suggestFor}</div></div><div class="rc"><span class="v">${L.none}</span><span class="popup"><span class="chev">${sym("chevron.up.chevron.down", true)}</span></span></div></div><div class="srow"><div class="rt"><div class="t">${L.autoDelete}</div></div><div class="rc"><div class="tog"></div></div></div></div></div>
      <div class="ebar"><div class="cb red">${L.deleteCutling}</div><span class="grow"></span><div class="cb">${L.cancel}</div><div class="cb tint">${L.save}</div></div>`;
    return w;
  }
  const done = `<span class="x"><div class="cb tint">${L.done}</div></span>`, pop = (html, w) => { const p = el("pv glass pop", html + '<div class="arrow"></div>'); p.style.width = w + "px"; return p; };
  const popup = (v) => `<div class="in">${esc(v)}<span class="grow"></span>${sym("chevron.up.chevron.down", true, "ud")}</div>`;
  const mac = {
    editor: macEditor,
    menu: (on) => { const m = el("menu glass pop"); m.innerHTML = `<div class="mhead">${L.varsHead}</div>` + [L.askEachTime, L.todaysDate, L.time, L.cursorPosition, L.clipboardText].map((t) => `<div class="mi">${t}</div>`).join("") + `<div class="msep"></div><div class="mhead">${L.varsHeadLogic}</div>` + [["r", L.kShortcut], ["if", L.kIf], ["lk", L.kLookup]].map(([k, t]) => `<div class="mi ${k === on ? "sel" : ""}">${t}</div>`).join("") + `<div class="msep"></div><div class="mi">${L.allVariables}</div>`; return m; },
    // o: { state "loading" | "list" | "card" | "denied", picked, input, fresh, latest [value, age] }
    shortcut: (o) => {
      let list;
      if (o.state === "loading") list = `<div class="pfield">${sym("magnifyingglass", true)}${L.scSearchPh}</div><div class="prow wait">${spin}${L.scLoading}</div>`;
      else if (o.state === "card") list = `<div class="pcard"><b>${L.scNextTitle}</b><span>${L.scNextBody}</span><div class="cb tint">${L.continue}</div></div>`;
      else if (o.state === "denied") list = `<div class="in">${mark("r")}${esc(o.picked)}</div><div class="pline">${sym("exclamationmark.triangle.fill", true)}<span>${L.needsShortcuts}</span><a>${L.openSystemSettings}</a></div>`;
      else list = `<div class="pfield">${sym("magnifyingglass", true)}${L.scSearchPh}</div>` + D.shortcutList.map((n) => `<div class="prow ${n === o.picked ? "sel" : ""}"><span class="rtile">${sym(MARK.r, true)}</span>${esc(n)}<span class="grow"></span>${n === o.picked ? sym("checkmark", true, "tick") : ""}</div>`).join("");
      const rest = o.state === "list" || o.state === "denied" ? `<div class="duo"><div class="lf"><label>${L.scInput}</label>${popup(o.input || L.scNone)}</div><div class="lf"><label>${L.scFresh}</label>${popup(o.fresh || L.fresh1h)}</div></div>${o.state === "list" ? `<div class="prun"><div class="cb">${sym("play.fill", true)}${L.scRunNow}</div>${o.latest ? `<span>${esc(o.latest[0])} · ${esc(o.latest[1])}</span>` : ""}</div>` : ""}<div class="foot">${L.scFreshFoot}</div>` : "";
      return pop(`<div class="pt">${L.kShortcut}${done}</div><div class="lf"><label>${L.scShortcut}</label>${list}</div>${rest}`, o.state === "denied" ? PT.popDenied : WT.pop.wVars);
    },
    cond: (o) => pop(`<div class="pt">${L.kIf}${done}</div><div class="trio">${popup(o.q.s)}${popup(L[o.q.op])}${popup(o.q.v)}</div><div class="ptog"><span>${L.ifAddOtherwise}</span><div class="tog ${o.otherwise ? "on" : ""}"></div></div><div class="foot">${L.ifFoot}</div>`, WT.pop.wVars),
    lookup: (o) => { const t = D.lookups[o.key]; return pop(`<div class="pt">${L.kLookup}${done}</div><div class="lf"><label>${L.lkBy}</label>${popup(o.key)}</div><div class="lf"><div class="ltab"><label>${esc(say("lkWhen", o.key))}</label><label>${L.lkType}</label>${t.rows.map(([k, v]) => `<div class="in">${esc(k)}</div><div class="in">${esc(v)}</div>`).join("")}<div class="in any">${L.lkElse}</div><div class="in">${esc(t.other)}</div></div><div class="add">${sym("plus.circle.fill")}${L.lkAdd}</div></div><div class="foot">${esc(say("lkFoot", o.key))}</div>`, PT.popWide); },
    // Settings: the row that says whether macOS lets Cutling run shortcuts.
    settings: (allowed) => { const w = el("win setfrag"); w.innerHTML = `<div class="lights"><i class="r"></i><i class="y"></i><i class="g"></i></div><div class="tbar"><div class="ttl">${L.setTitleWin}</div></div><div class="ed"><div class="scard"><div class="srow"><div class="rt"><div class="t">${L.setShortcuts}</div><div class="d">${L.setShortcutsBody}</div></div><div class="rc">${allowed ? `<span class="status ok">${sym("checkmark.circle.fill")}${L.allowed}</span>` : `<span class="status warn">${sym("exclamationmark.triangle.fill")}${L.notAllowed}</span><div class="pb">${L.openSystemSettings}</div>`}</div></div></div></div>`; return w; },
  };

  window.PROG = { say, MARK, mark, resolve, steps, typed, editorHTML, previewHTML, macList, macFill, keyboard, sheet, row, nb, fillForm, fillSheet, appGrid, textPage, forms, mac, tint };
})();
