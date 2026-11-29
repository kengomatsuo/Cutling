// What each picture shows: which glyph, at what point size and weight, in which place. places.js draws only from here.
// "sf:<name>" is Apple's symbol (a tile in sym/); anything else is one of ours from glyphs.js.
window.PLACES = {
  options: {
    today: { label: "Today", sub: "Apple's doc.on.clipboard" },
    A: { label: "A · Fan", sub: "three tags on one pin, from the app icon", pick: true },
    B: { label: "B · One tag", sub: "the front tag alone" },
  },
  menuBar: {
    barHeight: 24, pointSize: 13, weight: "Regular", itemGap: 17, zoom: 3,
    rows: [
      { key: "today", label: "Today", sub: "doc.on.clipboard", glyph: "sf:doc.on.clipboard" },
      { key: "A", label: "A · Fan, filled", sub: "cutling.fill (recommended)", glyph: "cutling.fill", pick: true },
      { key: "Ao", label: "A · Fan, outline", sub: "cutling", glyph: "cutling" },
      { key: "B", label: "B · One tag", sub: "the front tag alone", glyph: "tag.fill" },
    ],
    before: ["sf:key.fill", "sf:shippingbox.fill", "sf:timer"],
    after: ["sf:moon.fill", "sf:display", "sf:speaker.wave.2.fill", "sf:wifi", "sf:battery.75percent", "sf:magnifyingglass", "sf:switch.2"],
    clock: "Sun 29 Nov  13:47",
    menus: ["Finder", "File", "Edit", "View", "Go", "Window", "Help"],
    walls: [["light", "Light appearance"], ["dark", "Dark appearance"], ["vivid", "Clear bar over a colourful wallpaper (macOS 26 and 27)"]],
  },
  controlCenter: {
    control: 72, pointSize: 25, weight: "Medium",
    add: { today: "sf:doc.on.clipboard@medium", A: "cutling.fill.badge.plus", B: "tag.fill.badge.plus" },
    text: "sf:text.badge.plus@medium", image: "sf:photo.badge.plus@medium",
    names: ["Add from Clipboard", "New Text Cutling", "New Image Cutling"],
  },
  shareSheet: {
    rowHeight: 52, pointSize: 20, oursPointSize: 22, weight: "Regular", actionName: "Add to Cutling",
    glyph: { today: "sf:doc.on.clipboard.fill", A: "cutling.fill", B: "tag.fill" },
    actions: [["Copy", "sf:doc.on.doc"], ["Add to Cutling", null], ["Add to Reading List", "sf:eyeglasses"], ["Add Bookmark", "sf:book"], ["Add to Favourites", "sf:star"], ["Find on Page", "sf:magnifyingglass"]],
  },
  shortcuts: {
    pointSize: 22,
    tiles: [["Add from Clipboard", "doc.on.clipboard"], ["Copy Cutling", "doc.on.doc"], ["Save Text", "square.and.arrow.down"], ["Get Cutling Text", "text.quote"], ["Latest Cutling", "clock.arrow.circlepath"], ["New Text Cutling", "square.and.pencil"], ["New Image Cutling", "photo.badge.plus"], ["Save Image", "photo.on.rectangle.angled"], ["Search Cutlings", "magnifyingglass"], ["Open Cutling", "scissors"]],
    proposed: { "Open Cutling": "arrow.up.forward.app" },
  },
  welcome: {
    window: [520, 460], pointSize: 12, weight: "Semibold",
    glyph: { today: "sf:doc.on.clipboard@semibold", A: "cutling.fill", B: "tag.fill" },
    title: "Look up. Cutling lives in your menu bar",
    body: { today: "The clipboard icon at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history.", next: "The <mark>Cutling icon</mark> at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history." },
    hintTitle: "Cutling is up here",
    hint: { today: "Click the clipboard icon, or press ⌘⇧V from any app to open the picker.", next: "Click the <mark>Cutling icon</mark>, or press ⌘⇧V from any app to open the picker." },
  },
};
