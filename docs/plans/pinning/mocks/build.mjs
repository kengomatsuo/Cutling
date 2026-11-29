// Draws the pinning mocks (ASG262) from spec.json onto the app's real captures and renders them.
//   bun build.mjs            write out/html/*.html, render out/png/*.png, label them, build the contact sheet
//   bun build.mjs --html     only write the HTML (open any page in Chrome to inspect it)
// Every size, colour, word and seed comes from spec.json. A page is laid out in points (1 CSS px = 1 pt) and saved
// at the capture's own pixel size, so a mock and the real screen beside it match pixel for pixel where they agree.
import { readFileSync, writeFileSync, mkdirSync, existsSync, copyFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { execFileSync } from "node:child_process";

const HERE = dirname(new URL(import.meta.url).pathname);
const S = JSON.parse(readFileSync(join(HERE, "spec.json"), "utf8"));
const OUT = join(HERE, "out");
const abs = (p) => resolve(HERE, p);

// ---------- primitives ----------

const pngSize = (file) => { const b = readFileSync(file); return [b.readUInt32BE(16), b.readUInt32BE(20)]; };
const symCache = {};
/** An SF Symbol at a point size: the PNG is drawn at 400 pt, so its box scales by pt / 400, as SwiftUI sizes the image. */
function sym(name, pt, color, style = "") {
  const file = join(HERE, "sym", `${name}.png`);
  if (!existsSync(file)) throw new Error(`symbol missing: ${name} (run swift symbols.swift sym ${name})`);
  const [w, h] = (symCache[name] ||= pngSize(file));
  return `<i class="sym" style="width:${(w * pt / 400).toFixed(2)}px;height:${(h * pt / 400).toFixed(2)}px;background:${color};-webkit-mask-image:url(${file});${style}"></i>`;
}
/** Apple's tracking for SF Pro at each text size (points), which Chrome does not apply on its own. */
const TRACK = {};   // Chrome already applies the system font's own tracking: measured, "Order update" drew 300 px wide with Apple's -0.43 added and 313 px in the app
const font = (pt, weight = 400, color = "#000", line) =>
  `font-size:${pt}px;font-weight:${weight};color:${color};letter-spacing:${TRACK[pt] ?? 0}px;line-height:${line ?? Math.round(pt * 1.25) + "px"};`;
const tint = (key, mac) => (mac ? S.macPalette : S.palette)[key] || S.ios.accent;
const esc = (t) => t.replace(/&/g, "&amp;").replace(/</g, "&lt;");

function previewHTML(parts, pillPt) {
  return parts.map(([kind, text]) => kind === "pill"
    ? `<span class="pill" style="font-size:${pillPt}px;background:${S.ios.pill.fill};color:${S.ios.pill.text};border-radius:${S.ios.pill.radius}px;padding:0 ${S.ios.pill.padX}px;height:${S.ios.pill.height}px;line-height:${S.ios.pill.height}px">${esc(text)}</span>`
    : kind === "b" ? `<b>${esc(text)}</b>` : esc(text)).join("");
}

function page(body, w, h, bg = "#fff") {
  return `<!doctype html><meta charset="utf-8"><style>
*{margin:0;padding:0;box-sizing:border-box}
html,body{width:${w}px;height:${h}px;overflow:hidden;background:${bg};font-family:-apple-system,system-ui,"SF Pro Text",sans-serif;-webkit-font-smoothing:antialiased}
.abs{position:absolute}
.sym{display:inline-block;-webkit-mask-size:100% 100%;-webkit-mask-repeat:no-repeat;flex:none}
.one{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.pill{display:inline-block;font-weight:500;vertical-align:baseline}
.ctr{display:flex;align-items:center;justify-content:center}
</style><body>${body}<script src="${join(HERE, "ready.js")}"></script>`;
}

// ---------- the app's card (CardView text card) ----------

function card(c, x, y, w, { mark = false, lifted = false } = {}) {
  const k = S.ios.card, p = k.padding;
  const ic = sym(c.icon, S.ios.icon.pt, tint(c.color));
  const more = `<div class="abs ctr" style="right:${p}px;top:${p}px;width:${S.ios.more.size}px;height:${S.ios.more.size}px;border-radius:50%;background:${S.ios.more.fill}">${sym("ellipsis", S.ios.more.glyphPt, "#000")}</div>`;
  const pin = mark ? `<div class="abs ctr" style="right:${p + S.ios.more.size + S.mark.gapBeforeMore}px;top:${p}px;height:${k.rowHeight}px">${sym(S.mark.glyph, S.mark.pt, S.mark.color)}</div>` : "";
  return `<div class="abs" style="left:${x}px;top:${y}px;width:${w}px;height:${k.height}px;background:${k.fill};border-radius:${k.radius}px;overflow:hidden">
  <div class="abs ctr" style="left:${p}px;top:${p}px;height:${k.rowHeight}px">${ic}</div>${pin}${more}
  <div class="abs one" style="left:${p}px;right:${p}px;top:${S.ios.name.y}px;${font(S.ios.name.pt, S.ios.name.weight, S.ios.name.color, S.ios.name.line + "px")}">${esc(c.name)}</div>
  <div class="abs one" style="left:${p}px;right:${p}px;top:${c.preview.some(([t]) => t === "pill") ? S.ios.preview.yWithPill : S.ios.preview.y}px;${font(S.ios.preview.pt, 400, S.ios.preview.color, S.ios.preview.line + "px")}">${previewHTML(c.preview, S.ios.pill.pt)}</div>
</div>`;
}

// ---------- grid layouts per direction ----------

const seed2 = S.seed2;
const byName = (list, names) => names.map((n) => list.find((c) => c.name === n));
const split = (list, names) => [list.filter((c) => names.includes(c.name)), list.filter((c) => !names.includes(c.name))];

function cardsBlock(list, top, { cols, width, left = S.ios.grid.padding, mark = () => false }) {
  const g = S.ios.grid, cw = (width - g.padding * 2 - g.spacing * (cols - 1)) / cols;
  let html = "";
  list.forEach((c, i) => {
    const r = Math.floor(i / cols), col = i % cols;
    html += card(c, left + col * (cw + g.spacing), top + r * (S.ios.card.height + g.spacing), cw, { mark: mark(c) });
  });
  const rows = Math.ceil(list.length / cols);
  return { html, bottom: top + rows * S.ios.card.height + Math.max(0, rows - 1) * g.spacing, cw };
}

function header(title, top, width, { chevron = null, count = null } = {}) {
  const h = S.header;
  const n = count == null ? "" : `<span style="margin-left:8px;${font(h.pt, 400, S.ios.preview.color, h.line + "px")}">${count}</span>`;
  const chev = chevron ? `<div class="abs ctr" style="left:${width - S.ios.grid.padding - h.chevron.centreFromCardRight - 20}px;width:40px;top:${top}px;height:${h.line}px">${sym(chevron, h.chevron.glyphPt, h.chevron.color === "accentText" ? S.ios.accentText : S.ios.accent)}</div>` : "";
  return `<div class="abs" style="left:${h.x}px;top:${top}px;${font(h.pt, h.weight, h.color, h.line + "px")}">${esc(title)}${n}</div>${chev}`;
}

function shelf(list, top, width, cols) {
  const s = S.shelf, inner = width - S.ios.grid.padding * 2, colW = inner / cols;
  let html = "";
  list.forEach((c, i) => {
    const r = Math.floor(i / cols), col = i % cols, cx = S.ios.grid.padding + colW * col + colW / 2, y = top + r * s.rowHeight;
    const color = tint(c.color);
    html += `<div class="abs ctr" style="left:${cx - s.circle / 2}px;top:${y}px;width:${s.circle}px;height:${s.circle}px;border-radius:50%;background:${color}${Math.round(s.tintAlpha * 255).toString(16).padStart(2, "0")}">${sym(c.icon, s.glyphPt, color)}</div>
<div class="abs one" style="left:${cx - colW / 2 + 4}px;width:${colW - 8}px;text-align:center;top:${y + s.circle + s.nameGap}px;${font(s.namePt, s.nameWeight, s.nameColor, "16px")}">${esc(c.name)}</div>`;
  });
  const rows = Math.ceil(list.length / cols);
  return { html, bottom: top + rows * s.rowHeight };
}

/** The grid's content for a direction, from `top` down. state: { pinned: [...names], folded } */
function gridContent(dir, list, state, top, width, cols) {
  const [pinned, rest] = split(list, state.pinned || []);
  const g = S.ios.grid, h = S.header;
  if (dir === "today" || pinned.length === 0) return cardsBlock(list, top, { cols, width }).html;
  if (dir === "A") {
    let html = header(S.copy.pinnedHeader, top, width, { chevron: state.folded ? "chevron.right" : "chevron.down", count: state.folded ? state.count : null });
    let y = top + h.line;
    if (!state.folded) { const b = cardsBlock(pinned, y + h.gapBelow, { cols, width }); html += b.html; y = b.bottom; }
    y += h.groupGap;
    html += header(S.copy.restHeader, y, width);
    return html + cardsBlock(rest, y + h.line + h.gapBelow, { cols, width }).html;
  }
  if (dir === "B") {
    const sh = shelf(pinned, top + S.shelf.top, width, cols === 2 ? S.shelf.columnsIphone : S.shelf.columnsIpad);
    return sh.html + cardsBlock(rest, sh.bottom + S.shelf.gapBelow, { cols, width }).html;
  }
  if (dir === "C") return cardsBlock([...pinned, ...rest], top, { cols, width, mark: (c) => pinned.includes(c) }).html;
  throw new Error(dir);
}

function searchPill() {
  const s = S.ios.search;
  return `<div class="abs" style="left:${s.x}px;top:${s.y}px;width:${s.w}px;height:${s.h}px;border-radius:${s.h / 2}px;background:${s.fill};backdrop-filter:blur(${s.blur}px) saturate(1.3);-webkit-backdrop-filter:blur(${s.blur}px) saturate(1.3);border:0.5px solid rgba(0,0,0,0.16);box-shadow:0 6px 18px rgba(0,0,0,0.07)">
  <div class="abs ctr" style="left:${s.glyphCentre - s.x - 15}px;width:30px;top:0;height:${s.h}px">${sym("magnifyingglass", s.glyphPt, "#000", "")}</div>
  <div class="abs" style="left:${s.textX - s.x}px;top:0;line-height:${s.h}px;${font(s.pt, 400, "#8A8A8E", s.h + "px")}">${s.placeholder}</div></div>`;
}

function iphoneGrid(dir, state) {
  const b = S.base.iphoneGrid, W = b.w / b.scale, H = b.h / b.scale;
  const body = `<img class="abs" src="${abs(b.file)}" style="left:0;top:0;width:${W}px;height:${H}px">
<div class="abs" style="left:0;top:${b.keepTop}px;width:${W}px;height:${H - b.keepTop}px;background:${S.ios.bg};overflow:hidden">
  <div class="abs" style="left:0;top:${-b.keepTop}px;width:${W}px;height:${H}px">${gridContent(dir, seed2, state, b.keepTop + S.ios.grid.padding, W, S.ios.grid.iphoneColumns)}</div></div>${searchPill()}`;
  return { html: page(body, W, H, S.ios.bg), w: b.w, h: b.h, scale: b.scale };
}

function ipadGrid(dir, state) {
  const b = S.base.ipadGrid, W = b.w / b.scale, H = b.h / b.scale;
  const list = S.seed1Pad.map((n) => typeof n === "string" ? S.seed1.find((c) => c.name === n) : n);
  const body = `<img class="abs" src="${abs(b.file)}" style="left:0;top:0;width:${W}px;height:${H}px">
<div class="abs" style="left:0;top:${b.keepTop}px;width:${W}px;height:${H - b.keepTop - 40}px;background:${b.bg};overflow:hidden">
  <div class="abs" style="left:0;top:${-b.keepTop}px;width:${W}px;height:${H}px">${gridContent(dir, list, state, b.keepTop + S.ios.grid.padding, W, S.ios.grid.ipadColumns)}</div></div>`;
  return { html: page(body, W, H, b.bg), w: b.w, h: b.h, scale: b.scale };
}

// ---------- long-press menu ----------

function menuItems(dir, state) {
  const c = S.copy;
  const top = [["doc.on.doc", "Copy"], ["square.and.arrow.up", "Share"]];
  const list = [];
  const pinRow = state.onPinned ? { icon: "pin.slash.fill", label: c.unpin } : { icon: "pin.fill", label: c.pin };
  if (dir === "A") top.push(state.onPinned ? ["pin.slash.fill", c.unpin] : ["pin.fill", c.pin]);
  if (dir === "B") list.push({ ...pinRow, sub: state.full ? c.shelfFull : c.shelfCount.replace("{n}", state.pinned.length + 1), disabled: !!state.full });
  if (dir === "C") list.push(pinRow);
  list.push({ icon: "pencil", label: "Edit" }, { icon: "plus.square.on.square", label: "Duplicate" }, { icon: "info.circle", label: "Get Info" }, "sep", { icon: "trash", label: "Delete", red: true });
  return { top, list };
}

function menu(dir, state, x, y) {
  const m = S.menu, { top, list } = menuItems(dir, state);
  const tw = m.width / top.length;
  let html = top.map(([icon, label], i) => `<div class="abs" style="left:${i * tw}px;width:${tw}px;top:0;height:${m.topRow}px">
    <div class="abs ctr" style="left:0;right:0;top:14px;height:24px">${sym(icon, m.iconPt, "#000")}</div>
    <div class="abs" style="left:0;right:0;top:44px;text-align:center;${font(m.topLabelPt, 400, "#000", "16px")}">${label}</div></div>`).join("");
  let yy = m.topRow;
  html += `<div class="abs" style="left:${m.sepInset}px;right:${m.sepInset}px;top:${yy}px;height:0.5px;background:${m.sep}"></div>`;
  yy += 6;
  for (const it of list) {
    if (it === "sep") { html += `<div class="abs" style="left:${m.sepInset}px;right:${m.sepInset}px;top:${yy + 5}px;height:0.5px;background:${m.sep}"></div>`; yy += 11; continue; }
    const color = it.disabled ? m.disabled : it.red ? m.red : "#000", hgt = it.sub ? m.rowWithSub : m.row;
    html += `<div class="abs" style="left:0;right:0;top:${yy}px;height:${hgt}px">
      <div class="abs ctr" style="left:${m.iconCentre - 15}px;width:30px;top:0;bottom:0">${sym(it.icon, m.iconPt, color)}</div>
      <div class="abs" style="left:${m.labelX}px;top:${it.sub ? 8 : 11}px;${font(m.labelPt, 400, color, "22px")}">${it.label}</div>
      ${it.sub ? `<div class="abs" style="left:${m.labelX}px;top:30px;${font(m.subPt, 400, it.disabled ? m.disabled : "#8A8A8E", "18px")}">${it.sub}</div>` : ""}</div>`;
    yy += hgt;
  }
  yy += 6;
  return `<div class="abs" style="left:${x}px;top:${y}px;width:${m.width}px;height:${yy}px;border-radius:${m.radius}px;background:${m.fill};box-shadow:0 12px 44px rgba(0,0,0,0.16),0 0 0 0.5px rgba(0,0,0,0.05);overflow:hidden">${html}</div>`;
}

function previewCard(c, x, y) {
  const m = S.menu.preview, text = c.preview.map(([, t]) => t).join("");
  return `<div class="abs" style="left:${x}px;top:${y}px;width:${m.width}px;padding:${m.padding}px;background:#fff;border-radius:${m.radius}px;box-shadow:0 10px 40px rgba(0,0,0,0.12)">
  <div style="display:flex;align-items:center;gap:8px;height:28px">${sym(c.icon, S.ios.icon.pt, tint(c.color))}<span style="${font(17, 600)}">${esc(c.name)}</span></div>
  <div style="margin-top:12px;${font(m.bodyPt, 400, "#000", m.bodyLine + "px")}">${esc(text)}</div></div>`;
}

function iphoneMenu(dir, state) {
  const b = S.base.iphoneGrid, W = b.w / b.scale, H = b.h / b.scale, m = S.menu;
  const grid = iphoneGrid(dir === "today" ? "today" : dir, state).html.match(/<body>([\s\S]*)<script/)[1];
  const target = seed2.find((c) => c.name === state.target);
  const px = (W - m.preview.width) / 2, py = state.previewTop;
  const body = `<div class="abs" style="left:0;top:0;width:${W}px;height:${H}px;filter:blur(${m.backdropBlur}px);transform:scale(1.04)">${grid}</div>
<div class="abs" style="left:0;top:0;width:${W}px;height:${H}px;background:${m.backdropWash}"></div>
${previewCard(target, px, py)}${menu(dir, state, px, py + state.previewHeight + 12)}`;
  return { html: page(body, W, H, S.ios.bg), w: b.w, h: b.h, scale: b.scale };
}

// ---------- keyboard ----------

function key(c, x, y, w) {
  const k = S.keyboard;
  return `<div class="abs" style="left:${x}px;top:${y}px;width:${w}px;height:${k.keyHeight}px;background:${k.key};border-radius:${k.radius}px;overflow:hidden;padding:${k.keyPadding}px">
  <div style="display:flex;align-items:center;gap:4px;height:17px">${sym(c.icon, k.iconPt, tint(c.color))}<span class="one" style="${font(k.titlePt, 600, "#000", "17px")}">${esc(c.name)}</span></div>
  <div style="margin-top:4px;max-height:30px;overflow:hidden;display:-webkit-box;-webkit-line-clamp:1;-webkit-box-orient:vertical;${font(k.bodyPt, 400, k.bodyColor, "15px")}">${previewHTML(c.preview, 11)}</div></div>`;
}

/** Sections as CutlingKeyGrid lays them out: an optional title row, keys, an optional hairline. */
function keySections(sections, top, W) {
  const k = S.keyboard, t = k.sectionTitle, cols = 2, kw = (W - k.padX * 2 - k.spacing) / cols;
  let y = top, html = "", first = true;
  const live = sections.filter((s) => s.cutlings.length);
  live.forEach((s, si) => {
    if (s.title) {
      html += `<div class="abs" style="left:${k.padX + t.padX}px;top:${y + t.padTop}px;${font(t.pt, t.weight, t.color, "14.3px")}">${s.title}</div>`;
      y += t.rowHeight;
    } else if (first) y += k.spacing;   // the first keys sit `spacing` below the grid's top, as the lone section does today
    s.cutlings.forEach((c, i) => { html += key(c, k.padX + (i % cols) * (kw + k.spacing), y + Math.floor(i / cols) * (k.keyHeight + k.spacing), kw); });
    const rows = Math.ceil(s.cutlings.length / cols);
    y += rows * k.keyHeight + (rows - 1) * k.spacing;
    if (s.divider && si < live.length - 1) {
      const cell = k.divider.height + k.spacing * 2;
      html += `<div class="abs" style="left:${k.padX + k.divider.inset}px;right:${k.padX + k.divider.inset}px;top:${y + (cell - k.divider.height) / 2}px;height:${k.divider.height}px;background:${k.divider.color}"></div>`;
      y += cell;
    } else if (si < live.length - 1) y += k.spacing;
    first = false;
  });
  return html;
}

function keyboardSections(dir, list, pinnedNames, suggested = []) {
  const [pinned, rest] = split(list, pinnedNames);
  const sug = { title: suggested.length ? S.keyboard.titles.suggestions : null, cutlings: suggested, divider: true };
  if (dir === "today" || !pinned.length) return [sug, { cutlings: list }];
  if (dir === "A") return [sug, { title: S.keyboard.titles.pinned, cutlings: pinned, divider: true }, { cutlings: rest }];
  if (dir === "B") return [sug, { cutlings: pinned, divider: true }, { cutlings: rest }];
  if (dir === "C") return [sug, { cutlings: [...pinned, ...rest] }];
}

function keyboardFrame(dir, { base = "iphoneKeyboard", suggested = [] } = {}) {
  const b = S.base[base], W = b.w / b.scale, H = b.h / b.scale, k = S.keyboard;
  const covers = (b.cover || []).map((c) => c.from
    ? `<div class="abs" style="left:${c.x}px;top:${c.y}px;width:${c.w}px;height:${c.h}px;background:url(${abs(c.from)}) -${c.x}px -${c.y}px/${W}px ${H}px"></div>`
    : `<div class="abs" style="left:${c.x}px;top:${c.y}px;width:${c.w}px;height:${c.h}px;background:${c.fill}"></div>`).join("");
  const secs = keyboardSections(dir, S.seed1, S.pinnedSets.seed1, suggested);
  const body = `<img class="abs" src="${abs(b.file)}" style="left:0;top:0;width:${W}px;height:${H}px">${covers}
<div class="abs" style="left:0;top:${b.gridTop}px;width:${W}px;height:${b.gridHeight}px;background:${k.bg};overflow:hidden">${keySections(secs, 0, W)}</div>`;
  return { html: page(body, W, H), w: b.w, h: b.h, scale: b.scale };
}

// ---------- Mac picker ----------

function macRow(c, y, W, { shortcut = null, mark = false } = {}) {
  const m = S.mac;
  const markHTML = mark ? `<span style="display:inline-flex;vertical-align:-1px;margin-left:5px">${sym(S.mark.glyph, 10, m.previewColor)}</span>` : "";
  return `<div class="abs" style="left:0;top:${y}px;width:${W}px;height:${m.row}px;background:${m.bg}">
  <div class="abs ctr" style="left:${m.padX}px;top:0;width:${m.iconBox}px;height:${m.row}px">${sym(c.icon, m.iconPt, tint(c.color, true))}</div>
  <div class="abs" style="left:${m.padX + m.iconBox + m.gap}px;right:${shortcut ? 48 : m.padX}px;top:8px">
    <div class="one" style="${font(m.namePt, 500, m.nameColor, "16px")}">${esc(c.name)}${markHTML}</div>
    <div class="one" style="margin-top:1px;${font(m.previewPt, 400, m.previewColor, "14px")}">${previewHTML(c.preview, 10)}</div></div>
  ${shortcut ? `<div class="abs" style="right:${m.padX}px;top:0;line-height:${m.row}px;${font(m.shortcut.pt, 400, m.shortcut.color, m.row + "px")}">${shortcut}</div>` : ""}
</div><div class="abs" style="left:${m.dividerInset}px;right:0;top:${y + m.row}px;height:1px;background:${m.divider}"></div>`;
}

function macHeader(title, count, y, W) {
  const h = S.mac.sectionHeader;
  return `<div class="abs" style="left:0;top:${y}px;width:${W}px;height:${h.height}px;background:${h.fill};display:flex;align-items:center;gap:6px;padding:0 12px">
  <span style="${font(h.pt, h.weight, h.color, "14px")}">${title}</span><span style="${font(h.pt, 400, h.countColor, "14px")}">${count}</span></div>`;
}

function macContextMenu(items, x, y) {
  const c = S.mac.contextMenu;
  let yy = 5, html = "";
  for (const it of items) {
    if (it === "sep") { html += `<div class="abs" style="left:10px;right:10px;top:${yy + 4.5}px;height:1px;background:${c.sep}"></div>`; yy += 10; continue; }
    const hi = it.hi ? `background:${c.highlight};border-radius:5px;` : "";
    html += `<div class="abs" style="left:5px;right:5px;top:${yy}px;height:${c.row}px;${hi}"><div class="abs" style="left:9px;top:0;line-height:${c.row}px;${font(c.pt, 400, it.hi ? "#fff" : it.red ? "#000" : "#000", c.row + "px")}">${it.label}</div></div>`;
    yy += c.row;
  }
  yy += 5;
  return `<div class="abs" style="left:${x}px;top:${y}px;width:${c.width}px;height:${yy}px;border-radius:${c.radius}px;background:${c.fill};box-shadow:0 10px 30px rgba(0,0,0,0.22),0 0 0 0.5px rgba(0,0,0,0.18)">${html}</div>`;
}

function macPicker(dir, state = {}) {
  const b = S.base.macPicker, W = b.w / b.scale, H = b.h / b.scale, m = S.mac;
  const list = S.seed1, [pinned, rest] = split(list, S.pinnedSets.seed1);
  let y = b.contentTop, html = "";
  const rows = (cs, opts = () => ({})) => cs.forEach((c) => { html += macRow(c, y, W, opts(c)); y += m.row + 1; });
  if (dir === "today") rows(list);
  if (dir === "A") {
    html += macHeader(S.copy.pinnedHeader, pinned.length, y, W); y += m.sectionHeader.height;
    rows(pinned);
    html += macHeader(S.copy.restHeader, rest.length, y, W); y += m.sectionHeader.height;
    rows(rest);
  }
  if (dir === "B") { rows(pinned, (c) => ({ shortcut: `⌘${pinned.indexOf(c) + 1}` })); html += `<div class="abs" style="left:0;right:0;top:${y - 1}px;height:1px;background:#CFCFCF"></div>`; rows(rest); }
  if (dir === "C") rows([...pinned, ...rest], (c) => ({ mark: pinned.includes(c) }));
  if (state.menu) html += macContextMenu(state.menu.items, state.menu.x, state.menu.y);
  const body = `<img class="abs" src="${abs(b.file)}" style="left:0;top:0;width:${W}px;height:${H}px">
<div class="abs" style="left:0;top:${b.contentTop}px;width:${W}px;height:${b.contentBottom - b.contentTop}px;background:#fff;overflow:hidden"><div class="abs" style="left:0;top:${-b.contentTop}px;width:${W}px;height:${H}px">${html}</div></div>`;
  return { html: page(body, W, H), w: b.w, h: b.h, scale: b.scale };
}

// ---------- the frames ----------

const P4 = { pinned: S.pinnedSets.four };
const FRAMES = [
  // Calibration: today drawn by this file, to diff against the real capture (not on the sheet).
  { id: "cal-grid", label: "calibration", make: () => iphoneGrid("today", {}) },
  { id: "cal-keyboard", label: "calibration", make: () => keyboardFrame("today") },
  { id: "cal-mac", label: "calibration", make: () => macPicker("today") },
  { id: "cal-ipad", label: "calibration", make: () => ipadGrid("today", {}) },
  // Today's long-press menu has no capture; it is drawn from CardView.cardContextMenu and labelled so.
  { id: "today-2-menu", label: "Today · long-press menu (drawn from CardView.swift)", make: () => iphoneMenu("today", { target: "Directions", previewTop: 250, previewHeight: 108 }) },

  { id: "A-1-grid", label: "A · Pinned group · iPhone grid", make: () => iphoneGrid("A", P4) },
  { id: "A-2-menu", label: "A · Pin in the menu's top row · iPhone", make: () => iphoneMenu("A", { ...P4, target: "Directions", previewTop: 250, previewHeight: 108 }) },
  { id: "A-3-keyboard", label: "A · Pinned section · keyboard in Messages", make: () => keyboardFrame("A") },
  { id: "A-4-mac", label: "A · Pinned header · Mac picker, right-click Home Address", make: () => macPicker("A", { menu: { x: 132, y: 335, items: [{ label: "Copy" }, { label: S.copy.macPin, hi: true }, { label: "Edit…" }, { label: "Duplicate" }, "sep", { label: "Delete" }] } }) },
  { id: "A-5-ipad", label: "A · Pinned group · iPad grid", make: () => ipadGrid("A", { pinned: S.pinnedSets.seed1 }) },
  { id: "A-6-folded", label: "A · 30 pinned, group folded · iPhone", make: () => iphoneGrid("A", { pinned: S.pinnedSets.four, folded: true, count: 30 }) },
  { id: "A-7-mail", label: "A · email field: Suggestions, then Pinned", make: () => keyboardFrame("A", { base: "iphoneMail", suggested: S.seedMailSuggest }) },

  { id: "B-1-grid", label: "B · Pinned shelf, nine slots · iPhone grid", make: () => iphoneGrid("B", P4) },
  { id: "B-2-menu", label: "B · Pin with its slot count · iPhone", make: () => iphoneMenu("B", { ...P4, target: "Directions", previewTop: 250, previewHeight: 108 }) },
  { id: "B-3-keyboard", label: "B · pinned keys first, hairline · keyboard", make: () => keyboardFrame("B") },
  { id: "B-4-mac", label: "B · ⌘1 to ⌘9 on pinned rows · Mac picker", make: () => macPicker("B") },
  { id: "B-5-ipad", label: "B · shelf in one row · iPad grid", make: () => ipadGrid("B", { pinned: S.pinnedSets.seed1 }) },
  { id: "B-6-full", label: "B · nine pinned: the shelf is full · iPhone", make: () => iphoneGrid("B", { pinned: S.pinnedSets.nine }) },
  { id: "B-7-cap", label: "B · a tenth pin: Pin greyed · iPhone", make: () => iphoneMenu("B", { pinned: S.pinnedSets.nine, full: true, target: "Directions", previewTop: 430, previewHeight: 108 }) },

  { id: "C-1-grid", label: "C · Pinned first, pin mark · iPhone grid", make: () => iphoneGrid("C", P4) },
  { id: "C-2-menu", label: "C · Unpin on a pinned card · iPhone", make: () => iphoneMenu("C", { ...P4, onPinned: true, target: "Home address", previewTop: 250, previewHeight: 86 }) },
  { id: "C-3-keyboard", label: "C · pinned keys first, nothing added · keyboard", make: () => keyboardFrame("C") },
  { id: "C-4-mac", label: "C · pin mark · Mac picker, right-click Meeting Link", make: () => macPicker("C", { menu: { x: 132, y: 236, items: [{ label: "Copy" }, { label: S.copy.macUnpin, hi: true }, { label: "Edit…" }, { label: "Duplicate" }, "sep", { label: "Delete" }] } }) },
  { id: "C-5-ipad", label: "C · pin mark · iPad grid", make: () => ipadGrid("C", { pinned: S.pinnedSets.seed1 }) },
  { id: "C-6-ten", label: "C · 10 pinned: where do pins end? · iPhone", make: () => iphoneGrid("C", { pinned: S.pinnedSets.ten }) },
];

// The real screens, shown whole beside the mocks.
const REAL = [
  { id: "today-1-grid", label: "Today · iPhone grid (real capture)", file: abs(S.base.iphoneGrid.file) },
  { id: "today-3-keyboard", label: "Today · keyboard in Messages (real capture)", file: abs(S.base.iphoneKeyboard.file) },
  { id: "today-4-mac", label: "Today · Mac picker (real capture)", file: abs(S.base.macPicker.file) },
  { id: "today-5-ipad", label: "Today · iPad grid (real capture)", file: abs(S.base.ipadGrid.file) },
];

mkdirSync(join(OUT, "html"), { recursive: true });
mkdirSync(join(OUT, "png"), { recursive: true });
const only = process.argv.find((a) => a.startsWith("--only="))?.slice(7);
const jobs = [];
for (const f of FRAMES) {
  if (only && !f.id.startsWith(only)) continue;
  const r = f.make();
  const html = join(OUT, "html", `${f.id}.html`);
  writeFileSync(html, r.html);
  jobs.push({ html, png: join(OUT, "png", `${f.id}.png`), w: r.w, h: r.h, scale: r.scale });
}
writeFileSync(join(OUT, "jobs.json"), JSON.stringify(jobs, null, 1));
for (const r of REAL) copyFileSync(r.file, join(OUT, "png", `${r.id}.png`));
writeFileSync(join(OUT, "labels.json"), JSON.stringify(Object.fromEntries([...FRAMES, ...REAL].map((f) => [f.id, f.label])), null, 1));
if (process.argv.includes("--html")) process.exit(0);
execFileSync("bun", [join(HERE, "render.mjs"), join(OUT, "jobs.json")], { stdio: "inherit" });
for (const j of jobs) if (/-mac\.png$/.test(j.png) || /cal-mac/.test(j.png))
  execFileSync("magick", [j.png, "(", abs(S.base.macPicker.file), "-alpha", "extract", ")", "-alpha", "off", "-compose", "CopyOpacity", "-composite", j.png], { stdio: ["ignore", "ignore", "ignore"] });
