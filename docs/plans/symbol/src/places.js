// Draws one picture per page from places.data.js, glyphs.js (ours) and sf.js + sym/ (Apple's).
// <body data-p="menubar | control | share | shortcuts | welcome | symbol | directions">
const P = window.PLACES, G = window.GLYPHS, SF = window.SF;
const el = (html) => { const t = document.createElement("template"); t.innerHTML = html.trim(); return t.content.firstChild; };
const HIER = { 0: 1, 1: 0.5, 2: 0.26, badge: 1 };

/** One of ours at a point size: template units are hundredths of the point size. */
function ours(name, pt, { weight = "Regular", scale = "", color = "", hier = false } = {}) {
  const g = G[`${name}@${weight}${scale ? "-" + scale : ""}`];
  if (!g) throw new Error(`no glyph ${name}@${weight}`);
  const k = pt / 100, w = g.w * k, h = g.h * k;
  return `<svg class="g" width="${w.toFixed(2)}" height="${h.toFixed(2)}" viewBox="${-g.w / 2} ${-g.h / 2} ${g.w} ${g.h}"${color ? ` style="color:${color}"` : ""}>${g.layers.map((l) => `<path fill="currentColor"${hier ? ` opacity="${HIER[l.layer]}"` : ""} d="${l.d}"/>`).join("")}</svg>`;
}
/** One of Apple's at a point size (tiles are rendered at 400 pt). */
function sf(name, pt, color = "currentColor") {
  const s = SF[name]; if (!s) throw new Error(`no Apple symbol tile ${name}`);
  return `<span class="sf" style="--m:url('sym/${name}.png');width:${(s[0] * pt / 400).toFixed(2)}px;height:${(s[1] * pt / 400).toFixed(2)}px;color:${color}"></span>`;
}
const any = (id, pt, o = {}) => id.startsWith("sf:") ? sf(id.slice(3), pt, o.color) : ours(id, pt, o);
const head = (title, lede) => `<h1>${title}</h1><p class="lede">${lede}</p>`;
const colHead = (k) => { const o = P.options[k]; return `<p class="tag${o.pick ? " pick" : ""}">${o.label}${o.pick ? " (recommended)" : ""}</p><p class="sub">${o.sub}</p>`; };

