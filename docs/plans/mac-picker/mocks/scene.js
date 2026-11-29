// What stands behind and around the picker in a picture: the wallpaper, a compose window, the menu bar, and the
// drawings used for image cutlings. Scenery only; none of it is part of the picker and none of it is built.
window.ART = {
  signature: (fit) => `<svg viewBox="0 0 300 120" preserveAspectRatio="${fit}" xmlns="http://www.w3.org/2000/svg"><rect width="300" height="120" fill="#fff"/><path d="M28 82c14-30 30-54 40-52 9 2-6 44-2 50 5 7 18-26 26-26 7 0-2 22 4 24 7 2 12-18 20-18 6 0 2 16 9 16 9 0 12-30 22-34 9-3 4 34 12 34 8 0 10-18 18-18 6 0 6 14 14 14 12 0 22-14 40-16 14-2 26 2 38 8" fill="none" stroke="#15233b" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/><path d="M40 98h214" stroke="#15233b" stroke-opacity=".18" stroke-width="1.4" stroke-linecap="round"/></svg>`,
  qr: (fit) => {
    let r = "", seed = 7;
    const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    const finder = (x, y) => `<rect x="${x}" y="${y}" width="7" height="7" fill="#111"/><rect x="${x + 1}" y="${y + 1}" width="5" height="5" fill="#fff"/><rect x="${x + 2}" y="${y + 2}" width="3" height="3" fill="#111"/>`;
    for (let y = 0; y < 25; y++) for (let x = 0; x < 25; x++) {
      const inFinder = (x < 8 && y < 8) || (x > 16 && y < 8) || (x < 8 && y > 16);
      if (!inFinder && rnd() > 0.52) r += `<rect x="${x}" y="${y}" width="1" height="1" fill="#111"/>`;
    }
    return `<svg viewBox="-3 -3 31 31" preserveAspectRatio="${fit}" xmlns="http://www.w3.org/2000/svg" shape-rendering="crispEdges"><rect x="-3" y="-3" width="31" height="31" fill="#fff"/>${r}${finder(0, 0)}${finder(18, 0)}${finder(0, 18)}</svg>`;
  },
  shot: (fit) => `<svg viewBox="0 0 120 120" preserveAspectRatio="${fit}" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8fb8de"/><stop offset="1" stop-color="#e2b48a"/></linearGradient></defs><rect width="120" height="120" fill="url(#g)"/><rect x="18" y="26" width="84" height="68" rx="7" fill="#fff"/><rect x="18" y="26" width="84" height="14" rx="7" fill="#ececf0"/><circle cx="27" cy="33" r="2.6" fill="#ff5f57"/><circle cx="35" cy="33" r="2.6" fill="#febc2e"/><circle cx="43" cy="33" r="2.6" fill="#28c840"/><rect x="28" y="50" width="52" height="5" rx="2.5" fill="#c9c9d1"/><rect x="28" y="62" width="64" height="5" rx="2.5" fill="#dedee4"/><rect x="28" y="74" width="40" height="5" rx="2.5" fill="#dedee4"/></svg>`,
};

window.SCENE = {
  compose(W, H, theme, sym) {
    const d = document.createElement("div");
    d.className = "win";
    d.style.cssText = "left:70px;top:84px;width:720px;height:540px";
    d.innerHTML = `<div class="wbar"><span class="tl r"></span><span class="tl y"></span><span class="tl g"></span><span class="ttl">New Message</span></div>
      <div class="ln"><b>To:</b> Sarah Lindqvist</div><div class="ln"><b>Subject:</b> Your order</div>
      <div class="bd">Hi Sarah,<br><br>Thanks for your patience. Here is where to send the transfer:<br><span class="ibeam"></span></div>`;
    document.body.appendChild(d);
    const ptr = document.createElement("div");
    ptr.className = "ptr"; ptr.style.cssText = "left:548px;top:96px";
    ptr.innerHTML = `<svg viewBox="0 0 28 28" width="24" height="24"><path d="M6 3l15.5 10.5-7 1.4 4.3 8.4-3.2 1.6-4.3-8.5L6 21.5z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>`;
    document.body.appendChild(ptr);
    return { x: 548 + 12, y: 96 + 12 };   // PickerPanel.positionNearCursor: 12 pt right of and below the pointer
  },
  menubar(W, H, theme, sym) {
    const b = document.createElement("div");
    b.className = "mbar";
    b.innerHTML = `<span class="apple"></span><b>Safari</b><span>File</span><span>Edit</span><span>View</span><span>History</span><span>Bookmarks</span><span>Window</span><span>Help</span><span class="grow"></span>
      <span class="st on">${sym("doc.on.clipboard", true)}</span><span class="st">${sym("wifi", true)}</span><span class="st">${sym("magnifyingglass", true)}</span><span class="clock">Sun Nov 29  10:42 AM</span>`;
    document.body.appendChild(b);
    const d = document.createElement("div");
    d.className = "win"; d.style.cssText = "left:60px;top:70px;width:640px;height:560px";
    d.innerHTML = `<div class="wbar"><span class="tl r"></span><span class="tl y"></span><span class="tl g"></span><span class="ttl">Checkout</span></div><div class="bd"><div class="fake" style="width:46%"></div><div class="fake in"></div><div class="fake" style="width:30%"></div><div class="fake in"></div><div class="fake" style="width:38%"></div><div class="fake in"></div></div>`;
    document.body.appendChild(d);
    const icon = b.querySelector(".st.on").getBoundingClientRect();
    return { x: Math.round(icon.left + icon.width / 2 - 200 - 80), y: 28 + 6 };
  },
};
