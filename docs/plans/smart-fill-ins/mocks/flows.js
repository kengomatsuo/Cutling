// The pictures: one flow each, its tiles left to right. States are composed from spec.json's seed and strings; a
// caption on a tile is the picture's own words to the owner, not app copy.
(function () {
  const S = window.SPEC, D = S.seed, L = { ...S.strings, ...S.stringsV2, ...S.stringsV1 }, P = window.PRODUCT, { macScene, macPanel, macSettings, phone, miniChat } = window.SCENE;
  const say = (key, ...args) => P.fill(L[key], ...args), q = (t) => `“${t}”`;   // the first version's words (spec.json stringsV1)
  const recent = (label) => D.recent[label].map((t) => ({ k: "recent", t }));
  const from = (app, detail) => `${say("from", `<b>${app}</b>`)}${detail ? ` · ${P.esc(detail)}` : ""}`;
  const TODAY = ["", "Today"], NEW = ["new", "With suggestions"], step = (t) => ["step", t];

  // ---- Mac states -------------------------------------------------------------------------------------------
  const m = D.mail, c = D.chat, w = D.web, d = D.dates;
  const todayName = { cutling: "shipped", step: 0, values: {}, rows: recent("Name"), foot: "next" };
  const mailFilled = { cutling: "shipped", step: 0, field: { text: m.first, picked: true }, values: { "Order number": m.order },
    cap: { icon: "envelope", html: from(m.app, m.subject) },
    rows: [{ k: "sug", icon: "envelope", t: m.first, s: L.srcTo, sel: true }, { k: "sug", icon: "envelope", t: m.to, s: L.srcTo }, ...recent("Name")], foot: "paste", tab: true };
  const mailOrder = { cutling: "shipped", step: 1, field: { text: m.order, picked: true }, values: { Name: m.first },
    cap: { icon: "envelope", html: from(m.app, m.subject) },
    rows: [{ k: "sug", icon: "envelope", t: m.order, s: q(m.quote[1].split(". ")[0] + "."), sel: true }, ...recent("Order number")], foot: "paste", tab: true };
  const chatFilled = { cutling: "shipped", step: 0, field: { text: c.first, picked: true }, values: { "Order number": c.order },
    cap: { icon: "bubble.left.fill", html: from(c.app, c.name) },
    rows: [{ k: "sug", icon: "bubble.left.fill", t: c.first, s: L.srcChat, sel: true }, { k: "sug", icon: "bubble.left.fill", t: c.name, s: L.srcChat }, ...recent("Name")], foot: "paste", tab: true };
  const chatOrder = { cutling: "shipped", step: 1, field: { text: c.order, picked: true }, values: { Name: c.first },
    cap: { icon: "bubble.left.fill", html: from(c.app, c.name) },
    rows: [{ k: "sug", icon: "bubble.left.fill", t: c.order, s: q(c.bubbles[1][1]), sel: true }, ...recent("Order number")], foot: "paste", tab: true };
  const dateToday = { cutling: "move", step: 1, values: { Name: w.first }, rows: recent("Delivery date"), foot: "paste" };
  const clock = [{ k: "sug", icon: "calendar", t: d.today, s: `${L.today} · ${d.todayDay}` }, { k: "sug", icon: "calendar", t: d.tomorrow, s: `${L.tomorrow} · ${d.tomorrowDay}` }, { k: "sug", icon: "calendar", t: d.week, s: `${L.inAWeek} · ${d.weekDay}` }];
  const dateFilled = { cutling: "move", step: 1, field: { text: w.found, picked: true }, values: { Name: w.first },
    cap: { icon: "safari", html: from(w.app, w.title) },
    rows: [{ k: "sug", icon: "safari", t: w.found, s: `${w.weekday} · ${q(w.phrase)}`, sel: true }, ...clock, ...recent("Delivery date")], foot: "paste", tab: true };
  const offer = { icon: "text.viewfinder", title: L.offerTitle, body: L.offerBody, foot: L.offerFoot, no: L.notNow, yes: L.turnOn };
  const picture = { icon: "camera.viewfinder", title: say("pictureTitle", c.app), body: say("pictureBody", c.app), no: L.notNow, yes: L.allow };
  const waiting = { cutling: "shipped", step: 0, values: { "Order number": c.order }, cap: { icon: "bubble.left.fill", html: from(c.app) }, rows: [{ k: "wait", t: L.findingName }, ...recent("Name")], foot: "paste", tab: true };
  const gaveUp = { ...waiting, rows: recent("Name") };

  // ---- iPhone states ------------------------------------------------------------------------------------------
  const cards = [{ icon: "shippingbox.fill", name: "Order shipped", sub: "Hi Name, thanks for your…", tap: true }, { icon: "calendar", name: "Move delivery", sub: "Hi Name, no problem. We’ve…" }, { icon: "banknote.fill", name: "Refund sent", sub: "Hi Name, your refund of…" }, { icon: "house.fill", name: "Shop Address", sub: "Jl. Melati 5, Bandung" }, { icon: "at", name: "Shop Email", sub: "hello@example.com" }, { icon: "phone.fill", name: "Shop Phone", sub: "+62 812 5550 100" }];
  const kbOrderToday = { sent: [["t", "…I’ve checked order "], ["now", "Order number"], ["t", ": it left…"]], keys: [...D.recent["Order number"].map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const kbOrderNew = { sent: [["t", "…I’ve checked order "], ["now", c.order], ["t", ": it left our…"]], keys: [{ t: c.order, src: "doc.on.clipboard", tick: true }, ...D.recent["Order number"].map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const kbDateToday = { sent: [["t", "…your delivery to "], ["now", "Delivery date"], ["t", ". The courier…"]], keys: [{ t: D.recent["Delivery date"][0] }, { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const dateKeys = (ticked) => [{ t: L.today, src: "calendar", tick: ticked === 0 }, { t: L.tomorrow, src: "calendar", tick: ticked === 1 }, { t: L.inAWeek, src: "calendar" }, { t: D.recent["Delivery date"][0] }, { t: L.kbPaste, icon: "doc.on.clipboard" }];
  const kbDateNew = { sent: [["t", "…your delivery to "], ["now", "Delivery date"], ["t", ". The courier…"]], keys: dateKeys(-1), ret: "insert" };
  const kbDatePicked = { sent: [["t", "…your delivery to "], ["now", d.tomorrow], ["t", ". The…"]], keys: dateKeys(1), ret: "insert" };
  const kbShared = { sent: [["t", "Hi "], ["now", c.first], ["t", ", thanks for your message. I’ve…"]], keys: [{ t: c.first, src: "square.and.arrow.up", tick: true }, { t: c.name, src: "square.and.arrow.up" }, ...D.recent.Name.slice(0, 2).map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const kbAsk = { sent: [["t", "…I’ve checked order "], ["now", "Order number"], ["t", ": it left…"]], action: { icon: "doc.on.clipboard", text: L.kbSuggestCopied }, keys: [...D.recent["Order number"].map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const found = (name, order, date) => [name && { icon: "person.fill", t: name }, order && { icon: "number", t: order }, date && { icon: "calendar", t: date }].filter(Boolean);
  const pasted = "Hi Sari, thanks for your message. I’ve checked order A-20481: it left our warehouse today and should reach you within three days.";
  const sheetMail = (copied) => P.fillSheet({ kept: L.keptNote, found: found(m.first, m.order), listTitle: "Cutlings", list: [{ cutling: "shipped", values: { Name: m.first, "Order number": m.order }, full: !copied, copied }, { cutling: "refund", values: { Name: m.first, "Order number": m.order } }, { cutling: "move", values: { Name: m.first } }] });
  const sheetShot = () => { const s = P.fillSheet({ kept: L.keptNote, shot: true, found: found(c.name, c.order, "Dec 4, 2026"), listTitle: "Cutlings", list: [{ cutling: "shipped", values: { Name: c.first, "Order number": c.order }, full: true }, { cutling: "move", values: { Name: c.first, "Delivery date": "Dec 4, 2026" }, full: true }, { cutling: "refund", values: { Name: c.first, "Order number": c.order } }] }); return s; };
  const formBefore = { cutling: "move", values: {}, chips: { Name: D.recent.Name.map((t) => ({ t })), "Delivery date": D.recent["Delivery date"].map((t) => ({ t })) } };
  const formAfter = { cutling: "move", values: { "Delivery date": d.tomorrow }, chips: { Name: D.recent.Name.map((t) => ({ t })), "Delivery date": [{ t: L.today, icon: "calendar" }, { t: L.tomorrow, icon: "calendar", on: true }, { t: L.inAWeek, icon: "calendar" }, { t: D.recent["Delivery date"][0] }] } };

  window.V1 = { L, say, q, recent, from, todayName, mailFilled, mailOrder, chatFilled, chatOrder, offer, picture, waiting, gaveUp, kbAsk, kbOrderNew, kbOrderToday, sheetMail, sheetShot, found };
  window.FLOWS = [
    { id: "mac-1-mail", title: "Mac · Replying to an email: the name and the order number are already in",
      note: "Sari wrote about order A-20481. You are in your reply, press ⌘⇧V and pick Order shipped. Today you read both off the email and type them. With suggestions the fill-in opens filled, says where from, and Return pastes.",
      tiles: [
        { badge: TODAY, say: "Both blanks are empty. You type the name, press Return, type the order number, press Return.", stage: () => macPanel(todayName) },
        { badge: NEW, say: "Both blanks are filled as the fill-in opens. The line under the text names the window that was read. Return pastes; nothing was typed.", stage: () => macScene("mail", mailFilled, { marks: true, links: [["src-name", "pill-Name"], ["src-order", "pill-Order number"]] }) },
        { badge: step("Tab, to check or change"), say: "Each blank lists what was found with the words it came from, then the values you used before. Typing replaces the selected value.", stage: () => macPanel(mailOrder) },
      ] },
    { id: "mac-2-whatsapp", title: "Mac · Replying in WhatsApp: the same, from a chat",
      note: "Budi asks about order A-20517 in WhatsApp. The name comes from the top of the chat, the number from his message. Only the conversation is read, never the list of other chats.",
      tiles: [
        { badge: TODAY, say: "Both blanks are empty, as in every app.", stage: () => macPanel(todayName) },
        { badge: NEW, say: "Filled from the chat in front. If WhatsApp shares its text, Cutling reads that; if it shares none, it reads a picture of the window (asked for separately, see First time).", stage: () => macScene("whatsapp", chatFilled, { marks: true, crop: true, links: [["src-name", "pill-Name"], ["src-order", "pill-Order number"]], notes: [{ x: 228, y: 548, t: "Only this part of the window is read" }] }) },
        { badge: step("Tab, to check or change"), say: "The order number’s row quotes the message it was found in, so a wrong guess is seen before it is sent.", stage: () => macPanel(chatOrder) },
      ] },
    { id: "mac-3-date", title: "Mac · A date from the text: “next Friday” becomes Dec 4, 2026",
      note: "A customer asks in a web helpdesk to deliver next Friday. The Delivery date blank offers the date those words mean, written out, and the clock’s dates under it.",
      tiles: [
        { badge: TODAY, say: "You work out the date and type it. Only dates typed before are offered.", stage: () => macPanel(dateToday) },
        { badge: NEW, say: "The date found in the page is filled in and shown with the words it came from. Today, Tomorrow and In a Week are always listed; they need no permission and work in every app.", stage: () => macScene("safari", dateFilled, { marks: true, links: [["src-date", "row-0"], ["src-name", "pill-Name"]] }) },
      ] },
    { id: "mac-4-first-time", title: "Mac · The first time: Cutling asks in its own words, once",
      note: "Nothing is read until the person says yes. The question appears inside the first fill-in that has a blank Cutling could fill, not as a pop-up at launch. A second, separate question covers apps that share no text.",
      tiles: [
        { badge: step("1 · The first fill-in"), say: "The question sits where the suggestions will be. Not Now leaves fill-ins as they are today and does not ask again; the switch stays in Settings.", stage: () => macPanel({ ...todayName, offer, rows: recent("Name") }) },
        { badge: step("2 · Turn On"), say: "If Accessibility is already allowed (for Paste Directly), the window is read at once and the blanks fill.", stage: () => macPanel(mailFilled) },
        { badge: step("or · Accessibility not yet allowed"), say: "The picker’s own bar asks, as it does for Paste Directly today, and opens the right page of System Settings.", stage: () => macPanel({ ...todayName, bar: { text: L.needsAccessSuggest, button: L.grant } }) },
        { badge: step("3 · An app that shares no text"), say: "Asked the first time such an app is in front, and only if the first switch is on. Allow… leads to macOS’s own Screen Recording prompt.", stage: () => macPanel({ ...todayName, cap: { icon: "bubble.left.fill", quiet: true, html: say("nothingFound", `<b>${c.app}</b>`) }, offer: picture, rows: [] }, { sysask: true }) },
      ] },
    { id: "mac-5-nothing-found", title: "Mac · Nothing found, an app that is never read, and switched off",
      note: "When there is nothing to offer, the fill-in is today’s fill-in. One quiet line says why, in the place the source line would be, so nothing moves.",
      tiles: [
        { badge: step("Nothing found"), say: "The window was read and holds no name or order number. Recent values are listed as today.", stage: () => macPanel({ ...todayName, cap: { icon: "text.viewfinder", quiet: true, html: say("nothingFound", `<b>${D.notes.app}</b>`) } }) },
        { badge: step("Never read"), say: "Password managers are on the Never Read list from the start, and password fields are skipped in every app.", stage: () => macPanel({ ...todayName, cap: { icon: "lock.fill", quiet: true, html: say("neverRead", `<b>${D.never.app}</b>`) } }) },
        { badge: step("Switched off"), say: "With the switch off there is no line at all: exactly today’s fill-in.", stage: () => macPanel(todayName) },
      ] },
    { id: "mac-6-slow-model", title: "Mac · When finding the name is slow",
      note: "Numbers, dates, emails and phones are found by rules in under a second. A name in running text needs Apple’s on-device model, measured at 2 to 5 seconds. The fill-in never waits for it.",
      tiles: [
        { badge: step("At once"), say: "The order number is in. The name’s row says it is being looked for; you can type, pick a recent name or press Return meanwhile.", stage: () => macPanel(waiting) },
        { badge: step("2 to 5 seconds later"), say: "The name arrives as a row and, if you have not typed, fills the field selected. Nothing already on screen moves.", stage: () => macPanel(chatFilled) },
        { badge: step("After 8 seconds, or no Apple Intelligence"), say: "The waiting row leaves quietly. What the rules found stays filled; the name is yours to type.", stage: () => macPanel(gaveUp) },
      ] },
    { id: "mac-7-dark", title: "Mac · Dark",
      note: "The same states on the picker’s dark colours.",
      tiles: [
        { badge: NEW, say: "Filled from Mail.", stage: () => macPanel(mailFilled, { theme: "dark" }) },
        { badge: step("Tab, to check or change"), say: "The order number with the sentence it came from.", stage: () => macPanel(mailOrder, { theme: "dark" }) },
        { badge: step("Nothing found"), say: "The quiet line.", stage: () => macPanel({ ...todayName, cap: { icon: "text.viewfinder", quiet: true, html: say("nothingFound", `<b>${D.notes.app}</b>`) } }, { theme: "dark" }) },
      ] },
    { id: "settings", title: "Settings · What is read, in plain words, with a switch beside each",
      note: "Every source has its own switch and its own sentence. The Mac section sits in Cutling’s Settings (the window’s look is card ASG272’s); the iPhone section is a page of the app’s Settings.",
      tiles: [
        { badge: step("Mac"), say: "Suggest from the App in Front is off until the person turns it on from the first fill-in. Read Windows That Share No Text is a second switch, off by default.", stage: () => macSettings({ rows: [{ t: L.setFront, on: true, note: L.setFrontNote }, { t: L.setPicture, on: false, note: L.setPictureNote }, { t: L.setCopied, on: true }, { t: L.setModel, on: true, note: L.setModelNote }], never: D.neverList, neverNote: L.setNeverNote }) },
        { badge: step("iPhone"), say: "The iPhone has no way to read the app in front, so its switches are dates, copied text, and what the person shares.", stage: () => phone({ under: "chat", sheet: P.iosSettings({ rows: [{ t: L.setDates, on: true }, { t: L.setCopied, on: true, note: L.setCopiedNotePhone }, { t: L.setShared, on: true, note: L.setSharedNote }, { t: L.setModel, on: true, note: L.setModelNote }] }), sheetTop: 64 }) },
      ] },
    { id: "editor-blank-kind", title: "Editor · A blank knows what it wants",
      note: "Cutling works out the kind from the blank’s name (Name, Order number, Delivery date…) in the person’s language. The person can set it, or set Nothing for a blank that should never be suggested.",
      tiles: [
        { badge: TODAY, say: "A blank has a name and choices.", stage: () => phone({ under: "chat", sheet: P.editorSheet({ label: "Order number" }), sheetTop: 300 }) },
        { badge: NEW, say: "One new row. Automatic shows what Cutling took the name to mean.", stage: () => phone({ under: "chat", sheet: P.editorSheet({ label: "Order number", suggest: true, auto: true, kind: "order" }), sheetTop: 300 }) },
        { badge: step("The menu"), say: "Seven kinds and Nothing, each with an example.", stage: () => { const menu = P.kindMenu("auto"); menu.x = 130; menu.y = 330; menu.style.width = "286px"; return phone({ under: "chat", sheet: P.editorSheet({ label: "Order number", suggest: true, auto: true, kind: "order" }), sheetTop: 300, menu }); } },
      ] },
    { id: "iphone-1-dates", title: "iPhone keyboard · A date blank offers Today, Tomorrow and In a Week",
      note: "No permission and no Full Access needed. The keys are Cutling’s own value keys with a small green mark; nothing else on the keyboard changes.",
      tiles: [
        { badge: TODAY, say: "A date is typed on your own keyboard, or picked from dates typed before.", stage: () => phone({ kb: kbDateToday }) },
        { badge: NEW, say: "The clock’s dates come first, each with a small calendar mark, then the dates typed before.", stage: () => phone({ kb: kbDateNew }) },
        { badge: step("Tap Tomorrow"), say: "The bar shows the date as it will be typed; the green key inserts.", stage: () => phone({ kb: kbDatePicked, taps: [{ x: 262, y: 742 }] }) },
      ] },
    { id: "iphone-2-copied-message", title: "iPhone keyboard · Copy the customer’s message, and its order number is offered",
      note: "iOS shows a keyboard only the text field it types into, never the chat above it or who it is with. So on iPhone the context is what the person copies or shares. Needs Full Access, which Paste already uses.",
      tiles: [
        { badge: step("1 · Copy the message"), say: "The usual long-press and Copy.", stage: () => phone({ picked: 1, emenu: { x: 30, y: 684, items: ["Copy", "Reply", "More…"], on: "Copy" } }) },
        { badge: TODAY, say: "The blank offers numbers used before. Paste would put in the whole message.", stage: () => phone({ kb: kbOrderToday }) },
        { badge: NEW, say: "The number found in the copied message is first, ticked and already in the sentence. The green key inserts.", stage: () => phone({ kb: kbOrderNew, marks: true }) },
      ] },
    { id: "iphone-3-share-text", title: "iPhone · Select the message, Share, Fill a Cutling",
      note: "From any app: select text, tap Share, choose Fill a Cutling. Cutling reads what was shared on the iPhone, fills the cutlings whose blanks it fits, and copies the finished reply.",
      tiles: [
        { badge: step("1 · Select and Share"), say: "The system’s own menu.", stage: () => phone({ under: "mail", selected: true, emenu: { x: 110, y: 420, items: ["Copy", "Look Up", "Share…"], on: "Share…" } }) },
        { badge: step("2 · Fill a Cutling"), say: "Cutling’s second entry in the share sheet (today it is a duplicate of Add to Cutling).", stage: () => phone({ under: "mail", selected: true, share: { title: "Hi, I ordered a rice cooker on…", kind: "Plain Text" } }) },
        { badge: NEW, say: "What was found, then every cutling it fits, already filled. Copy when nothing is missing; a row with a blank left opens the fill-in for the rest.", stage: () => phone({ under: "mail", sheet: sheetMail(false), sheetTop: 64, taps: [{ x: 404, y: 322 }] }) },
        { badge: step("3 · Paste"), say: "Back in the reply, paste. The same values are offered in the Cutling keyboard for 10 minutes.", stage: () => phone({ under: "mail", compose: pasted }) },
      ] },
    { id: "iphone-4-screenshot", title: "iPhone · From a screenshot of the chat, then in the keyboard",
      note: "Where text cannot be selected (a chat header, a picture, a locked-down app), a screenshot works: Live Text reads it on the iPhone. What was found is then waiting in the Cutling keyboard.",
      tiles: [
        { badge: step("1 · Screenshot, Share"), say: "Take a screenshot, tap its thumbnail, tap Share, choose Fill a Cutling.", stage: () => phone({ thumb: true }) },
        { badge: NEW, say: "The name from the top of the chat, the order number and the date, read from the picture. The picture is not kept.", stage: () => phone({ sheet: sheetShot(), sheetTop: 64 }) },
        { badge: step("2 · Back in the chat"), say: "Tap Order shipped in the Cutling keyboard: the blanks are filled from what was shared (the share mark). The green key inserts.", stage: () => phone({ kb: kbShared }) },
      ] },
    { id: "iphone-5-first-time-nothing", title: "iPhone keyboard · The first time, and when nothing is found",
      note: "Reading copied text for suggestions is new, so it is asked once, in place, with one key. When nothing is found the keyboard is exactly today’s.",
      tiles: [
        { badge: step("First time"), say: "A second green key under Type with Your Keyboard. It appears only when something was copied; tapping it turns the setting on.", stage: () => phone({ kb: kbAsk }) },
        { badge: step("After the tap"), say: "The key is gone for good and the found number takes its place among the values.", stage: () => phone({ kb: kbOrderNew }) },
        { badge: step("Nothing found"), say: "Recent values and Paste, as today. No message, no empty key.", stage: () => phone({ kb: kbOrderToday }) },
        { badge: step("Fill a Cutling, nothing found"), say: "The share sheet says so in one line.", stage: () => phone({ sheet: P.fillSheet({ none: true }), sheetTop: 560 }) },
      ] },
    { id: "iphone-6-app-form", title: "iPhone app · The fill-in sheet offers the same values as chips",
      note: "Tapping a card with blanks in the app opens today’s sheet. Suggestions join the chip row in front of the recent values, with the same marks as on the keyboard.",
      tiles: [
        { badge: TODAY, say: "Chips hold the values used before.", stage: () => phone({ sheet: P.formSheet(formBefore), sheetTop: 64 }) },
        { badge: NEW, say: "A Date blank gains Today, Tomorrow and In a Week. Tomorrow is tapped here: the field and the preview show the date.", stage: () => phone({ sheet: P.formSheet(formAfter), sheetTop: 64 }) },
      ] },
    { id: "alternatives", title: "Three ways to be bold: A is recommended",
      note: "The same moment, three behaviours. A fills what it is sure of and stops once for a look. B only offers. C does not stop at all.",
      tiles: [
        { badge: ["new", "A · Fills, shows where from, one Return"], say: S.directions.A.note + " A wrong guess is caught by the one look before Return.", stage: () => macPanel(mailFilled) },
        { badge: step("B · Offers only"), say: S.directions.B.note + " Safe, and slower than it needs to be when Cutling is plainly right.", stage: () => macPanel({ ...todayName, cap: { icon: "envelope", html: from(m.app, m.subject) }, rows: [{ k: "sug", icon: "envelope", t: m.first, s: L.srcTo }, { k: "sug", icon: "envelope", t: m.to, s: L.srcTo }, ...recent("Name")] }) },
        { badge: step("C · Fills and pastes at once"), say: S.directions.C.note + " Fastest, and a wrong name can be sent before it is seen.", stage: () => macScene("mail", null, { pasted, undo: true }) },
      ] },
  ];
  window.FLOWS.forEach((f) => { f.strings = L; });
})();
