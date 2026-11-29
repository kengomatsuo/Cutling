// Draws one picture per page from places.data.js, glyphs.js (ours) and sf.js + sym/ (Apple's).
// Every size and weight comes from window.PLACES; check.mjs fails if a glyph call here carries a number of its own.
// <body data-p="symbol | menubar | control | share | shortcuts | welcome">
const P = window.PLACES, G = window.GLYPHS, SF = window.SF;
const LV = P.menuBar.levels, HIER = { 0: LV[0], 1: LV[1], 2: LV[2], badge: 1 };
const WEIGHTS = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"];

/** One of ours at a point size: template units are hundredths of the point size. */
function ours(name, pt, { weight = "Regular", scale = "", color = "", hier = false, levels = null } = {}) {
  const g = G[`${name}@${weight}${scale ? "-" + scale : ""}`];
  if (!g) throw new Error(`no glyph ${name}@${weight}`);
  const k = pt / 100, m = Math.max(2, 150 / pt);      // m: clear units round the ink (at least 1.5 px), so no viewport or layer edge can shave the glyph, and picture-proof.swift can test the box's rim
  return `<svg class="g" width="${((g.w + 2 * m) * k).toFixed(2)}" height="${((g.h + 2 * m) * k).toFixed(2)}" viewBox="${-g.w / 2 - m} ${-g.h / 2 - m} ${g.w + 2 * m} ${g.h + 2 * m}" style="overflow:visible${color ? `;color:${color}` : ""}">${g.layers.map((l) => `<path fill="currentColor"${hier ? ` opacity="${levels ? (l.layer === "badge" ? 1 : levels[l.layer]) : HIER[l.layer]}"` : ""} d="${l.d}"/>`).join("")}</svg>`;
}
/** One of Apple's at a point size (tiles are rendered at 400 pt). */
function sf(name, pt, color = "currentColor") {
  const s = SF[name]; if (!s) throw new Error(`no Apple symbol tile ${name}`);
  return `<span class="sf" style="--m:url('sym/${name}.png');width:${(s[0] * pt / 400).toFixed(2)}px;height:${(s[1] * pt / 400).toFixed(2)}px;color:${color}"></span>`;
}
const any = (id, pt, o = {}) => id.startsWith("sf:") ? sf(id.slice(3), pt, o.color) : ours(id, pt, o);
const head = (title, lede) => `<h1>${title}</h1><p class="lede">${lede}</p>`;
const BA = { before: ["Before", "today"], after: ["After", "Cutling's symbol"] };
const colHead = (k, sub) => `<p class="tag${k === "after" ? " pick" : ""}">${BA[k][0]}</p><p class="sub">${sub}</p>`;
const table = (rows) => `<table class="meas"><tr><th>Neighbour</th><th>Ink, pt</th><th>Flat opacity levels in the pixels</th><th>So it renders</th></tr>${rows.map((r) => `<tr><td>${r.item}</td><td>${r.size}</td><td>${r.levels}</td><td>${r.style}</td></tr>`).join("")}</table>`;
const match = (s) => `<p class="match"><b>So Cutling's is:</b> ${s}.</p>`;

