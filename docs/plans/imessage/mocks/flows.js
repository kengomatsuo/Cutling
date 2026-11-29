// The pictures: each flow is one PNG, its tiles left to right. States only; every drawn value comes from spec.json.
(function () {
  const S = window.SPEC, D = S.seed, P = window.PRODUCT, SC = window.SCENE;
  const grid = (st, theme) => P.gridPage({ library: "both", scope: "all", ...st }, theme === "dark");
  const shipChat = [["out", "It is! Which size?"], ...D.chatShip];
  const orderText = P.plain(P.byId("order"), { Name: "Maya" });
  const thanksText = P.plain(P.byId("thanks"));
  const tile = (badge, say, stage) => ({ badge, say, stage });

  window.FLOWS = [
    { id: "01-open-from-the-drawer", title: "Cutling in Messages · Opened from the + menu",
      note: "Cutling joins Messages’ own list of apps. It opens where the keyboard was, inside Messages’ own panel, and shows your cutlings and nothing else.",
      tiles: [
        tile(["step", "Tap +, then Cutling"], "Messages draws this menu. Cutling supplies its icon and its name, and sits below Apple’s own apps until you drag it higher.",
          () => SC.phone({ present: "menu", taps: ["cutling-row"] })),
        tile(["new", "Compact"], "The same cutlings in the same order as the keyboard, pinned first. All, Images and Text on top; the magnifier searches.",
          () => SC.phone({ app: grid({}) })),
        tile(["new", "Images"], "Images shows every picture as a square big enough to recognise. An animated one carries a GIF mark. Cutling reopens on the tab you left.",
          () => SC.phone({ app: grid({ scope: "images" }) })),
      ] },

    { id: "02-a-picture-in-one-tap", title: "Cutling in Messages · A picture goes in with one tap",
      note: "What the keyboard cannot do. The picture lands in Messages’ own field as the file you saved, so a GIF still moves. Nothing is sent until you tap Send.",
      tiles: [
        tile(["step", "Tap a picture"], "The size chart, from Images. The tile darkens under the finger at once, like a key.",
          () => SC.phone({ app: grid({ scope: "images", pressed: "chart" }), taps: ["chart"] })),
        tile(["new", "Staged, not sent"], "Messages shows the picture in its field with its own remove button and Send. Cutling’s tile shows a tick for a moment.",
          () => SC.phone({ app: grid({ scope: "images", marked: "chart" }), staged: { img: "chart" } })),
        tile(["old", "After Send"], "The picture is in the conversation. Cutling stays open for the next one.",
          () => SC.phone({ app: grid({ scope: "images" }), chat: [["in", "Not sure yet. Do you have a size chart?"], ["pic", "chart"], ["dl"]] })),
      ] },

    { id: "03-a-text-cutling", title: "Cutling in Messages · A text cutling goes in with one tap",
      note: "The same tiles as the keyboard’s keys: icon, name, two lines of the text. A tap types nothing by itself; it places the text in the field for you to send.",
      tiles: [
        tile(["step", "Tap a cutling"], "Thank you, from All.",
          () => SC.phone({ app: grid({ pressed: "thanks" }), taps: ["thanks"], chat: shipChat })),
        tile(["new", "Staged, not sent"], "The text is in Messages’ field, ready to edit or send. The tile reads Inserted for a moment, as the keyboard’s key does.",
          () => SC.phone({ app: grid({ marked: "thanks" }), staged: { text: thanksText }, chat: shipChat })),
        tile(["new", "Text"], "Text leaves the pictures out, for a library that holds many of both.",
          () => SC.phone({ app: grid({ scope: "text" }), chat: shipChat })),
      ] },

    { id: "04-a-fill-in", title: "Cutling in Messages · A cutling with a blank asks for it",
      note: "The panel asks in place, with the keyboard’s own fill-in screen: the sentence on top, values used before as keys. One tap on the cutling, one on the value.",
      tiles: [
        tile(["step", "Tap Order update"], "A blank shows as a green pill on the tile, and a date as the day it will type.",
          () => SC.phone({ app: grid({ pressed: "order" }), taps: ["order"], chat: shipChat })),
        tile(["new", "It asks for Name"], "The sentence with the waiting blank in green. Names used before, Paste, and a field for a new one. Cancel on the left, Insert on the right.",
          () => SC.phone({ app: P.fillPage({ cutling: "order", step: 0, pressed: "Maya" }), taps: ["value-Maya"], chat: shipChat })),
        tile(["new", "Staged, not sent"], "The finished sentence is in the field. Monday is tomorrow’s day, filled by the date in the cutling.",
          () => SC.phone({ app: grid({ marked: "order" }), staged: { text: orderText }, chat: shipChat })),
      ] },

    { id: "05-typing-a-blank", title: "Cutling in Messages · Typing a new value, and more than one blank",
      note: "Typing needs the keyboard, and Apple asks Messages apps to type only at full height. So a tap on the field opens the panel fully; everything keeps its place.",
      tiles: [
        tile(["new", "Tap the field to type"], "Messages lifts the panel and the keyboard comes up. The field stays under the sentence, well clear of the keyboard; the sentence fills in as you type. Return or the green button inserts.",
          () => SC.phone({ present: "expanded", app: P.fillPage({ cutling: "order", step: 0, typed: "Priya", focused: true }), keyboard: { ret: "done", pred: ["“Priya”", "Priyanka", "Private"] }, chat: shipChat })),
        tile(["new", "Blank 1 of 2"], "With more blanks to come the green button is an arrow: Next.",
          () => SC.phone({ app: P.fillPage({ cutling: "reply", step: 0 }), chat: shipChat })),
        tile(["new", "Blank 2 of 2, a choice"], "A choice shows its options with the first one ticked, so the green tick alone takes it. The last blank inserts.",
          () => SC.phone({ app: P.fillPage({ cutling: "reply", step: 1, values: { Name: "Maya" } }), chat: shipChat })),
      ] },

    { id: "06-expanded-and-search", title: "Cutling in Messages · Pulled up to full height, and search",
      note: "Pull Messages’ grabber up and the same page simply gets taller. Search takes the place of the top row; after a tap the panel drops back so the field and Send are in view.",
      tiles: [
        tile(["new", "Expanded"], "The same top row and the same tiles, more of them. No second layout to learn.",
          () => SC.phone({ present: "expanded", app: grid({}) })),
        tile(["new", "Search"], "The magnifier turns the top row into the search field. It looks in names and text, across pictures and text alike; the grid stays above the keyboard and scrolls under it.",
          () => SC.phone({ present: "expanded", app: grid({ search: { text: "ship" } }), keyboard: { ret: "search", pred: ["“ship”", "shipping", "ships"] } })),
        tile(["old", "Nothing found"], "iOS’s own No Results view and words.",
          () => SC.phone({ present: "expanded", app: grid({ search: { text: "refund" } }), keyboard: { ret: "search", pred: ["“refund”", "refunds", "refunded"] } })),
      ] },

    { id: "07-empty-and-edge-states", title: "Cutling in Messages · Nothing saved yet, and the edges",
      note: "What the panel shows when there is nothing to show, one kind only, or something Cutling cannot do. Every refusal names the way out.",
      tiles: [
        tile(["new", "No cutlings yet"], "The app’s own words and one button, which opens Cutling. No top row: there is nothing to sort or search.",
          () => SC.phone({ app: grid({ library: "none" }), chat: [["in", "Hi! Is the linen shirt still in stock?"]] })),
        tile(["new", "Only text saved"], "With one kind there is nothing to switch between, so the top row is the search field itself.",
          () => SC.phone({ app: grid({ library: "text" }) })),
        tile(["new", "A picture not on this iPhone yet"], "When a picture’s file has not reached this iPhone, its tile is dimmed and shows no picture. A tap says what to do.",
          () => SC.phone({ app: grid({ scope: "images", missing: "prices", toast: { icon: S.symbols.warning, key: "imageNotHere" } }), taps: ["prices"] })),
        tile(["new", "Messages refuses"], "If Messages will not take a picture or text, the top row says so for two seconds. Nothing else changes.",
          () => SC.phone({ app: grid({ toast: { icon: S.symbols.warning, key: "insertFailed" } }) })),
      ] },

    { id: "08-dark", title: "Cutling in Messages · Dark",
      note: "The same pages in Dark. Cutling takes its colours from the system, so it follows Messages.",
      tiles: [
        tile(["new", "Compact"], "All, in the keyboard’s order.",
          () => SC.phone({ theme: "dark", app: grid({}, "dark") })),
        tile(["new", "A picture staged"], "Images, after a tap on the reaction GIF.",
          () => SC.phone({ theme: "dark", app: grid({ scope: "images", marked: "yay" }, "dark"), staged: { img: "yay" } })),
        tile(["new", "A fill-in"], "The waiting blank in the lighter green that reads on dark.",
          () => SC.phone({ theme: "dark", app: P.fillPage({ cutling: "order", step: 0 }), chat: shipChat })),
        tile(["new", "Search"], "Expanded, with the keyboard up.",
          () => SC.phone({ theme: "dark", present: "expanded", app: grid({ search: { text: "ship" } }, "dark"), keyboard: { ret: "search", pred: ["“ship”", "shipping", "ships"] } })),
      ] },
  ];
})();
