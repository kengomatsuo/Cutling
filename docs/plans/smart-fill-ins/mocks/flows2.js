// Version 2 of the explanation and consent flow, after the consent research (docs/research/fill-in-consent), the
// engineering review (../engineering-review.md) and the three user tests (../user-tests). Each picture sets the first
// version (Before) beside the redesign (After). Words come from spec.json: `strings` for After, `stringsV1` for Before.
(function () {
  const S = window.SPEC, D = S.seed, L = { ...S.strings, ...S.stringsV2 }, P = window.PRODUCT, V = window.V1, { macScene, macPanel, macSettings, lineCatalogue, sysStage, phone } = window.SCENE;
  const fill = P.fill, q = V.q, recent = V.recent;
  const BEFORE = ["old", "Before · first version"], after = (t) => ["new", t ? `After · ${t}` : "After"];
  const m = D.mail, c = D.chat, b = (t) => `<b>${t}</b>`;
  const side = [["Budi Santoso", "My order A-20517 still hasn’t…"], ["Dian Pratiwi", "Order A-20388 received, thank you", "A-20388"], ["Rina Kusuma", "Is the blue one in stock?"], ["Pak Hendra", "Transfer sent this morning"], ["Maya", "See you Saturday"], ["Toko Sejahtera", "Invoice attached"]];

  // ---- Mac: the cards ----------------------------------------------------------------------------------------
  const question = { icon: "text.viewfinder", title: L.offerTitle, body: L.offerBody, foot: L.offerFoot, no: L.notNow, yes: L.turnOn };
  const axNext = { icon: "gearshape", title: L.axNextTitle, body: L.axNextBody, yes: L.continue };
  const pictureQ = { icon: "camera.viewfinder", title: fill(L.pictureTitle, c.app), body: fill(L.pictureBody, c.app), foot: L.pictureFoot, no: L.notNow, yes: L.turnOn };
  const srNext = { icon: "gearshape", title: L.srNextTitle, body: L.srNextBody, yes: L.continue };
  const storeQ = { icon: "camera.viewfinder", title: L.storeTitle, body: L.storeBody, foot: L.pictureFoot, no: L.notNow, yes: L.turnOn };
  const base = V.todayName;
  const line = {
    text: { icon: "envelope", html: `${fill(L.from, b(m.app))} · ${P.esc(m.subject)}` },
    picture: { icon: "camera.viewfinder", html: fill(L.fromPicture, b(c.app)) },
    nothing: { icon: "text.viewfinder", quiet: true, html: fill(L.nothingFound, b(D.notes.app)) },
    never: { icon: "lock.fill", quiet: true, html: fill(L.neverRead, b(D.never.app)) },
    off: { icon: "text.viewfinder", quiet: true, html: L.offLine, link: L.settingsLink },
    access: { icon: "exclamationmark.triangle.fill", quiet: true, html: L.needsAccess, link: L.openSystemSettings },
    recording: { icon: "exclamationmark.triangle.fill", quiet: true, html: L.needsRecording, link: L.openSystemSettings },
    reopen: { icon: "arrow.triangle.2.circlepath", quiet: true, html: L.reopenLine, link: L.reopen },
    warming: { spin: true, html: L.warming },
    reading: { spin: true, html: fill(L.reading, b(c.app)) },
  };
  // From a picture: listed, never filled. The second name is from the chat list, and its row says so.
  const pictureNames = { cutling: "shipped", step: 0, values: {}, cap: line.picture,
    rows: [{ k: "sug", icon: "camera.viewfinder", t: c.first, s: q(c.name) }, { k: "sug", icon: "camera.viewfinder", t: "Dian", s: q("Dian Pratiwi") }, { k: "sug", icon: "camera.viewfinder", t: "Rina", s: q("Rina Kusuma") }, ...recent("Name")], foot: "next" };
  const pictureOrders = { cutling: "shipped", step: 1, values: { Name: c.first }, cap: line.picture,
    rows: [{ k: "sug", icon: "camera.viewfinder", t: c.order, s: q(c.bubbles[1][1]) }, { k: "sug", icon: "camera.viewfinder", t: "A-20388", s: q("Dian Pratiwi Order A-20388 received, thank you") }, ...recent("Order number")], foot: "paste" };
  const pictureOrdersPicked = { ...pictureOrders, field: { text: c.order, picked: true }, rows: pictureOrders.rows.map((r, i) => (i === 0 ? { ...r, sel: true } : r)) };
  const lateRow = { ...V.waiting, cap: { icon: "bubble.left.fill", html: fill(L.from, b(c.app)) }, rows: [{ k: "sug", icon: "bubble.left.fill", t: c.first, s: L.srcChat }, { k: "sug", icon: "bubble.left.fill", t: c.name, s: L.srcChat }, ...recent("Name")] };

  // ---- Settings ------------------------------------------------------------------------------------------------
  const L1 = V.L;
  const setV1 = { rows: [{ t: L1.setFront, on: true, note: L1.setFrontNote }, { t: L1.setPicture, on: false, note: L1.setPictureNote }, { t: L1.setCopied, on: true }, { t: L1.setModel, on: true, note: L1.setModelNote }], never: D.neverList, neverNote: L1.setNeverNote };
  const direct = (front, extra) => ({ rows: [{ t: L.setFront, on: front, note: L.setFrontNote, ...extra }, { t: L.setPicture, on: false, note: L.setPictureNote }, { t: L.setCopied, on: true, note: L.setCopiedNote }, { t: L.setModel, on: true, note: L.setModelNote }], foot: L.setChromeNote, never: D.neverList, neverNote: L.setNeverNote });
  const store = { rows: [{ t: L.setStore, on: false, note: L.setStoreNote }, { t: L.setCopied, on: true, note: L.setCopiedNote }, { t: L.setModel, on: true, note: L.setModelNote }], never: D.neverList, neverNote: L.setNeverNoteStore };
  const phoneV1 = { rows: [{ t: L1.setDates, on: true }, { t: L1.setCopied, on: true, note: L1.setCopiedNotePhone }, { t: L1.setShared, on: true, note: L1.setSharedNote }, { t: L1.setModel, on: true, note: L1.setModelNote }] };
  const phoneV2 = { rows: [{ t: L.setDates, on: true }, { t: L.setLookAuto, on: false, note: L.setLookAutoNote }, { t: L.setShared, on: false, note: L.setSharedNote }, { t: L.setModel, on: true, note: L.setModelNotePhone }] };

  // ---- iPhone ----------------------------------------------------------------------------------------------------
  const orderSent = [["t", "…I’ve checked order "], ["now", "Order number"], ["t", ": it left…"]];
  const orderKeys = [...D.recent["Order number"].map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }];
  const kbLook = { sent: orderSent, action: { icon: "doc.on.clipboard", text: L.kbLook }, keys: orderKeys, ret: "insert" };
  const kbNone = { sent: orderSent, action: { icon: "doc.on.clipboard", text: L.kbLookNone, quiet: true }, keys: orderKeys, ret: "insert" };
  const kbNoAccess = { sent: orderSent, keys: D.recent["Order number"].map((t) => ({ t })), ret: "insert" };
  const list = (who, order, copied) => [{ cutling: "shipped", values: { Name: who, "Order number": order }, full: !copied, copied }, { cutling: "refund", values: { Name: who, "Order number": order } }, { cutling: "move", values: { Name: who } }];
  const sheetText = () => P.fillSheet({ line: L.sheetLine, found: V.found(m.first, m.order), listTitle: "Cutlings", list: list(m.first, m.order), offer: { t: L.sheetOffer, on: false, note: L.sheetOfferNote } });
  const sheetShot = () => P.fillSheet({ line: L.sheetLine, shot: true, found: V.found(c.name, c.order, "Dec 4, 2026"), listTitle: "Cutlings", list: [{ cutling: "shipped", values: { Name: c.first, "Order number": c.order }, full: true }, { cutling: "move", values: { Name: c.first, "Delivery date": "Dec 4, 2026" }, full: true }], offer: { t: L.sheetOffer, on: true, note: L.sheetOfferNote }, extra: L.sheetPhotos });

  const catalogue = [
    { cap: line.text, when: "Text the app shared was read (direct download). One sure value per blank is filled." },
    { cap: line.picture, when: "A picture of the window was read. Values are listed, never filled." },
    { cap: line.nothing, when: "Read; nothing of a kind the blanks want." },
    { cap: line.never, when: "The app is on the Never Read list, or a password field had the cursor. Nothing was read." },
    { cap: line.off, when: "Only in the fill-in where Not Now was pressed." },
    { cap: line.access, when: "Switch on; Accessibility never granted, denied, or revoked." },
    { cap: line.recording, when: "Picture switch on; Screen Recording denied or revoked, and the app in front shares no text." },
    { cap: line.reopen, when: "Screen Recording turned on; macOS has not reopened Cutling yet." },
    { cap: line.warming, when: "First picture read after turning it on. The fill-in works meanwhile." },
    { cap: line.reading, when: "A picture is being read (about a second), or Chrome’s first read (about three)." },
    { when: "The feature is off, or no blank has a known kind. Exactly today’s fill-in." },
  ];
  const mine = [
    { id: "v2-01-mac-first-question", title: "Mac, direct download · The first fill-in asks, in words that are true",
      note: "Where and when it asks has not changed: inside the first fill-in that has a blank Cutling could fill, never at launch. The words have. They now say when it reads (when a fill-in opens), where (on this Mac, in bold), what happens to what was read, and where the off switch is.",
      tiles: [
        { badge: BEFORE, say: "“Nothing is kept or sent” and “Password fields are never read” both promised more than the build can keep. “When you opened it” meant every time the picker opens.", stage: () => macPanel({ ...base, offer: V.offer, rows: recent("Name") }) },
        { badge: after("the question"), say: "7 words, then 35, then one line for the exception and the way out. “Fields marked as passwords”: a site that does not mark its field cannot be skipped. A value taken from a suggestion is no longer remembered, so “isn’t saved” holds.", stage: () => macPanel({ ...base, offer: question, rows: recent("Name") }) },
        { badge: after("Not Now"), say: "The card never comes back. For the rest of this one fill-in the line says where the switch is, because people who say no need to know they can change it later. Later fill-ins show nothing.", stage: () => macPanel({ ...base, cap: line.off }) },
        { badge: after("Turn On, Accessibility already on"), say: "Read at once; the fill-in fills. The question is still asked on a Mac that already allowed Accessibility for Paste Directly, because that grant was explained as “does not read other apps”.", stage: () => macPanel(V.mailFilled) },
      ] },
    { id: "v2-02-mac-accessibility-handoff", title: "Mac, direct download · Through macOS’s Accessibility prompt and back",
      note: "The three testers all stopped at the word Accessibility, and macOS itself says only that Cutling wants to control the computer. So Cutling says what macOS is about to say and why, before it says it, and the fill-in is still there afterwards.",
      tiles: [
        { badge: BEFORE, say: "A bar with Grant…: no word on what macOS would ask or why. Clicking the system prompt closed the picker and the half-filled reply was lost.", stage: () => macPanel({ ...base, bar: { text: V.L.needsAccessSuggest, button: V.L.grant } }) },
        { badge: after("1 · what macOS will ask"), say: "Shown only when Accessibility is not yet on. One button, as Apple asks of a screen that leads into its prompt. Esc and Back still leave.", stage: () => macPanel({ ...base, offer: axNext, rows: [] }) },
        { badge: after("2 · macOS"), say: "macOS’s own prompt, then System Settings. Clicking them closes the picker, so Cutling saved the fill-in first.", stage: () => sysStage([{ t: "macOS’s own prompt appears here", s: "Apple’s words (it speaks of controlling this computer) and Apple’s buttons." }, { t: "System Settings › Privacy & Security › Accessibility", s: "The person turns on Cutling in the list." }, { t: "Back in the reply", s: "They press ⌘⇧V again." }]) },
        { badge: after("3 · back, ⌘⇧V"), say: "The same fill-in reopens (kept 10 minutes), now filled. The line names what was read.", stage: () => macPanel(V.mailFilled) },
        { badge: after("or · not turned on"), say: "No second card and no bar. The line says what is missing and links to the right page. It shows only in fill-ins that could use it.", stage: () => macPanel({ ...base, cap: line.access }) },
      ] },
    { id: "v2-03-mac-picture-question", title: "Mac, direct download · An app that shares no text: a separate question",
      note: "Reading a picture of a window is a bigger step than reading text, so it has its own question, asked once, the first time such an app is in front, and only if the first switch is on. The button is never Allow: that word is Apple’s.",
      tiles: [
        { badge: BEFORE, say: "“Delete the picture at once” cannot be proved, “Allow…” sits before Apple’s own prompt, and nothing said that macOS would warn about the whole screen, ask to reopen Cutling, and ask again later.", stage: () => macPanel({ ...base, cap: { icon: "bubble.left.fill", quiet: true, html: fill(V.L.nothingFound, b(c.app)) }, offer: V.picture, rows: [] }, { sysask: true }) },
        { badge: after("the question"), say: "What it gets the person, what is taken (one picture, of that window), where it is read, what happens to the picture. It lists what it finds; it does not fill.", stage: () => macPanel({ ...base, cap: { icon: "bubble.left.fill", quiet: true, html: fill(L.nothingFound, b(c.app)) }, offer: pictureQ, rows: [] }) },
        { badge: after("what macOS will ask"), say: "macOS’s name for it, its whole-screen warning, the reopen and the monthly ask, each said first in Cutling’s words. The reopen and “each month” are confirmed on a real Mac before these words ship (card SF0).", stage: () => macPanel({ ...base, cap: { icon: "bubble.left.fill", quiet: true, html: fill(L.nothingFound, b(c.app)) }, offer: srNext, rows: [] }) },
      ] },
    { id: "v2-04-mac-picture-return", title: "Mac · Coming back from the Screen Recording prompt",
      note: "macOS sends the person to System Settings and then asks to quit and reopen Cutling. The fill-in is saved across all of it. Reading pictures needs about two minutes to get ready, once; Cutling says so and never makes the fill-in wait.",
      tiles: [
        { badge: BEFORE, say: "Not drawn in the first version: the reply was lost at the prompt, and nothing covered the reopen or the first slow read.", stage: () => macPanel(base) },
        { badge: after("macOS"), say: "Apple’s steps, in order. Cutling saved the fill-in before the first.", stage: () => sysStage([{ t: "macOS’s own prompt appears here", s: "Apple’s words (it speaks of recording the screen and system audio) and Apple’s buttons." }, { t: "System Settings › Privacy & Security › Screen & System Audio Recording", s: "The person turns on Cutling in the list." }, { t: "macOS asks to quit and reopen Cutling", s: "Now, or Later." }]) },
        { badge: after("turned on, not reopened"), say: "If the person chose Later on macOS’s reopen, the line offers it. Reopen saves the fill-in and relaunches.", stage: () => macPanel({ ...base, cap: line.reopen }) },
        { badge: after("reopened, getting ready"), say: "The restored fill-in, usable as it is. The first picture read needs about two minutes of preparation, once.", stage: () => macPanel({ ...base, cap: line.warming }) },
        { badge: after("ready"), say: "Names found in the picture are listed with the words beside each. Nothing is filled: ↓ and Return take a row.", stage: () => macPanel(pictureNames) },
      ] },
    { id: "v2-05-mac-app-store-build", title: "Mac App Store build · Its own question, because a picture is its only way to read",
      note: "The App Store build cannot read other apps’ text (Apple does not allow it in the sandbox). In the first version it could never be asked at all. If card SF0 proves the picture route works there, this is its one question; if not, this build shows no question and offers dates and copied text only.",
      tiles: [
        { badge: BEFORE, say: "No way in: the picture question appeared “only if the first switch is on”, and that switch does not exist in this build.", stage: () => macPanel(base) },
        { badge: after("the question"), say: "The same card shape, with this build’s own true words: a picture, read on this Mac, listed. No promise about password fields here, because a picture cannot tell; the Never Read list is what holds.", stage: () => macPanel({ ...base, offer: storeQ, rows: recent("Name") }) },
        { badge: after("what macOS will ask"), say: "The same hand-off as the direct download’s second question.", stage: () => macPanel({ ...base, offer: srNext, rows: recent("Name") }) },
        { badge: after("from then on"), say: "Values are listed, never filled, with the words they were found beside. ↓ and Return take a row.", stage: () => macPanel(pictureNames) },
      ] },
    { id: "v2-06-mac-whatsapp", title: "Mac · WhatsApp again: filled from text, only listed from a picture",
      note: "The first version promised “only the conversation is read, never the list of other chats” on both routes. That is true only when the app shares its text. A picture holds the whole window, so another customer’s order number can be in it. From a picture Cutling therefore never fills a blank: it lists, and each row shows the words it came from.",
      tiles: [
        { badge: BEFORE, say: "Filled from the chat, with a promise the picture route cannot keep.", stage: () => macScene("whatsapp", V.chatFilled, { marks: true, crop: true, links: [["src-name", "pill-Name"], ["src-order", "pill-Order number"]], notes: [{ x: 228, y: 548, t: "Only this part of the window is read" }] }) },
        { badge: after("from a picture"), say: "The line says a picture was read. Two order numbers were in it; the second row’s words show it belongs to another chat. Nothing was filled when the fill-in opened: here the person has pressed ↓ once, and Return takes that row.", stage: () => macScene("whatsapp", pictureOrdersPicked, { marks: true, side, cropAll: true, links: [["src-order", "row-0"], ["src-side", "row-1"]], notes: [{ x: 40, y: 548, t: "The picture is the whole window" }] }) },
      ] },
    { id: "v2-07-mac-line-states", title: "Mac · The line under the text: every state, with denial and revocation",
      note: "One line, always in the same place and the same height, is where Cutling says what it read, why it read nothing, or what is missing. No bars, no alerts, nothing outside a fill-in that could use it.",
      tiles: [
        { badge: BEFORE, say: "Four states: read, nothing found, never read, off. A denied or revoked permission had the bar, or silence.", stage: () => macPanel({ ...base, cap: { icon: "text.viewfinder", quiet: true, html: fill(V.L.nothingFound, b(D.notes.app)) } }) },
        { badge: after("all eleven"), say: "Each state and when it shows. A link at the end of the line does the one thing that fixes it.", stage: () => lineCatalogue(catalogue) },
        { badge: after("revoked later"), say: "Accessibility switched off in System Settings while Cutling runs: the next fill-in says so in the line, until it is fixed or the switch is turned off.", stage: () => macPanel({ ...base, cap: line.access }) },
      ] },
    { id: "v2-08-mac-late-name", title: "Mac · A name that arrives late never fills the field",
      note: "A tester who answers customers all day: a name is the first thing that can go to the wrong person, so a guess must never land in a field she has not touched. A value found after the fill-in opened is now only ever a row.",
      tiles: [
        { badge: BEFORE, say: "The name arrived 2 to 5 seconds later and filled the field, selected, if nothing had been typed.", stage: () => macPanel(V.chatFilled) },
        { badge: after(), say: "The rows appear above the recent values; the field stays as it was. ↓ and Return take one.", stage: () => macPanel(lateRow) },
      ] },
    { id: "v2-09-settings-mac", title: "Settings on the Mac · Off until turned on, one true sentence per switch, per build",
      note: "The first picture drew the main switch on while its caption said off, and two testers noticed. Settings is drawn here as it is before anyone has said yes. Each build has only the switches it can honour.",
      tiles: [
        { badge: BEFORE, say: "“Nothing is saved, and nothing leaves it”, “deletes the picture”, “never reads password fields”: each too strong.", stage: () => macSettings(setV1) },
        { badge: after("direct download"), say: "Off by default. When, what, where and what becomes of it, in under 30 words each. Apple Intelligence says whether anything is sent or trained. Chrome’s side effect is stated.", stage: () => macSettings(direct(false)) },
        { badge: after("App Store build"), say: "One switch for its one route, named for what it does. No text-reading switch exists here.", stage: () => macSettings(store) },
        { badge: after("on, but macOS says no"), say: "The switch stays where the person put it and says what is missing, with the link, and the one fix for a grant that shows on and does not work.", stage: () => macSettings(direct(true, { status: L.setAccessOff, link: L.openSystemSettings, help: L.setStale })) },
      ] },
    { id: "v2-10-settings-iphone", title: "Settings on the iPhone · Nothing looks at copied or shared text until asked",
      note: "Testers asked what Full Access lets the keyboard do, and what happens to shared values after 10 minutes. Both automatic sources are now off until the person turns them on, and each sentence says what is stored and where.",
      tiles: [
        { badge: BEFORE, say: "Copied text and shared values drawn on; “then forgotten” promised a deletion iOS does not let the keyboard perform.", stage: () => phone({ under: "chat", sheet: P.iosSettings(phoneV1), sheetTop: 64 }) },
        { badge: after(), say: "Dates need nothing. Copied text is looked at only on a tap unless this is turned on. Shared values are stored only if the person asks, in Fill a Cutling. The names line says nothing goes to Apple.", stage: () => phone({ under: "chat", sheet: P.iosSettings(phoneV2), sheetTop: 64 }) },
      ] },
    { id: "v2-11-iphone-copied-text", title: "iPhone keyboard · Copied text is looked at when you tap, not before",
      note: "The first version put a key that switched a standing setting on, and all three testers said they would not press a key that turns on something they do not understand. Now the key does one thing, once: it looks in what was just copied, the way Paste pastes it.",
      tiles: [
        { badge: BEFORE, say: "“Suggest from Copied Text” turned a setting on for good; from then on every fill-in read the clipboard as it opened.", stage: () => phone({ kb: V.kbAsk }) },
        { badge: after("the key"), say: "Shown when something is copied. Its words say what a tap does. No setting changes.", stage: () => phone({ kb: kbLook, taps: [{ x: 392, y: 742 }] }) },
        { badge: after("tapped, found"), say: "The number in the copied message, ticked and in the sentence, with the clipboard mark. The green key inserts.", stage: () => phone({ kb: V.kbOrderNew, marks: true }) },
        { badge: after("tapped, nothing"), say: "The key says so, for this fill-in only. Recent values and Paste as today.", stage: () => phone({ kb: kbNone }) },
        { badge: after("no Full Access"), say: "No key and no Paste, as today. Dates and typed values still work.", stage: () => phone({ kb: kbNoAccess }) },
      ] },
    { id: "v2-12-iphone-fill-a-cutling", title: "iPhone · Fill a Cutling says what it keeps, and asks before keeping anything",
      note: "Testers asked where shared values sit for those 10 minutes and whether a screenshot is really gone. The sheet now says, every time, that it reads on the iPhone and keeps no copy; storing values for the keyboard is a switch the person turns on here; and it says plainly that the screenshot itself stays in Photos.",
      tiles: [
        { badge: BEFORE, say: "Values were stored for the keyboard without asking, behind a footnote.", stage: () => phone({ under: "mail", sheet: V.sheetMail(false), sheetTop: 64 }) },
        { badge: after("shared text"), say: "One line under the title, every time. The keyboard hand-off is a switch, off until the person turns it on, with what is stored and for how long.", stage: () => phone({ under: "mail", sheet: sheetText(), sheetTop: 64 }) },
        { badge: after("a screenshot"), say: "The same, with the switch on here, and the one thing Cutling cannot do for the person: the screenshot is theirs to delete.", stage: () => phone({ sheet: sheetShot(), sheetTop: 64 }) },
        { badge: after("nothing found"), say: "The line and one sentence.", stage: () => phone({ sheet: P.fillSheet({ none: true, line: L.sheetLine }), sheetTop: 500 }) },
      ] },
  ];
  mine.forEach((f) => { f.strings = L; });
  window.FLOWS.push(...mine);
  window.V2 = { L, base, question, axNext, pictureQ, srNext, storeQ, line, catalogue, direct, store, phoneV2, kbNone, sheetText, sheetShot };
})();
