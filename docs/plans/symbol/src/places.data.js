// The build spec for where the symbol goes: per surface, what the neighbours measure, which variant matches them, and
// at what size and weight. places.js draws only from here (check.mjs fails on a size written in the drawing code).
// "sf:<name>" is Apple's symbol (a tile in sym/); anything else is one of ours from glyphs.js.
window.PLACES = {
  menuBar: {
    // measured from a capture of this Mac's menu bar, macOS 27.2.1, 2 px per point (measure-capture.swift, weight-ruler.swift)
    real: { before: "real/menubar-before.png", clean: "real/menubar-clean.png", width: 430, height: 30, glyphCentre: [105.5, 14.5], zoom: 3 },
    neighbours: [
      { item: "Third-party app (a burst of lines)", size: "16.0 × 16.0", inked: 42, stroke: "1.6", style: "outline" },
      { item: "Third-party app (rounded square)", size: "16.0 × 16.0", inked: 47, stroke: "1.9", style: "outline, part filled" },
      { item: "Cutling today (doc.on.clipboard)", size: "13.0 × 16.0", inked: 55, stroke: "1.2 on the outlined page", style: "outline in front, solid behind; 13 pt Medium" },
      { item: "Input source (Apple)", size: "22.0 × 16.0", inked: 27, stroke: "1.3", style: "outline" },
      { item: "Battery, charging (Apple)", size: "16.5 × 14.0", inked: 61, stroke: "n/a", style: "outline, part filled" },
      { item: "Wi-Fi (Apple)", size: "16.5 × 12.0", inked: 38, stroke: "2.0", style: "solid arcs; wifi at about 15 pt" },
      { item: "Control Centre (Apple)", size: "13.0 × 13.5", inked: 56, stroke: "1.8", style: "outline, part filled" },
    ],
    match: "outline, the bar's own symbol size and weight (13 pt Medium, as it draws today's)",
    barHeight: 24, pointSize: 13, weight: "Medium", itemGap: 17, zoom: 3,
    before: "sf:doc.on.clipboard@medium", after: "cutling",
    left: ["sf:key.fill", "sf:shippingbox.fill", "sf:timer"],
    right: ["sf:moon.fill", "sf:display", "sf:speaker.wave.2.fill", "sf:wifi", "sf:battery.75percent", "sf:magnifyingglass", "sf:switch.2"],
    clock: "Sun 29 Nov  14:08", menus: ["Finder", "File", "Edit", "View", "Go", "Window", "Help"],
    walls: [["light", "Drawn: light appearance"], ["dark", "Drawn: dark appearance"]],
  },
  controlCenter: {
    neighbours: "Cutling's own two controls beside it are Apple's text.badge.plus and photo.badge.plus: an outline with a solid plus badge. Today's doc.on.clipboard is an outline in front of a solid shape.",
    match: "outline with Apple's solid plus badge, the same construction as its two siblings; the system sets size and weight",
    control: 72, pointSize: 25, weight: "Medium",
    before: "sf:doc.on.clipboard@medium", after: "cutling.badge.plus",
    text: "sf:text.badge.plus@medium", image: "sf:photo.badge.plus@medium",
    names: ["Add from Clipboard", "New Text Cutling", "New Image Cutling"],
  },
  shareSheet: {
    // measured from Safari's toolbar on the iOS 27.2 simulator (the action rows could not be opened there; see README)
    real: { strip: "real/ios27-toolbar.png", width: 1024, height: 50, show: 520 },
    neighbours: [
      { item: "Share (square.and.arrow.up)", size: "19.0 × 24.0", inked: 30, stroke: "1.9", style: "outline; 22 pt Regular" },
      { item: "New tab (plus)", size: "17.5 × 17.5", inked: 22, stroke: "2.4 mean, arms about 2.0", style: "outline; 22 pt Regular" },
      { item: "Tabs", size: "23.0 × 22.5", inked: 34, stroke: "2.2", style: "outline" },
    ],
    match: "outline at Regular, the weight iOS 27 draws its own outline glyphs at; its height set against Copy's in the same list",
    rowHeight: 52, pointSize: 20, afterPointSize: 21, weight: "Regular", actionName: "Add to Cutling",
    before: "sf:doc.on.clipboard.fill", after: "cutling",
    actions: [["Copy", "sf:doc.on.doc"], ["Add to Cutling", null], ["Add to Reading List", "sf:eyeglasses"], ["Add Bookmark", "sf:book"], ["Add to Favourites", "sf:star"], ["Find on Page", "sf:magnifyingglass"]],
    appIcon: 60, appGlyph: 26, favGlyph: 22, closeGlyph: 11,
  },
  shortcuts: {
    pointSize: 22, backGlyph: 17,
    tiles: [["Add from Clipboard", "doc.on.clipboard"], ["Copy Cutling", "doc.on.doc"], ["Save Text", "square.and.arrow.down"], ["Get Cutling Text", "text.quote"], ["Latest Cutling", "clock.arrow.circlepath"], ["New Text Cutling", "square.and.pencil"], ["New Image Cutling", "photo.badge.plus"], ["Save Image", "photo.on.rectangle.angled"], ["Search Cutlings", "magnifyingglass"], ["Open Cutling", "scissors"]],
    after: { "Open Cutling": "arrow.up.forward.app" },
  },
  welcome: {
    neighbours: "The drawn bar's other items are Apple's wifi, battery.75percent and switch.2 at 12 pt Regular: outlines, part filled. Cutling's is 12 pt Semibold in brand green (WelcomeWindow.swift:214).",
    match: "outline at the 12 pt Semibold the code already sets, so it is the same glyph as the real menu bar's",
    window: [520, 460], pointSize: 12, weight: "Semibold", barGlyph: 12, arrow: 36, hintArrow: 24, hintClose: 16,
    before: "sf:doc.on.clipboard@semibold", after: "cutling",
    title: "Look up. Cutling lives in your menu bar",
    body: { before: "The clipboard icon at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history.", after: "The <mark>Cutling icon</mark> at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history." },
    hintTitle: "Cutling is up here",
    hint: { before: "Click the clipboard icon, or press ⌘⇧V from any app to open the picker.", after: "Click the <mark>Cutling icon</mark>, or press ⌘⇧V from any app to open the picker." },
  },
  sheet: { hero: 180, icon: 180, weights: 60, small: [13, 16, 22], glance: [96, 48, 28, 16], glanceScale: 0.92, scales: 60, dark: [13, 16, 22, 28, 44, 64], miniGlyph: 17, playSmall: 18, playBig: 24, appleLogo: 14 },
};