const pages = {
  menubar() {
    const M = P.menuBar; let h = head("Mac menu bar", `Cutling's icon among other menu bar items at real size (${M.pointSize} pt symbols in a ${M.barHeight} pt bar; this picture is 2 pixels per point), then the same three items enlarged ${M.zoom} times. The small caret under each bar marks Cutling. The other items are Apple's symbols standing in for system and third-party extras.`);
    for (const [wall, name] of M.walls) {
      h += `<h2>${name}</h2>`;
      for (const r of M.rows) {
        const item = (id, z = 1) => any(id, M.pointSize * z, { weight: M.weight });
        const bar = `<div class="wall ${wall}"><div class="mbar"><div class="l">${sf("applelogo", 14)}${M.menus.map((m, i) => i ? `<span>${m}</span>` : `<b>${m}</b>`).join("")}</div><div class="r">${M.before.map((i) => item(i)).join("")}<span class="me">${item(r.glyph)}</span>${M.after.map((i) => item(i)).join("")}<span>${M.clock}</span></div></div><div class="desk"><i class="caret"></i></div></div>`;
        const zoom = `<div class="zoomwrap wall ${wall}"><div class="zoom">${item(M.before[2], M.zoom)}${item(r.glyph, M.zoom)}${item(M.after[0], M.zoom)}</div></div>`;
        h += `<div class="mrow"><div class="lab"><b class="${r.pick ? "pick" : ""}">${r.label}</b><span>${r.sub}</span></div>${bar}${zoom}</div>`;
      }
    }
    h += `<p class="note">A and B are template images: the bar colours them, as it colours Apple's. The filled fan keeps its two back tags at ${M.pointSize} pt because the gaps between tags are Apple's own gap for this weight (6.5 units, 0.85 pt).</p>`;
    document.body.innerHTML = h;
    for (const c of document.querySelectorAll(".caret")) { const bar = c.closest(".wall"), me = bar.querySelector(".me").getBoundingClientRect(), b = bar.getBoundingClientRect(); c.style.left = `${me.left + me.width / 2 - b.left}px`; }
  },

  control() {
    const C = P.controlCenter; const keys = ["today", "A", "B"];
    const ctl = (id, extra = "") => `<div class="ctl ${extra}">${any(id, C.pointSize, { weight: C.weight })}</div>`;
    const cc = (k, theme) => `<div class="phone cc ${theme}"><div class="ccgrid">
      <div class="mod"><div class="mini">${sf("airplane", 17)}</div><div class="mini on">${sf("dot.radiowaves.left.and.right", 17)}</div><div class="mini on">${sf("wifi", 17)}</div><div class="mini">${sf("antenna.radiowaves.left.and.right", 17)}</div></div>
      <div class="mod play"><div class="t">Not Playing<span>iPhone</span></div><div class="b">${sf("backward.fill", 18)}${sf("play.fill", 24)}${sf("forward.fill", 18)}</div></div>
      ${ctl("sf:flashlight.on.fill")}${ctl("sf:timer")}${ctl("sf:plus.forwardslash.minus")}${ctl("sf:camera.fill")}
      <div class="cclabel">Cutling's three controls</div>
      ${ctl(C.add[k], "ours")}${ctl(C.text)}${ctl(C.image)}<div></div>
    </div></div>`;
    const gal = (k, theme) => `<div class="phone gal ${theme}"><div class="hd"><img src="sym/appicon.png">Cutling</div><div class="rowc">${[C.add[k], C.text, C.image].map((id, i) => `<div class="it">${ctl(id)}${C.names[i]}</div>`).join("")}</div></div>`;
    let h = head("Control Center on iPhone", `Cutling's controls at real size (${C.control} pt circles, ${C.pointSize} pt symbols, 2 pixels per point). Today the first control, Add from Clipboard, is Apple's clipboard. In A and B it is Cutling's symbol with Apple's plus badge. New Text and New Image keep Apple's text and photo glyphs, which name a kind of thing and not Cutling.`);
    h += `<h2>Control Center over a bright wallpaper</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k)}${cc(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Control Center over a dark wallpaper</h2><div class="cols">${keys.map((k) => `<div class="col">${cc(k, "dark")}</div>`).join("")}</div>`;
    h += `<h2>The controls gallery, light and dark</h2><div class="cols">${keys.map((k) => `<div class="col">${gal(k, "light")}<div style="height:14px"></div>${gal(k, "dark")}</div>`).join("")}</div>`;
    h += `<p class="note">Control Center draws every control's symbol in one colour and picks the weight itself; the symbol ships in all nine weights so whichever it picks is drawn, not synthesised.</p>`;
    document.body.innerHTML = h;
  },

  share() {
    const S = P.shareSheet; const keys = ["today", "A", "B"];
    const app = (name, bg, glyph) => `<div class="app"><div class="ic" style="background:${bg}">${sf(glyph, 26, "#fff")}</div>${name}</div>`;
    const sheet = (k, theme) => `<div class="phone sheet ${theme}">
      <div class="top"><div class="fav">${sf("safari", 22)}</div><div class="tt">Matcha latte recipe<span>example.com</span></div><div class="x">${sf("xmark", 11)}</div></div>
      <div class="apps">${app("AirDrop", "linear-gradient(#3aa0ff,#0a6cff)", "dot.radiowaves.left.and.right")}${app("Messages", "linear-gradient(#5df777,#0cbd2a)", "message.fill")}${app("Mail", "linear-gradient(#1e9bff,#1a6dff)", "envelope.fill")}<div class="app ours"><img class="ic" src="sym/appicon.png">${S.actionName}</div>${app("Notes", "linear-gradient(#ffe36b,#ffc400)", "note.text")}</div>
      <div class="card">${S.actions.map(([name, g]) => `<div class="act"><span>${name}</span><span class="gl">${g ? sf(g.slice(3), S.pointSize) : any(S.glyph[k], k === "today" ? S.pointSize : S.oursPointSize, { weight: S.weight })}</span></div>`).join("")}</div>
    </div>`;
    let h = head("Share sheet on iPhone", `Cutling appears twice. In the row of apps it is the share extension and already wears the app icon, so nothing changes there. In the list of actions it is the action extension, whose glyph today is Apple's filled clipboard (CutlingAction/Media.xcassets/AppIcon.appiconset/AppIcon.png). Real size, 2 pixels per point.`);
    h += `<h2>Light</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k)}${sheet(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Dark</h2><div class="cols">${keys.map((k) => `<div class="col">${sheet(k, "dark")}</div>`).join("")}</div>`;
    h += `<p class="note">Drawn from the share sheet's long-standing layout. iOS 26 draws action glyphs smaller for the same artwork (Apple Developer Forums thread 792583, unanswered), so the padding in the new icon is set on a device, against Copy's glyph.</p>`;
    document.body.innerHTML = h;
  },

  shortcuts() {
    const S = P.shortcuts;
    const panel = (next) => `<div class="phone sc light"><div class="nav">${sf("chevron.left", 17)} Shortcuts</div><div class="hd"><img src="sym/appicon.png">Cutling</div><div class="tiles">${S.tiles.map(([name, g]) => { const ng = next && S.proposed[name]; return `<div class="tile${ng ? " chg" : ""}">${sf(ng || g, S.pointSize, "#fff")}<span>${name}</span></div>`; }).join("")}</div></div>`;
    let h = head("Shortcuts", `Cutling's ten App Shortcuts as the Shortcuts app lists them. Apple accepts only its own symbols on these tiles: the initialiser takes a <code>systemImageName</code> and nothing else (AppIntents.swiftinterface, lines 123 to 129, iOS 27.2 SDK). So Cutling's symbol cannot appear here; the app icon in the header is what says Cutling.`);
    h += `<div class="cols"><div class="col"><p class="tag">Today</p><p class="sub">scissors stands for Cutling on the last tile</p>${panel(false)}</div><div class="col"><p class="tag pick">Proposed</p><p class="sub">Open Cutling takes Apple's open-app arrow (ringed)</p>${panel(true)}</div></div>`;
    h += `<p class="note">Add from Clipboard keeps Apple's clipboard here: on this tile it names the clipboard the action reads, under Cutling's own icon and name. Scissors was a picture standing for Cutling itself, and no Apple picture should; the arrow names the action instead.</p>`;
    document.body.innerHTML = h;
  },

  welcome() {
    const W = P.welcome; const keys = ["today", "A", "B"];
    const mark = (s) => s.replace("<mark>", `<span class="chgtext">`).replace("</mark>", "</span>");
    const win = (k, theme) => `<div class="win ${theme}"><div class="lights"><i></i><i></i><i></i></div>
      <div class="mock">${sf("applelogo", 12)}<b>App</b><span>File</span><span>Edit</span><span class="sp"></span><span class="hl">${any(W.glyph[k], W.pointSize, { weight: W.weight })}</span>${sf("wifi", 12)}${sf("battery.75percent", 12)}${sf("switch.2", 12)}<span>12:34</span></div>
      <div class="arrow">${sf("arrow.up@semibold", 36)}</div><h3>${W.title}</h3><p>${mark(k === "today" ? W.body.today : W.body.next)}</p>
      <div class="foot"><span class="btn">Back</span><span class="dots"><i></i><i class="on"></i><i></i><i></i><i></i></span><span class="btn pri">Continue</span></div></div>
      <div class="hint ${theme}"><span class="a">${sf("arrow.up@semibold", 24)}</span><div><b>${W.hintTitle}</b><span class="t">${mark(k === "today" ? W.hint.today : W.hint.next)}</span></div><span class="x">${sf("xmark.circle.fill", 16)}</span></div>`;
    let h = head("Mac welcome window and menu bar hint", `Step two of the welcome window draws a small menu bar with Cutling's icon ringed (Cutling/Mac/WelcomeWindow.swift:213), and the first-launch hint points up at the real one (MenuBarHintWindow.swift:214). Both must show the same glyph as the menu bar, and both sentences call it "the clipboard icon" today. Window ${W.window[0]} by ${W.window[1]} pt, 2 pixels per point; changed words are tinted.`);
    h += `<h2>Light</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k)}${win(k, "light")}</div>`).join("")}</div>`;
    h += `<h2>Dark</h2><div class="cols">${keys.map((k) => `<div class="col">${win(k, "dark")}</div>`).join("")}</div>`;
    h += `<p class="note">The Settings window has no symbol standing for Cutling: its Paste tab and its "Paste directly" and "Capture clipboard history" rows use the clipboard for pasting and for the clipboard, which stay Apple's.</p>`;
    document.body.innerHTML = h;
  },

  symbol() {
    const W = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"];
    const it = (svg, cap) => `<div class="it">${svg}${cap}</div>`;
    let h = head("Cutling's symbol", `A fan of tags on one pin: the app icon, drawn the way Apple draws a symbol. The front tag keeps the icon's 50 degree lean and its pin hole; three tags stand for the icon's four so each still shows at 13 pt. Stroke, gap between tags and the plus badge are Apple's own, measured from SF Pro's symbols on this Mac.`);
    h += `<div class="panel"><div class="big">${it(`<img src="sym/appicon.png" width="230" height="230" style="border-radius:52px">`, "the app icon")}${it(ours("cutling.fill", 230), "<b>cutling.fill</b><br>menu bar, share sheet, welcome")}${it(ours("cutling", 230), "<b>cutling</b><br>beside Apple's outline symbols")}${it(ours("cutling.fill.badge.plus", 230), "<b>cutling.fill.badge.plus</b><br>Add from Clipboard control")}${it(ours("cutling.fill", 230, { hier: true }), "cutling.fill, hierarchical<br>back tags step down as in the icon")}</div></div>`;
    for (const n of ["cutling", "cutling.fill", "cutling.fill.badge.plus"]) {
      h += `<h2>${n}: nine weights, medium scale, 64 pt</h2><div class="panel"><div class="wrow">${W.map((w) => it(ours(n, 64, { weight: w }), w)).join("")}</div><div class="wrow" style="margin-bottom:0">${W.map((w) => it(`<span style="display:inline-flex;gap:8px;align-items:center">${ours(n, 13, { weight: w })}${ours(n, 17, { weight: w })}${ours(n, 22, { weight: w })}</span>`, "13 · 17 · 22 pt")).join("")}</div></div>`;
    }
    h += `<h2>Three scales (Regular) and both grounds</h2><div class="panel"><div class="sizes">${["S", "", "L"].map((s) => it(ours("cutling", 64, { scale: s }), s || "M")).join("")}${["S", "", "L"].map((s) => it(ours("cutling.fill", 64, { scale: s }), s || "M")).join("")}${["S", "", "L"].map((s) => it(ours("cutling.fill.badge.plus", 64, { scale: s }), s || "M")).join("")}</div></div><div style="height:16px"></div><div class="panel dk"><div class="sizes">${[13, 17, 22, 28, 44, 64].map((pt) => it(ours("cutling.fill", pt), pt + " pt")).join("")}${[13, 17, 22, 28, 44, 64].map((pt) => it(ours("cutling", pt), pt + " pt")).join("")}${[17, 22, 28, 44].map((pt) => it(ours("cutling.fill.badge.plus", pt), pt + " pt")).join("")}</div></div>`;
    h += `<p class="note">Outline weights from Medium up draw the back tags solid, because their counters close at that stroke. Every drawing here is the template's own path data (docs/plans/symbol/templates); Xcode's asset compiler accepts all three and AppKit draws them at every weight and scale (docs/plans/symbol/src/check.mjs).</p>`;
    document.body.innerHTML = h;
  },

  directions() {
    const it = (svg, cap) => `<div class="it">${svg}${cap}</div>`;
    const small = (n) => `<span style="display:inline-flex;gap:10px;align-items:center;color:#000">${ours(n, 13)}${ours(n, 17)}${ours(n, 22)}</span>`;
    const card = (title, line, names, verdict) => `<div class="panel"><p class="tag" style="font:600 14px system-ui;margin:0 0 4px">${title}</p><p style="color:var(--mute);margin:0 0 18px;font-size:12px;min-height:34px">${line}</p><div class="big" style="gap:26px">${names.map((n) => it(ours(n, 120), small(n))).join("")}</div><p class="kv">${verdict}</p></div>`;
    let h = head("Directions", "Six ideas were drawn. Two hold up at menu bar size and are shown in every place: A and B. Four were set aside; they are here so the choice can be seen. Under each drawing: 13, 17 and 22 pt.");
    h += `<div class="two">${card(`<span class="pick">A · Fan (recommended)</span>`, "Many small cuttings kept on one pin, one in front ready to use. It is the app icon, so the Dock, the menu bar and the phone show one thing.", ["cutling.fill", "cutling"], "Strength: only Cutling has it. Risk: beside Apple's swatchpalette it is a cousin, told apart by the leaning front tag and its pin hole.")}${card("B · One tag", "A single cutling: the front tag of the icon, alone.", ["tag.fill", "tag"], "Strength: the plainest shape at 13 pt. Risk: reads as a price tag or label, and Apple's own tag symbol means that already.")}</div>`;
    h += `<h2>Set aside</h2><div class="two">${card("Sprout", "The name taken literally: a plant cutting whose leaves are tags.", ["sprout.fill", "sprout"], "Drawn three times. Tags are too wide at the stem to read as leaves; at 13 pt it is a paddle. It would also leave the app icon behind.")}${card("Ring", "Tags hanging from a visible ring, the middle one in front.", ["ring.fill"], "Reads as a backpack or a phone in a case.")}${card("C of tags", "Tags fanned three quarters round the pin to make a C.", ["cring.fill"], "Reads as a flower, a shutter or a loading spinner.")}${card("Cut tag", "One tag with a cut across it.", ["cut.fill"], "Reads as broken, or as an eraser or a pill.")}</div>`;
    h += `<h2>Apple's nearest symbols, for distance</h2><div class="panel"><div class="big" style="gap:34px">${["doc.on.clipboard", "swatchpalette.fill", "tag.fill", "rectangle.portrait.on.rectangle.portrait.angled.fill", "square.stack", "lanyardcard"].map((n) => it(sf(n, 120, "#000"), `${n}<br><span style="display:inline-flex;gap:10px;align-items:center;margin-top:6px">${sf(n, 13, "#000")}${sf(n, 17, "#000")}${sf(n, 22, "#000")}</span>`)).join("")}${it(ours("cutling.fill", 120), "cutling.fill<br>" + small("cutling.fill"))}</div></div>`;
    document.body.innerHTML = h;
  },
};
pages[document.body.dataset.p]();
