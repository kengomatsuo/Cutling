// Scenery and the picture's furniture: the page, the phone and Messages around Cutling's view. Not Cutling's design, not
// built, not checked. Messages' geometry is spec.json "messages" (measured captures); the phone is 393 x 852 pt.
(function () {
  const S = window.SPEC, M = S.messages, D = S.seed, P = window.PRODUCT, { sym, esc, el } = P;
  const here = new URL(".", location.href).href;
  const H = S.device.h, PAD = 24;

  const statusBar = () => `<div class="status"><span class="tm">9:41</span><span class="isl"></span><span class="r">${sym("cellularbars")}${sym("wifi")}${sym("battery.100percent", false, "b")}</span></div>`;
  const header = () => `<div class="topfade"></div><div class="hdr"><div class="gcirc l">${sym("chevron.backward", true)}</div><div class="av">${esc(D.contact[0])}</div><div class="nm">${esc(D.contact)}${sym("chevron.right", true)}</div><div class="gcirc r">${sym("video")}</div></div>`;

  function bubbles(list) {
    let prev = null;
    return list.map((b) => {
      const [k, v] = b; let h;
      if (k === "dl") h = `<div class="dl">Delivered</div>`;
      else if (k === "pic") { const c = P.byId(v), w = 230, hh = Math.round(w * c.h / c.w); h = `<div class="bub out pic ${prev && prev !== "out" ? "turn" : ""}" style="width:${w}px;height:${hh}px"><img src="${here}img/${c.img}.svg"></div>`; }
      else h = `<div class="bub ${k} ${prev && prev !== k ? "turn" : ""}">${esc(v)}</div>`;
      prev = k === "pic" ? "out" : k === "dl" ? prev : k;
      return h;
    }).join("");
  }
  function field(staged) {
    if (staged && staged.img) {
      const c = P.byId(staged.img), k = Math.min(M.staged.imageMaxW / c.w, M.staged.imageMaxH / c.h), w = Math.round(c.w * k), h = Math.round(c.h * k);
      return `<div class="tf att"><div class="th" style="width:${w}px;height:${h}px"><img src="${here}img/${c.img}.svg"><div class="x">${sym("xmark", true)}</div></div><div class="rule"></div><div class="cm">Add comment or Send</div><div class="send">${sym("arrow.up", true)}</div></div>`;
    }
    if (staged && staged.text) return `<div class="tf has"><span>${esc(staged.text)}<i class="tcaret"></i></span><div class="send">${sym("arrow.up", true)}</div></div>`;
    return `<div class="tf">iMessage${sym("waveform", false, "wave")}</div>`;
  }
  const APPLE = [["#images", "#f0506e", "magnifyingglass"], ["Check In", "#ffd60a", "checkmark", "#111"], ["Digital Touch", "#1c1c1e", "heart.fill", "#ff5d8f"], ["Location", "#5bd47a", "location.fill"], ["Memoji", "#8e8e93", "face.smiling"], ["Music", "#fa3c55", "music.note"]];
  function plusMenu() {
    const rows = APPLE.map(([name, bg, icon, ink]) => `<div class="it"><div class="ic" style="background:${bg};color:${ink || "#fff"}">${sym(icon, true)}</div><span>${name}</span></div>`).join("");
    return el("pmenu", rows + `<div class="it on"><div class="ic"><img src="${here}img/appicon.png"></div><span>${esc(S.strings.appName)}</span><i class="hit" data-m="cutling-row"></i></div>`);
  }
  function keyboard(k) {
    const row = (t) => t.split("").map((c) => `<div class="k">${c}</div>`).join("");
    const ret = { search: "magnifyingglass", done: "checkmark", next: "arrow.right" }[k.ret];
    return el("kb", `<div class="pred">${k.pred.map((w) => `<span>${esc(w)}</span>`).join("")}</div><div class="keys">
      <div class="kr">${row("qwertyuiop")}</div><div class="kr">${row("asdfghjkl")}</div>
      <div class="kr"><div class="k w">${sym("shift")}</div><div class="grow"></div>${row("zxcvbnm")}<div class="grow"></div><div class="k w">${sym("delete.left")}</div></div>
      <div class="kr"><div class="k fn">123</div><div class="k sp"></div><div class="k fn act" data-m="return">${sym(ret, true)}</div></div></div>
      <div class="sysrow">${sym("face.smiling")}${sym("mic")}</div>`);
  }

  // o: { theme, chat [...], present "rest" | "compact" | "expanded" | "menu", app (element), staged { img } | { text },
  //      keyboard { ret, pred }, taps ["data-m or data-id value"], notes [{ t, x, y }] }
  function phone(o) {
    const theme = o.theme || "light";
    const s = el("stage", "", { width: S.device.w + PAD * 2 + "px", height: H + PAD * 2 + "px" });
    s.dataset.theme = theme;
    const ph = el("phone", statusBar() + header());
    ph.dataset.theme = theme;
    P.colours(ph, theme);
    const msgs = el("msgs", bubbles(o.chat || D.chat));
    ph.appendChild(msgs);
    const present = o.present || "compact";
    const rowBottom = present === "compact" ? H - M.panel.top + M.input.gapToPanel : M.input.bottomRest;
    const row = el("inrow", `<div class="gcirc plus" data-m="plus">${sym("plus", true)}</div>${field(o.staged)}`, { bottom: rowBottom + "px" });
    ph.appendChild(row);
    if (present === "menu") ph.appendChild(plusMenu());
    if (present === "compact") {
      const p = el("panel", '<div class="grab"></div>');
      const v = el("appview"); v.appendChild(o.app); p.appendChild(v); ph.appendChild(p);
    }
    if (present === "expanded") {
      ph.appendChild(el("dim"));
      const p = el("sheet", '<div class="grab"></div>');
      const v = el("appview"); v.appendChild(o.app); p.appendChild(v); ph.appendChild(p);
      if (o.keyboard) ph.appendChild(keyboard(o.keyboard));
    }
    s.appendChild(ph);
    s._after = () => {
      P.fit(ph);
      msgs.style.bottom = rowBottom + row.offsetHeight + 14 + "px";
      const box = ph.getBoundingClientRect();
      for (const t of o.taps || []) {
        const target = ph.querySelector(`[data-m="${t}"], [data-id="${t}"]`);
        if (!target) throw new Error(`tap target ${t} is not on this phone`);
        const r = target.getBoundingClientRect();
        ph.appendChild(el("tapring", "", { left: r.left + r.width / 2 - box.left + "px", top: r.top + r.height / 2 - box.top + "px" }));
      }
      for (const n of o.notes || []) ph.appendChild(el("note", esc(n.t), { left: n.x + "px", top: n.y + "px" }));
    };
    return s;
  }

  // The page: one flow, its tiles left to right, each a caption over a phone.
  function page(flow) {
    P.tokens(document.documentElement);
    const h = document.createElement("h1"); h.textContent = flow.title; document.body.appendChild(h);
    const p = document.createElement("p"); p.className = "lede"; p.textContent = flow.note; document.body.appendChild(p);
    if (flow.readme) { const r = flow.readme(); document.body.appendChild(r); r._after(); return; }
    const row = el("tiles");
    for (const t of flow.tiles) {
      const wrap = el("tile-wrap"), st = t.stage();
      wrap.style.width = st.style.width;
      wrap.appendChild(el("tcap", `<span class="badge ${t.badge[0]}">${esc(t.badge[1])}</span><span class="say">${esc(t.say)}</span>`));
      wrap.appendChild(st);
      row.appendChild(wrap);
      t._stage = st;
    }
    document.body.appendChild(row);
    const tall = Math.max(...[...row.querySelectorAll(".tcap")].map((c) => c.offsetHeight));
    for (const c of row.querySelectorAll(".tcap")) c.style.minHeight = tall + "px";
    for (const t of flow.tiles) t._stage._after();
    if (flow.legend) document.body.appendChild(el("legend", esc(flow.legend)));
  }

  window.SCENE = { phone, page };
})();
