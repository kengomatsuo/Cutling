// Draws one picture per page from places.data.js, glyphs.js (ours) and sf.js + sym/ (Apple's), and from what was
// measured: bar.data.js (this Mac's real menu bar), win.data.js (the real welcome window and hint), match.data.js
// (the compiled symbol against Apple's own). Every size and weight comes from those files; check.mjs fails if a
// glyph call here carries a number of its own.
// <body data-p="symbol | menubar | control | share | shortcuts | welcome">
const P = window.PLACES, G = window.GLYPHS, SF = window.SF, BAR = window.BAR, WIN = window.WIN, MATCH = window.MATCH;
const LV = P.menuBar.levels, HIER = { 0: LV[0], 1: LV[1], 2: LV[2], badge: 1 };
const WEIGHTS = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"];

/** One of ours at a point size: template units are hundredths of the point size. */
function ours(name, pt, { weight = "Regular", scale = "", color = "", hier = false, levels = null } = {}) {
  const shipped = name.startsWith("shipped:"); if (shipped) name = name.slice(8);                 // the symbol the app ships today (glyphs.shipped.js)
  const g = (shipped ? window.GLYPHS_SHIPPED : G)[`${name}@${weight}${scale ? "-" + scale : ""}`];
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
const snap = (v) => Math.round(v * 2) / 2;                                   // whole pixels of a 2 px per point picture
/** A marker over a glyph inside a capture: nothing is drawn, but the picture checks (picture-proof.swift, the crop sheets) take its box as the glyph's. */
const mark = ([x, y, w, h]) => `<svg class="g" style="position:absolute;left:${snap(x)}px;top:${snap(y)}px" width="${snap(w)}" height="${snap(h)}" viewBox="-10 -10 20 20"><rect x="-1" y="-1" width="2" height="2" fill="none"/></svg>`;
/** A capture at its own pixels (2 per point), or enlarged by whole pixels; `box` marks Cutling's glyph in it. */
const shot = (f, z = 1, box = null, aud = "") => `<div class="shot${aud ? " aud" : ""}"${aud ? ` data-aud="${aud}"` : ""} style="width:${f.width * z}px;height:${f.height * z}px"><img src="${f.file}" style="width:${f.width * z}px;height:${f.height * z}px">${box && z === 1 ? mark(box) : ""}</div>`;
/** Part of a capture: `crop` is [x, y, w, h] in the capture's points. */
const part = (file, size, crop, z = 1, box = null, aud = "") => { const [x, y, w, h] = crop.map(snap); return `<div class="shot${aud ? " aud" : ""}"${aud ? ` data-aud="${aud}"` : ""} style="width:${w * z}px;height:${h * z}px"><img src="${file}" style="width:${size[0] * z}px;height:${size[1] * z}px;margin-left:${-x * z}px;margin-top:${-y * z}px">${box && z === 1 ? mark([box[0] - x, box[1] - y, box[2], box[3]]) : ""}</div>`; };
const n2 = (v) => v.toFixed(2), pct = (o, a) => { const t = ((o / a - 1) * 100).toFixed(1); return `${(t === "-0.0" ? "0.0" : t).replace("-", "−")} %`; };

const pages = {
  menubar() {
    const M = P.menuBar, S = BAR.strips, N = BAR.cutling.new, T = BAR.neighbours.find((g) => g.kind === "today"), sys = BAR.system;
    const around = (g, c) => c && [c[0] - g.box[0] / 2 - 2, g.top - 2, g.box[0] + 4, g.bottom - g.top + 4];      // the glyph's ink with 2 pt of bar round it
    const rows = [
      ["today", "Today", `The capture as it is. Cutling's item is the shipped <code>cutling.fill</code> at ${M.todayPointSize} pt ${M.weight}, hierarchical in three levels${BAR.todayIs && BAR.todayIs.itemsInTheBar > 1 ? ` (a test run had a second Cutling in the bar at that moment; the strip keeps one)` : ""}.`, S["bar-today"], around(T, BAR.marks.today)],
      ["after", "After", `The new <code>${M.after}</code> at ${M.pointSize} pt ${M.weight}, ${M.mode}: the pixels of the live status item in the last strip, set where today's item is. Its image is a point wider, so the items to its left sit a point further left.`, S["bar-after"], around(N, BAR.marks.after)],
      ["after13", `If the code stays at ${M.todayPointSize} pt`, `The new symbol at the size <code>MenuBarPopover.swift</code> sets today: a point smaller, and so lighter, than the bar draws its own symbol.`, S["bar-after13"], BAR.cutling.new13 && around(BAR.cutling.new13, BAR.marks.after13)],
      ["live", "Live, unaltered", `The same bar two seconds later with the new symbol in it as a real status item (AppKit's own status bar button, the image and configuration the app uses). A new item always enters at the left${BAR.liveToday ? "; today's item is still in the bar" : "; no Cutling was running at that moment, so today's item is not in it"}.`, S["bar-live"], around(N, BAR.marks.live)],
    ].filter((r) => r[3]);
    let h = head("Mac menu bar: today and after", `This Mac's own menu bar, macOS ${BAR.os}, captured ${BAR.when} at ${BAR.pixelsPerPoint} pixels per point. Each strip is shown enlarged ${M.zoom} times without smoothing, then at its own pixels. The bar draws its Control Centre glyph at ${sys.pointSize} pt ${sys.weight}: it is Apple's <code>${sys.symbol}</code> at that size, pixel for pixel (mean difference ${sys.meanDifference}). A status item whose symbol carries no size is drawn at ${sys.defaultPointSize} pt, which is what Cutling's has been.`);
    h += `<h2>Real: this Mac's menu bar, enlarged ${M.zoom} times</h2><div class="pair">${rows.map(([k, t, sub, f]) => `<div class="lab"><b class="${k === "after" ? "pick" : ""}">${t}</b><span>${sub}</span></div>${shot(f, M.zoom, null, `real bar enlarged, ${k}`)}`).join("")}</div>`;
    h += `<h2>The same strips at their own pixels (${BAR.pixelsPerPoint} per point)</h2><div class="cols" style="flex-wrap:wrap">${rows.map(([k, t, , f, box]) => `<div class="col"><p class="tag${k === "after" ? " pick" : ""}">${t}</p>${shot(f, 1, box, `real bar, ${k}`)}</div>`).join("")}</div>`;
    h += `<h2>On a light bar and on a dark bar</h2><p class="sub" style="margin:-6px 0 14px;max-width:980px">This Mac's bar takes its tint from the wallpaper, and its two plain appearances were not captured. These are the same two strips with every glyph's measured ink redrawn on a flat light ground and a flat dark one, enlarged ${M.groundZoom} times.</p>`;
    h += `<div class="pair">${["light", "dark"].map((g) => [["today", "Today"], ["after", "After"]].map(([k, t]) => `<div class="lab"><b class="${k === "after" ? "pick" : ""}">${t}, ${g} bar</b></div>${shot(S[`bar-${k}-${g}`], M.groundZoom, null, `${g} bar, ${k}`)}`).join("")).join("")}</div>`;
    const lv = (g) => g.levels.length > 3 ? "a soft gradient" : g.levels.map((l) => n2(l[0])).join(" / ");
    const tr = (g, cls = "") => `<tr${cls ? ` class="${cls}"` : ""}><td>${g.name}</td><td>${n2(g.box[0])} × ${n2(g.box[1])}</td><td>${g.primary[0] === g.box[0] && g.primary[1] === g.box[1] ? "the same" : `${n2(g.primary[0])} × ${n2(g.primary[1])}`}</td><td>${g.mass.toFixed(0)}</td><td>${lv(g)}${g.kind === "today" && g.levels.length < 3 ? "; its palest layer (0.30) leaves no flat pixel at this size" : ""}</td><td>${n2(g.top)} to ${n2(g.bottom)}</td></tr>`;
    h += `<h2>What each glyph measures in the capture</h2><table class="meas"><tr><th>Glyph</th><th>Ink, pt</th><th>Full-level ink alone, pt</th><th>Mass, pt² of full ink</th><th>Flat levels, of its full level</th><th>Top and bottom, pt from the bar's top</th></tr>${BAR.neighbours.map((g) => tr(g)).join("")}${tr(N, "ours")}${BAR.cutling.new13 ? tr(BAR.cutling.new13) : ""}${BAR.cutling.ruler ? tr(BAR.cutling.ruler) : ""}</table>`;
    h += `<p class="note">Ink: edges where coverage crosses half of the layer that ends there. Mass: the sum of coverage, so a layer at half level counts half. The bar is ${BAR.barHeight} pt tall; its glyphs' full level in this capture is ${n2(N.full)} of pure ink. The last row is Apple's own tag put in the bar as a status item at the bar's size, for scale.</p>`;
    // the new glyph against the matching Apple neighbour
    const R = MATCH.rows.find((r) => r.weight === M.weight && r.scale === "M"), k = M.pointSize / 100, inp = BAR.neighbours.find((g) => g.name.startsWith("Input source")), tagR = BAR.cutling.ruler, cc = BAR.neighbours.find((g) => g.name.startsWith("Control Centre"));
    const u = (v) => `${n2(v)} units, ${n2(v * k)} pt`;
    const cmp = [
      ["Size and weight it is drawn at", `${M.pointSize} pt ${M.weight}`, `Control Centre: Apple's ${sys.symbol} at ${sys.pointSize} pt ${sys.weight}, pixel for pixel`, "the same"],
      ["Ink height in the bar", `${n2(N.box[1])} pt`, `Input source frame, ${n2(inp.box[1])} pt`, `${n2(Math.abs(N.box[1] - inp.box[1]))} pt`],
      ["Ink width in the bar", `${n2(N.box[0])} pt`, `Apple's tag.fill at the bar's size, ${n2(tagR.box[0])} pt`, `${n2(Math.abs(N.box[0] - tagR.box[0]))} pt`],
      ["Ink-box diagonal in the bar", `${n2(Math.hypot(...N.box))} pt`, `Apple's tag.fill, ${n2(Math.hypot(...tagR.box))} pt`, pct(Math.hypot(...N.box), Math.hypot(...tagR.box))],
      ["Stroke (the outline's)", u(R.ours.stroke), `rectangle.portrait, ${n2(R.apple.stroke)}`, pct(R.ours.stroke, R.apple.stroke)],
      ["Gap between two layers", u(R.ours.gap), `rectangle.portrait.on.rectangle.portrait.angled.fill, ${n2(R.apple.gap)}`, pct(R.ours.gap, R.apple.gap)],
      ["Corner radius", u(R.ours.corner), `rectangle.portrait.fill, ${n2(R.apple.corner)}`, pct(R.ours.corner, R.apple.corner)],
      ["Corner radius over stroke", R.ours.cornerPerStroke.toFixed(3), `rectangle.portrait, ${R.apple.cornerPerStroke.toFixed(3)}`, pct(R.ours.cornerPerStroke, R.apple.cornerPerStroke)],
      ["Pin hole", u(R.ours.pin), `tag.fill, ${n2(R.apple.pin)}`, pct(R.ours.pin, R.apple.pin)],
      ["Layer opacities", `${MATCH.levels.ours.map((v) => v.toFixed(3)).join(" / ")} (in the bar ${lv(N)} of its full level)`, `person.3.fill, ${MATCH.levels.apple.map((v) => v.toFixed(3)).join(" / ")}; the bar's battery has two levels`, "the same"],
      ["Mass in the bar", `${N.mass.toFixed(0)} pt²`, `Control Centre ${cc.mass.toFixed(0)}, Apple's tag.fill ${tagR.mass.toFixed(0)}`, "between them"],
    ];
    h += `<h2>The new glyph against the matching Apple neighbour (${M.weight})</h2><table class="meas"><tr><th>Measured</th><th>Cutling's</th><th>Apple's</th><th>Difference</th></tr>${cmp.map((r) => `<tr>${r.map((c) => `<td>${c}</td>`).join("")}</tr>`).join("")}</table>${match(M.match)}`;
    h += `<p class="note">Units are hundredths of the point size, measured through AppKit at 600 pt and this Mac's 2 pixels per point from the compiled symbol and from Apple's (match.mjs). The symbol is a template image: the bar colours it, as it colours Apple's.</p>`;
    document.body.innerHTML = h;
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
    let h = head("Control Center on iPhone: today and after", `Drawn, not captured: the simulator's Control Center and controls gallery came up empty, so there is no real picture of the control. ${C.control} pt circles, ${C.pointSize} pt ${C.weight} symbols, 2 pixels per point; the system sets the real size and weight.`);
    h += `<p class="lede" style="margin-top:-18px">${C.neighbours}</p>${match(C.match)}`;
    h += `<h2>Over a bright wallpaper</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k, k === "before" ? `today's ${C.after}: half-circle tag ends` : `${C.after}: Apple's card corner`)}${cc(k, "light")}</div>`).join("")}</div>`;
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
      <div class="card">${S.actions.map(([name, g]) => `<div class="act" style="height:${S.rowHeight}px"><span>${name}</span><span class="gl${g ? "" : " aud"}">${g ? sf(g.slice(3), S.pointSize) : any(S[k], S.afterPointSize, { weight: S.weight })}</span></div>`).join("")}</div>
    </div>`;
    let h = head("Share sheet on iPhone: today and after", `Cutling appears twice. In the row of apps it wears the app icon. In the list of actions its glyph is the outline fan, an outline among Apple's outlines: today's has half-circle tag ends, the new one Apple's card corner. The sheets are drawn (the real sheet could not be opened on the simulator); the strip under them is real.`);
    h += `<h2>Light</h2><div class="cols">${keys.map((k) => `<div class="col">${colHead(k, k === "before" ? `today's ${S.after}, ${S.weight}: half-circle tag ends` : `${S.after}, ${S.weight}: Apple's card corner`)}${sheet(k, "light")}</div>`).join("")}</div>`;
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
    const W = P.welcome, D = WIN, keys = ["before", "after"];
    const capt = (k, sub) => `<p class="tag${k === "after" ? " pick" : ""}">${BA[k][0]}</p><p class="sub">${sub}</p>`;
    let h = head("Mac welcome window and menu bar hint: today and after", `Real captures of the app as built today, 2 pixels per point, with AppKit's render of the new symbol set where today's is: centred as SwiftUI centres the image, in the colour the capture's own glyph has. The welcome row draws it at ${W.row.pointSize} pt ${W.row.weight} in a ${W.row.frame} pt frame, the hint at ${W.hint.pointSize} pt ${W.hint.weight} in a ${W.hint.tile} pt tile; both hierarchical.`);
    h += match(W.match);
    for (const t of ["light", "dark"]) { const w = D.welcome[t];
      h += `<h2>Welcome window, ${t}</h2><div class="cols">${keys.map((k) => `<div class="col">${capt(k, k === "before" ? "today's symbol" : `${W.after}, ${W.mode}, ${W.row.pointSize} pt ${W.row.weight}`)}${part(w[k], w.size, w.crop, 1, k === "after" ? w.image : null, `welcome ${t}, ${k}`)}</div>`).join("")}<div class="col">${capt("after", `beside Apple's command, enlarged ${W.zoom} times`)}${part(w.after, w.size, w.zoomCrop, W.zoom)}</div></div>`; }
    for (const t of ["light", "dark"]) { const x = D.hint[t];
      h += `<h2>Menu bar hint, ${t}</h2><div class="cols">${keys.map((k) => `<div class="col">${capt(k, k === "before" ? "today's symbol" : `${W.after}, ${W.mode}, ${W.hint.pointSize} pt ${W.hint.weight}`)}${part(x[k], x.size, [0, 0, x.size[0], x.size[1]], 1, k === "after" ? x.image : null, `hint ${t}, ${k}`)}</div>`).join("")}<div class="col">${capt("after", `the tile, enlarged ${W.zoom} times`)}${part(x.after, x.size, [x.tile[0] - 6, x.tile[1] - 6, x.tile[2] + 12, x.tile[3] + 12], W.zoom)}</div></div>`; }
    const w = D.welcome.light, x = D.hint.light, sz = (v) => `${n2(v[0])} × ${n2(v[1])}`;
    h += `<h2>What they measure (pixels of the captures; any ink over a quarter of full)</h2><table class="meas"><tr><th>Place</th><th>Glyph</th><th>Ink, pt</th><th>Clear room to its frame, pt (left, top, right, bottom)</th></tr>
      <tr class="ours"><td>Welcome row, ${W.row.pointSize} pt ${W.row.weight}</td><td>${W.after}, new</td><td>${sz([w.glyph[2], w.glyph[3]])}</td><td>${w.clear.join(", ")} in the ${W.row.frame} pt frame</td></tr>
      <tr><td></td><td>${W.after}, today</td><td>${sz(w.today)}</td><td></td></tr>
      ${w.neighbours.map((n) => `<tr><td></td><td>Apple's ${n.name} (the row below)</td><td>${sz(n.captured)}; AppKit draws ${sz(n.appKit)}</td><td></td></tr>`).join("")}
      <tr class="ours"><td>Hint tile, ${W.hint.pointSize} pt ${W.hint.weight}</td><td>${W.after}, new</td><td>${sz([x.glyph[2], x.glyph[3]])}</td><td>${x.clear.join(", ")} in the ${n2(x.tile[2])} pt tile</td></tr>
      <tr><td></td><td>${W.after}, today</td><td>${sz(x.today)}</td><td></td></tr></table>`;
    h += `<p class="note">The frame and the tile do not clip, and the glyph is clear of both. In each picture the glyph's own image box (AppKit's canvas for it) is checked for ink on its rim, which would mean a cut edge.</p>`;
    document.body.innerHTML = h;
  },

  symbol() {
    const T = P.sheet;
    const it = (svg, cap) => `<div class="it">${svg}${cap}</div>`;
    let h = head("Cutling's symbol", `It is the app icon's fan: long tags hung on one pin, the front one leaning 50 degrees and solid, two more swinging out behind it and paler, as in the icon. Each tag is a tag, not a pill: its corners are Apple's card corner. Stroke, gap, corner, pin and plus badge are Apple's own, and the whole is the size of Apple's tag at every weight, measured through AppKit on this Mac.`);
    h += `<div class="panel"><div class="big aud" data-aud="hero">${it(`<img src="sym/appicon.png" width="${T.icon}" height="${T.icon}" style="border-radius:${T.icon * 0.225}px">`, "the app icon")}${it(ours("cutling.fill", T.hero, { hier: true }), `<b>cutling.fill</b>, hierarchical (${[...new Set(LV)].join(" / ")})<br>menu bar, welcome window, hint`)}${it(ours("cutling", T.hero), "<b>cutling</b>, one colour<br>share sheet action")}${it(ours("cutling.badge.plus", T.hero), "<b>cutling.badge.plus</b>, one colour<br>Add from Clipboard control")}${it(ours("cutling.fill", T.hero), "cutling.fill in one colour<br>where a surface allows no layers")}</div></div>`;
    h += `<h2>At a glance beside the app icon</h2><div class="panel"><div class="sizes aud" data-aud="beside the app icon" style="align-items:center">${T.glance.map((px) => it(`<span style="display:inline-flex;gap:${px / 6 + 4}px;align-items:center"><img src="sym/appicon.png" width="${px}" height="${px}">${ours("cutling.fill", px * T.glanceScale, { hier: true })}${ours("cutling", px * T.glanceScale, { weight: "Medium" })}</span>`, `<div style="margin-top:8px">${px} pt</div>`)).join("")}</div></div>`;
    for (const n of ["cutling", "cutling.badge.plus", "cutling.fill", "cutling.fill.badge.plus"]) {
      h += `<h2>${n}: nine weights, medium scale</h2><div class="panel"><div class="wrow">${WEIGHTS.map((w) => it(ours(n, T.weights, { weight: w }), w)).join("")}</div><div class="wrow aud" data-aud="${n}, small sizes" style="margin-bottom:0">${WEIGHTS.map((w) => it(`<span style="display:inline-flex;gap:8px;align-items:center">${T.small.map((pt) => ours(n, pt, { weight: w })).join("")}</span>`, T.small.join(" · ") + " pt")).join("")}</div></div>`;
    }
    h += `<h2>Three scales (Regular), and on dark</h2><div class="panel"><div class="sizes">${["cutling", "cutling.badge.plus", "cutling.fill"].map((n) => ["S", "", "L"].map((s) => it(ours(n, T.scales, { scale: s }), s || "M")).join("")).join("")}</div></div><div style="height:16px"></div><div class="panel dk"><div class="sizes aud" data-aud="on dark">${T.dark.map((pt) => it(ours("cutling.fill", pt, { hier: true }), pt + " pt")).join("")}${T.dark.map((pt) => it(ours("cutling", pt, { weight: "Medium" }), pt + " pt")).join("")}${T.dark.slice(1).map((pt) => it(ours("cutling.badge.plus", pt, { weight: "Medium" }), pt + " pt")).join("")}</div></div>`;
    h += `<p class="note">A back tag keeps its counter where the counter stays open; where the stroke would close it, the tag is drawn solid (Medium and heavier). Every drawing here is the template's own path data; Xcode's asset compiler accepts all four and AppKit draws them at every weight and scale (src/check.mjs).</p>`;
    // the compiled symbol against Apple's own, weight by weight
    const cell = (r, k, d) => `<td>${r.ours[k].toFixed(d)}</td><td>${r.apple[k].toFixed(d)}</td>`, isBadge = ([k]) => k.startsWith("badge");
    const tbl = (keys, aud) => `<table class="meas aud" data-aud="${aud}"><tr><th rowspan="2">Weight</th>${keys.map(([, n]) => `<th colspan="2">${n}</th>`).join("")}</tr><tr>${keys.map(() => `<th>ours</th><th>Apple's</th>`).join("")}</tr>${MATCH.rows.filter((r) => r.scale === "M").map((r) => `<tr><td>${r.weight}</td>${keys.map(([k]) => cell(r, k, k === "cornerPerStroke" ? 3 : 2)).join("")}</tr>`).join("")}</table>`;
    h += `<h2>Measured through AppKit against Apple's own symbols, medium scale (units: hundredths of the point size)</h2>${tbl(MATCH.keys.filter((k) => !isBadge(k)), "against Apple")}`;
    h += `<p class="note">Apple's neighbour for each: stroke, rectangle.portrait; gap, the two cards of rectangle.portrait.on.rectangle.portrait.angled.fill; corner, rectangle.portrait.fill; pin, the hole of tag.fill and the dot of tag; diagonal, the ink box of tag.fill.</p>`;
    h += `<h2>The plus badge of cutling.badge.plus against Apple's photo.badge.plus, medium scale</h2>${tbl(MATCH.keys.filter(isBadge), "badge against Apple")}`;
    h += `<p class="note">Over all ${MATCH.rows.length} weights and scales the worst differences are ${MATCH.keys.map(([k, n]) => `${n} ${(MATCH.worst[k] * 100).toFixed(1)} %`).join(", ")}. Hierarchical levels: ${MATCH.levels.ours.map((v) => v.toFixed(3)).join(" / ")}, as AppKit draws Apple's person.3.fill (${MATCH.levels.apple.map((v) => v.toFixed(3)).join(" / ")}).</p>`;
    document.body.innerHTML = h;
  },
};
pages[document.body.dataset.p]();