const pages = {
  menubar() {
    const M = P.menuBar, R = M.real;
    const A = M.afterImage, hier = M.mode === "hierarchical";
    const glyph = () => `<img class="g" src="${A.src}" width="${A.size[0]}" height="${A.size[1]}" style="display:block;opacity:${M.barLevel}">`;
    const strip = (k, z) => `<div class="realwrap${z === 1 ? " aud" : ""}" data-aud="real strip, ${k}" style="width:${R.width * z}px;height:${R.height * z}px"><div class="real" style="width:${R.width}px;height:${R.height}px;transform:scale(${z});background-image:url('${k === "before" ? R.before : R.clean}')">${k === "before" ? "" : `<span class="pin" style="left:${R.glyphCentre[0] - A.size[0] / 2}px;top:${R.glyphCentre[1] - A.size[1] / 2}px">${glyph()}</span>`}</div></div>`;
    let h = head("Mac menu bar: before and after", `The strips are this Mac's own menu bar (macOS 27.2.1), captured at 2 pixels per point and measured: the status items as they are, then the same capture with Cutling's icon replaced by AppKit's own hierarchical render of the new symbol. Under each strip is the same strip enlarged ${R.zoom} times.`);
    h += `<h2>Real: this Mac's menu bar</h2>${[["before", "Before", "Apple's doc.on.clipboard, third from the left: one opacity"], ["after", "After", `${M.after}, ${M.mode}, ${M.pointSize} pt: AppKit's render, levels ${M.levels.join(" / ")}`]].map(([k, t, sub]) => `<div style="margin-bottom:22px">${t ? `<p class="tag${k === "after" ? " pick" : ""}">${t}</p>` : ""}<p class="sub" style="margin:0 0 10px">${sub}</p>${strip(k, 1)}<div style="height:10px"></div>${strip(k, R.zoom)}</div>`).join("")}`;
    h += `<h2>What the neighbours measure</h2>${table(M.neighbours)}${match(M.match)}`;
    for (const [wall, name] of M.walls) {
      h += `<h2>${name}</h2>`;
      for (const k of ["before", "after"]) {
        const item = (id, z = 1) => any(id, M.pointSize * z, { weight: M.weight, hier: hier && !id.startsWith("sf:") });
        const bar = `<div class="wall ${wall}"><div class="mbar" style="height:${M.barHeight}px"><div class="l">${sf("applelogo", P.sheet.appleLogo)}${M.menus.map((m, i) => i ? `<span>${m}</span>` : `<b>${m}</b>`).join("")}</div><div class="r" style="gap:${M.itemGap}px">${M.left.map((i) => item(i)).join("")}<span class="me aud" data-aud="${wall} bar, ${k}">${item(M[k])}</span>${M.right.map((i) => item(i)).join("")}<span>${M.clock}</span></div></div><div class="desk"><i class="caret"></i></div></div>`;
        const zoom = `<div class="zoomwrap wall ${wall}"><div class="zoom">${item(M.left[2], M.zoom)}${item(M[k], M.zoom)}${item(M.right[0], M.zoom)}</div></div>`;
        h += `<div class="mrow"><div class="lab"><b class="${k === "after" ? "pick" : ""}">${BA[k][0]}</b><span>${k === "before" ? "doc.on.clipboard" : `${M.after}, ${M.mode}`}</span></div>${bar}${zoom}</div>`;
      }
    }
    h += `<p class="note">In the drawn bars the other items are Apple's symbols standing in for system and third-party extras; the caret marks Cutling. The symbol is a template image: the bar colours it, as it colours Apple's.</p>`;
    document.body.innerHTML = h;
    for (const c of document.querySelectorAll(".caret")) { const bar = c.closest(".wall"), me = bar.querySelector(".me").getBoundingClientRect(), b = bar.getBoundingClientRect(); c.style.left = `${me.left + me.width / 2 - b.left}px`; }
  },

  control() {
    const C = P.controlCenter, T = P.sheet; const keys = ["before", "after"];
    const ctl = (id, extra = "") => `<div class="ctl ${extra}" style="width:${C.control}px;height:${C.control}px">${any(id, C.pointSize, { weight: C.weight })}</div>`;
    const cc = (k, theme) => `<div class="phone cc ${theme}"><div class="ccgrid">
      <div class="mod"><div class="mini">${sf("airplane", T.miniGlyph)}</div><div class="mini on">${sf("dot.radiowaves.left.and.right", T.miniGlyph)}</div><div class="mini on">${sf("wifi", T.miniGlyph)}</div><div class="mini">${sf("antenna.radiowaves.left.and.right", T.miniGlyph)}</div></div>
      <div class="mod play"><div class="t">Not Playing<span>iPhone</span></div><div class="b">${sf("backward.fill", T.playSmall)}${sf("play.fill", T.playBig)}${sf("forward.fill", T.playSmall)}</div></div>
      ${ctl("sf:flashlight.on.fill")}${ctl("sf:timer")}${ctl("sf:plus.forwardslash.minus")}${ctl("sf:camera.fill")}
      <div class="cclabel">Cutling's three controls (this label is not on the phone)</div>
      ${ctl(C[k], "ours aud")}${ctl(C.text)}${ctl(C.image)}<div></div>
    </div></div>`;
    const gal = (k, theme) => `<div class="phone gal ${theme}"><div class="hd"><img src="sym/appicon.png">Cutling</div><div class="rowc">${[C[k], C.text, C.image].map((id, i) => `<div class="it">${ctl(id, i ? "" : "aud")}${C.names[i]}</div>`).join("")}</div></div>`;
    let h = head("Control Center on iPhone: before and after", `Drawn, not captured: the pool simulator on iOS 27.2 did not take taps, so Control Center could not be opened there. ${C.control} pt circles, ${C.pointSize} pt symbols, 2 pixels per point.`);
    h += `<p class="lede" style="margin-top:-18px">${C.neighbours}</p>${match(C.match)}`;
    h += `<h2>Over a bright wallpaper</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k, k === "before" ? "doc.on.clipboard" : C.after)}${cc(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Over a dark wallpaper</h2><div class="cols">${keys.map((k) => `<div class="col">${cc(k, "dark")}</div>`).join("")}</div>`;
    h += `<h2>The controls gallery, light and dark</h2><div class="cols">${keys.map((k) => `<div class="col">${gal(k, "light")}<div style="height:14px"></div>${gal(k, "dark")}</div>`).join("")}</div>`;
    document.body.innerHTML = h;
  },

  share() {
    const S = P.shareSheet, R = S.real; const keys = ["before", "after"];
    const app = (name, bg, glyph) => `<div class="app"><div class="ic" style="background:${bg}">${sf(glyph, S.appGlyph, "#fff")}</div>${name}</div>`;
    const sheet = (k, theme) => `<div class="phone sheet ${theme}">
      <div class="top"><div class="fav">${sf("safari", S.favGlyph)}</div><div class="tt">Matcha latte recipe<span>example.com</span></div><div class="x">${sf("xmark", S.closeGlyph)}</div></div>
      <div class="apps">${app("AirDrop", "linear-gradient(#3aa0ff,#0a6cff)", "dot.radiowaves.left.and.right")}${app("Messages", "linear-gradient(#5df777,#0cbd2a)", "message.fill")}${app("Mail", "linear-gradient(#1e9bff,#1a6dff)", "envelope.fill")}<div class="app ours"><img class="ic" src="sym/appicon.png">${S.actionName}</div>${app("Notes", "linear-gradient(#ffe36b,#ffc400)", "note.text")}</div>
      <div class="card">${S.actions.map(([name, g]) => `<div class="act" style="height:${S.rowHeight}px"><span>${name}</span><span class="gl${g ? "" : " aud"}">${g ? sf(g.slice(3), S.pointSize) : any(S[k], k === "before" ? S.pointSize : S.afterPointSize, { weight: S.weight })}</span></div>`).join("")}</div>
    </div>`;
    let h = head("Share sheet on iPhone: before and after", `Cutling appears twice. In the row of apps it already wears the app icon. In the list of actions its glyph today is Apple's filled clipboard among outlines; after, it is an outline like the rest. The sheets are drawn (the pool simulator did not take taps, so the real sheet could not be opened); the strip under them is real.`);
    h += `<h2>Light</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k, k === "before" ? "doc.on.clipboard.fill: the one filled glyph in the list" : `${S.after}, ${S.weight}`)}${sheet(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Dark</h2><div class="cols">${keys.map((k) => `<div class="col">${sheet(k, "dark")}</div>`).join("")}</div>`;
    h += `<h2>Real: iOS 27.2's own outline glyphs (Safari's toolbar, simulator), and what they measure</h2><div class="realwrap" style="width:${R.show}px;height:${R.height}px;border-radius:10px"><div class="real" style="width:${R.width}px;height:${R.height}px;background-image:url('${R.strip}');background-position:right top;margin-left:${R.show - R.width}px"></div></div>${table(S.neighbours)}${match(S.match)}`;
    document.body.innerHTML = h;
  },

  shortcuts() {
    const S = P.shortcuts;
    const panel = (next) => `<div class="phone sc light"><div class="nav">${sf("chevron.left", S.backGlyph)} Shortcuts</div><div class="hd"><img src="sym/appicon.png">Cutling</div><div class="tiles">${S.tiles.map(([name, g]) => { const ng = next && S.after[name]; return `<div class="tile${ng ? " chg aud" : ""}">${sf(ng || g, S.pointSize, "#fff")}<span>${name}</span></div>`; }).join("")}</div></div>`;
    let h = head("Shortcuts: before and after", `Apple accepts only its own symbols on these tiles (<code>systemImageName</code>, AppIntents.swiftinterface lines 123 to 129, iOS 27.2 SDK), so Cutling's symbol cannot appear here. One tile changes: Open Cutling takes Apple's open-app arrow in place of scissors. Drawn, 2 pixels per point.`);
    h += `<div class="cols"><div class="col">${colHead("before", "scissors stands for Cutling on the last tile")}${panel(false)}</div><div class="col">${colHead("after", "arrow.up.forward.app (ringed)")}${panel(true)}</div></div>`;
    document.body.innerHTML = h;
  },

  welcome() {
    const W = P.welcome; const keys = ["before", "after"];
    const mark = (s) => s.replace("<mark>", `<span class="chgtext">`).replace("</mark>", "</span>");
    const win = (k, theme) => `<div class="win ${theme}" style="width:${W.window[0]}px;height:${W.window[1]}px"><div class="lights"><i></i><i></i><i></i></div>
      <div class="mock">${sf("applelogo", W.barGlyph)}<b>App</b><span>File</span><span>Edit</span><span class="sp"></span><span class="hl aud">${any(W[k], W.pointSize, { weight: W.weight, hier: k === "after" && W.mode === "hierarchical" })}</span>${sf("wifi", W.barGlyph)}${sf("battery.75percent", W.barGlyph)}${sf("switch.2", W.barGlyph)}<span>12:34</span></div>
      <div class="arrow">${sf("arrow.up@semibold", W.arrow)}</div><h3>${W.title}</h3><p>${mark(W.body[k])}</p>
      <div class="foot"><span class="btn">Back</span><span class="dots"><i></i><i class="on"></i><i></i><i></i><i></i></span><span class="btn pri">Continue</span></div></div>
      <div class="hint ${theme}"><span class="a">${sf("arrow.up@semibold", W.hintArrow)}</span><div><b>${W.hintTitle}</b><span class="t">${mark(W.hint[k])}</span></div><span class="x">${sf("xmark.circle.fill", W.hintClose)}</span></div>`;
    let h = head("Mac welcome window and menu bar hint: before and after", `Step two of the welcome window draws a small menu bar with Cutling's icon ringed (WelcomeWindow.swift:213) and the first-launch hint points at the real one (MenuBarHintWindow.swift:214). Drawn from the code's own sizes, 2 pixels per point; changed words are tinted.`);
    h += `<p class="lede" style="margin-top:-18px">${W.neighbours}</p>${match(W.match)}`;
    h += `<h2>Light</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k, k === "before" ? "doc.on.clipboard" : `${W.after}, ${W.mode}, ${W.pointSize} pt ${W.weight}`)}${win(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Dark</h2><div class="cols">${keys.map((k) => `<div class="col">${win(k, "dark")}</div>`).join("")}</div>`;
    document.body.innerHTML = h;
  },

  symbol() {
    const T = P.sheet;
    const it = (svg, cap) => `<div class="it">${svg}${cap}</div>`;
    let h = head("Cutling's symbol", `It is the app icon's fan: long tags hung on one pin, the front one leaning 50 degrees and solid, the others swinging out behind it and paler, layer by layer, as in the icon. Three tags stand for the icon's four so each shows its own rounded end at 13 pt. Stroke, gap and plus badge are Apple's own, measured from SF Pro's symbols on this Mac.`);
    h += `<div class="panel"><div class="big aud" data-aud="hero">${it(`<img src="sym/appicon.png" width="${T.icon}" height="${T.icon}" style="border-radius:${T.icon * 0.225}px">`, "the app icon")}${it(ours("cutling.fill", T.hero, { hier: true }), `<b>cutling.fill</b>, hierarchical (${LV.join(" / ")})<br>menu bar, welcome window`)}${it(ours("cutling", T.hero), "<b>cutling</b>, one colour<br>share sheet action")}${it(ours("cutling.badge.plus", T.hero), "<b>cutling.badge.plus</b>, one colour<br>Add from Clipboard control")}${it(ours("cutling.fill", T.hero), "cutling.fill in one colour<br>where a surface allows no layers")}</div></div>`;
    h += `<h2>At a glance beside the app icon</h2><div class="panel"><div class="sizes aud" data-aud="beside the app icon" style="align-items:center">${T.glance.map((px) => it(`<span style="display:inline-flex;gap:${px / 6 + 4}px;align-items:center"><img src="sym/appicon.png" width="${px}" height="${px}">${ours("cutling.fill", px * T.glanceScale, { hier: true })}${ours("cutling", px * T.glanceScale, { weight: "Medium" })}</span>`, `${px} pt`)).join("")}</div></div>`;
    for (const n of ["cutling", "cutling.badge.plus", "cutling.fill", "cutling.fill.badge.plus"]) {
      h += `<h2>${n}: nine weights, medium scale</h2><div class="panel"><div class="wrow">${WEIGHTS.map((w) => it(ours(n, T.weights, { weight: w }), w)).join("")}</div><div class="wrow aud" data-aud="${n}, small sizes" style="margin-bottom:0">${WEIGHTS.map((w) => it(`<span style="display:inline-flex;gap:8px;align-items:center">${T.small.map((pt) => ours(n, pt, { weight: w })).join("")}</span>`, T.small.join(" · ") + " pt")).join("")}</div></div>`;
    }
    h += `<h2>Three scales (Regular), and on dark</h2><div class="panel"><div class="sizes">${["cutling", "cutling.badge.plus", "cutling.fill"].map((n) => ["S", "", "L"].map((s) => it(ours(n, T.scales, { scale: s }), s || "M")).join("")).join("")}</div></div><div style="height:16px"></div><div class="panel dk"><div class="sizes aud" data-aud="on dark">${T.dark.map((pt) => it(ours("cutling.fill", pt, { hier: true }), pt + " pt")).join("")}${T.dark.map((pt) => it(ours("cutling", pt, { weight: "Medium" }), pt + " pt")).join("")}${T.dark.slice(1).map((pt) => it(ours("cutling.badge.plus", pt, { weight: "Medium" }), pt + " pt")).join("")}</div></div>`;
    h += `<p class="note">A back tag keeps its counter where the counter stays open; where the stroke would close it, the tag is drawn solid (the heavy weights). Every drawing here is the template's own path data; Xcode's asset compiler accepts all four and AppKit draws them at every weight and scale (src/check.mjs).</p>`;
    document.body.innerHTML = h;
  },
};
pages[document.body.dataset.p]();
