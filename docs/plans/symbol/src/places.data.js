// The build spec for where the symbol goes: per surface, what the neighbours measure, which variant matches them, and
// at what size and weight. places.js draws only from here (check.mjs fails on a size written in the drawing code).
// "sf:<name>" is Apple's symbol (a tile in sym/); anything else is one of ours from glyphs.js.
window.PLACES = {
  menuBar: {
    // What the real bar measures is not written here: bar-shoot.mjs captures this Mac's bar, measures every glyph and
    // writes bar.data.js (window.BAR), and match.mjs measures the symbol against Apple's and writes match.data.js.
    // The bar draws its own symbols at 14 pt Medium (Control Centre is Apple's switch.2 at that size, pixel for pixel);
    // a status item whose symbol carries no size is drawn at 13 pt. Cutling's item is set to the bar's own size.
    pointSize: 14, weight: "Medium", todayPointSize: 13, after: "cutling.fill", mode: "hierarchical",
    // AppKit's levels for the symbol's layers, front tag first (params.mjs LEVELS: primary, secondary, secondary)
    levels: [1, 0.5, 0.5],
    zoom: 4, groundZoom: 3,
    match: "filled, hierarchical in two levels (the front tag at the bar's full level, both tags behind it at half, as AppKit draws Apple's own stacks), at the bar's own 14 pt Medium: 15.0 by 16.0 pt of ink, as tall as the input source frame beside it",
  },
  controlCenter: {
    neighbours: "Cutling's own two controls beside it are Apple's text.badge.plus and photo.badge.plus: an outline with a solid plus badge. Cutling's is the outline fan with the same badge; the stroke, the tag's corner and the badge are Apple's at every weight.",
    match: "outline with Apple's solid plus badge, monochrome, the same construction as its two siblings; the system sets size and weight",
    control: 72, pointSize: 25, weight: "Medium",
    before: "shipped:cutling.badge.plus", after: "cutling.badge.plus",
    text: "sf:text.badge.plus@medium", image: "sf:photo.badge.plus@medium",
    names: ["Add from Clipboard", "New Text Cutling", "New Image Cutling"],
  },
  shareSheet: {
    // measured from Safari's toolbar on the iOS 27.2 simulator (the action rows could not be opened there; see README)
    real: { strip: "real/ios27-toolbar.png", width: 1024, height: 50, show: 520 },
    neighbours: [
      { item: "Sidebar", size: "25.0 × 19.5", levels: "1.00", style: "one level: monochrome outline" },
      { item: "Share (square.and.arrow.up)", size: "19.0 × 24.0", levels: "1.00", style: "one level: monochrome outline, 22 pt Regular (stroke 1.9 pt)" },
      { item: "New tab (plus)", size: "17.5 × 17.5", levels: "1.00", style: "one level: monochrome, 22 pt Regular" },
      { item: "Tabs", size: "23.0 × 22.5", levels: "1.00", style: "one level: monochrome outline" },
      { item: "Back (disabled)", size: "n/a", levels: "0.30", style: "one level; the dimming is the disabled state, not a layer" },
    ],
    match: "outline, monochrome, at Regular: how iOS 27 draws every glyph measured in its toolbar; its height set against Copy's in the same list",
    rowHeight: 52, pointSize: 20, afterPointSize: 21, weight: "Regular", actionName: "Add to Cutling",
    before: "shipped:cutling", after: "cutling",
    actions: [["Copy", "sf:doc.on.doc"], ["Add to Cutling", null], ["Add to Reading List", "sf:eyeglasses"], ["Add Bookmark", "sf:book"], ["Add to Favourites", "sf:star"], ["Find on Page", "sf:magnifyingglass"]],
    appIcon: 60, appGlyph: 26, favGlyph: 22, closeGlyph: 11,
  },
  shortcuts: {
    pointSize: 22, backGlyph: 17,
    tiles: [["Add from Clipboard", "doc.on.clipboard"], ["Copy Cutling", "doc.on.doc"], ["Save Text", "square.and.arrow.down"], ["Get Cutling Text", "text.quote"], ["Latest Cutling", "clock.arrow.circlepath"], ["New Text Cutling", "square.and.pencil"], ["New Image Cutling", "photo.badge.plus"], ["Save Image", "photo.on.rectangle.angled"], ["Search Cutlings", "magnifyingglass"], ["Open Cutling", "scissors"]],
    after: { "Open Cutling": "arrow.up.forward.app" },
  },
  welcome: {
    // read from the code: WelcomeWindow.swift `feature(glyph:)` (22 pt Regular in a 28 pt frame, accent green) and
    // MenuBarHintWindow.swift (14 pt Medium in a 26 pt tile, white on brand green); both ask for hierarchical.
    // What the captures measure is in win.data.js (window.WIN), written by window-shoot.mjs.
    row: { pointSize: 22, weight: "Regular", frame: 28 }, hint: { pointSize: 14, weight: "Medium", tile: 26 },
    after: "cutling.fill", mode: "hierarchical", zoom: 3,
    match: "the same filled, two-level glyph as the menu bar's, at the sizes the code already sets: 22 pt Regular in the welcome row, between Apple's command and tray glyphs, and 14 pt Medium in the hint's tile",
  },
  sheet: { hero: 180, icon: 180, weights: 60, small: [14, 16, 22], glance: [96, 48, 28, 16], glanceScale: 0.92, scales: 60, dark: [14, 16, 22, 28, 44, 64], miniGlyph: 17, playSmall: 18, playBig: 24, appleLogo: 14 },
};
