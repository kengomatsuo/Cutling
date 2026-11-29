// The README sheet: the approach and its tradeoffs, as one picture for the owner. Scenery; not checked.
(function () {
  const P = window.PRODUCT, SC = window.SCENE, { el } = P;
  const approach = [
    "<b>Messages draws the room:</b> the panel, the grabber, the field and Send. Cutling draws only your cutlings on it, with no background, header or glass of its own. The glass is Messages’.",
    "<b>One tap places it, you send it.</b> A picture goes in as the file you saved, so a GIF still moves. Nothing is ever sent for you.",
    "<b>The keyboard’s cutlings, order and words.</b> One top row: All, Images, Text, and search. Images shows pictures big, and Cutling reopens on the tab you left.",
    "<b>A fill-in asks in the panel</b> with the keyboard’s own screen: tap a value used before, or tap the field to type. Typing opens the panel to full height, where Apple asks Messages apps to type.",
  ];
  const tradeoffs = [
    "Tiles are grey on Messages’ light panel, the reverse of the keyboard’s white keys on grey. White keys vanish on a near-white panel.",
    "In All a picture is a small thumbnail with its name. The big view is one tap away, on Images.",
    "Pick only: no Add from Clipboard, no editing, no long-press preview. A Messages app cannot draw outside its panel, and the field already shows what you picked.",
    "Text goes in plain. Messages takes no formatting from an app and cannot be told where the cursor goes.",
  ];
  const open = [
    "Messages’ own parts are measured from real iOS 26 captures, not yet from iOS 27.2 or 17.2. The first build card walks both before anything is built on these sizes. Before iOS 26 there is no glass: the same layout with that system’s controls.",
  ];
  const list = (items) => `<ul>${items.map((t) => `<li>${t}</li>`).join("")}</ul>`;
  window.FLOWS.unshift({ id: "00-readme", title: "Cutling in Messages",
    note: "An iMessage app inside Cutling 2.0. Your saved pictures and text, one tap away from Messages’ + menu, back to iOS 17. Pictures 01 to 08 show every screen.",
    readme: () => {
      const r = el("readme", `<div class="cols"><div class="hero"></div><div><h2>The approach</h2>${list(approach)}<h2>Tradeoffs</h2>${list(tradeoffs)}<h2>Not proven yet</h2>${list(open)}
        <p class="src">Build spec: docs/plans/imessage/design.md · every drawn value: docs/plans/imessage/mocks/spec.json · Messages measured from Mobbin’s iOS 26 captures saved in ~/Shared/inspo/cutling-imessage.</p></div></div>`);
      const st = SC.phone({ app: P.gridPage({ library: "both", scope: "images", marked: "chart" }, false), staged: { img: "chart" } });
      r.querySelector(".hero").appendChild(st);
      r._after = st._after;
      return r;
    } });
})();
