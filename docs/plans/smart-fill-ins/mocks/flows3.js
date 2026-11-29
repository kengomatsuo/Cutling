// Version 3: the owner's cut. Text that repeats on every use to reassure or explain is gone; the explanation lives
// once, in the first fill-in's question, and in Settings; the line under the text stays because it carries data.
// Each picture sets version 2 (Before, drawn with spec.json stringsV2) beside version 3 (After, spec.json strings).
(function () {
  const S = window.SPEC, D = S.seed, L = S.strings, P = window.PRODUCT, V = window.V2, V1 = window.V1, { macPanel, macSettings, lineCatalogue, phone } = window.SCENE;
  const fill = P.fill, recent = V1.recent, b = (t) => `<b>${t}</b>`;
  const before = (t) => ["old", t ? `Before · ${t}` : "Before · version 2"], after = (t) => ["new", t ? `After · ${t}` : "After"];
  const old = (say, stage, label) => ({ badge: before(label), say, stage, strings: V.L });
  const m = D.mail, c = D.chat, base = V.base;

  // ---- Mac: the cards, version 3 --------------------------------------------------------------------------------
  const question = { icon: "text.viewfinder", title: L.offerTitle, body: L.offerBody, foot: L.offerFoot, no: L.notNow, yes: L.turnOn };
  const axNext = { icon: "gearshape", title: L.axNextTitle, body: L.axNextBody, yes: L.continue };
  const pictureQ = { icon: "camera.viewfinder", title: fill(L.pictureTitle, c.app), body: fill(L.pictureBody, c.app), foot: L.pictureFoot, no: L.notNow, yes: L.turnOn };
  const storeQ = { icon: "camera.viewfinder", title: L.storeTitle, body: L.storeBody, foot: L.pictureFoot, no: L.notNow, yes: L.turnOn };
  const quietApp = (text) => ({ icon: "bubble.left.fill", quiet: true, html: fill(text, b(c.app)) });
  const line = {
    text: V.line.text, picture: V.line.picture,
    nothing: { icon: "text.viewfinder", quiet: true, html: fill(L.nothingFound, b(D.notes.app)) },
    off: V.line.off, access: V.line.access,
    recording: { icon: "exclamationmark.triangle.fill", quiet: true, html: L.needsRecording, link: L.openSystemSettings },
    reopen: { icon: "arrow.triangle.2.circlepath", quiet: true, html: L.reopenLine, link: L.reopen },
    warming: { spin: true, html: L.warming },
    reading: V.line.reading,
  };
  const catalogue = [
    { cap: line.text, when: "Text the app shared was read. Data: which app, which window." },
    { cap: line.picture, when: "A picture was read. Data: which app, and that values are only listed." },
    { cap: line.nothing, when: "Read, nothing of a wanted kind. Data: which app was read." },
    { cap: line.off, when: "Once, in the fill-in where Not Now was pressed." },
    { cap: line.access, when: "Switch on; Accessibility missing, denied or revoked. The link fixes it." },
    { cap: line.recording, when: "Picture switch on; Screen Recording missing or revoked. The link fixes it." },
    { cap: line.reopen, when: "Screen Recording turned on; Cutling not yet reopened. The link does it." },
    { cap: line.warming, when: "First picture read. A wait the person cannot guess." },
    { cap: line.reading, when: "A read in progress." },
    { when: "Feature off, no blank of a known kind, or an app on the Never Read list: exactly today’s fill-in." },
  ];

  // ---- Settings, version 3 -------------------------------------------------------------------------------------
  const direct = (front, extra) => ({ rows: [{ t: L.setFront, on: front, note: L.setFrontNote, ...extra }, { t: L.setPicture, on: false, note: L.setPictureNote }, { t: L.setCopied, on: true }, { t: L.setModel, on: true, note: L.setModelNote }], foot: L.setChromeNote, never: D.neverList, neverNote: L.setNeverNote });
  const store = { rows: [{ t: L.setStore, on: false, note: L.setStoreNote }, { t: L.setCopied, on: true }, { t: L.setModel, on: true, note: L.setModelNote }], never: D.neverList, neverNote: "" };
  const phoneSet = { rows: [{ t: L.setDates, on: true }, { t: L.setLookAuto, on: false, note: L.setLookAutoNote }, { t: L.setShared, on: false, note: L.setSharedNote }, { t: L.setModel, on: true, note: L.setModelNotePhone }] };

  // ---- iPhone, version 3 -----------------------------------------------------------------------------------------
  const list = (who, order) => [{ cutling: "shipped", values: { Name: who, "Order number": order }, full: true }, { cutling: "refund", values: { Name: who, "Order number": order } }, { cutling: "move", values: { Name: who } }];
  const sheetText = () => P.fillSheet({ found: V1.found(m.first, m.order), listTitle: "Cutlings", list: list(m.first, m.order), offer: { t: L.sheetOffer, on: false } });
  const sheetShot = () => P.fillSheet({ found: V1.found(c.name, c.order, "Dec 4, 2026"), listTitle: "Cutlings", list: [{ cutling: "shipped", values: { Name: c.first, "Order number": c.order }, full: true }, { cutling: "move", values: { Name: c.first, "Delivery date": "Dec 4, 2026" }, full: true }], offer: { t: L.sheetOffer, on: true } });
  const orderSent = [["t", "…I’ve checked order "], ["now", "Order number"], ["t", ": it left…"]];
  const kbNone = { sent: orderSent, action: { icon: "doc.on.clipboard", text: L.kbLookNone, quiet: true }, keys: [...D.recent["Order number"].map((t) => ({ t })), { t: L.kbPaste, icon: "doc.on.clipboard" }], ret: "insert" };
  const editor = () => P.editorSheet({ label: "Order number", suggest: true, auto: true, kind: "order" });

  const mine = [
    { id: "v3-01-iphone-fill-a-cutling", title: "iPhone · Fill a Cutling without the reassurance",
      note: "The owner called the line under the title junk text, and it was: it repeated on every use to tell the person something they were told once. It is gone, and so is every other sentence the sheet said each time. What is left is data and controls.",
      tiles: [
        old("Four sentences on every use: the line under the title, a paragraph under the switch, and after a screenshot one about Photos. Two headers saying where the values were found.", () => phone({ sheet: V.sheetShot(), sheetTop: 64 })),
        { badge: after("a screenshot"), say: "The values found, the cutlings they fill, and one switch whose label carries the only fact that matters here, the 10 minutes. What is stored is said once, in Settings.", stage: () => phone({ sheet: sheetShot(), sheetTop: 64 }) },
        { badge: after("shared text"), say: "The same sheet. The switch is off until the person turns it on.", stage: () => phone({ under: "mail", sheet: sheetText(), sheetTop: 64 }) },
        { badge: after("nothing found"), say: "The state, in five words. No header and no second sentence.", stage: () => phone({ sheet: P.fillSheet({ none: true }), sheetTop: 640 }) },
      ] },
    { id: "v3-02-mac-question-and-handoff", title: "Mac, direct download · The two cards, trimmed",
      note: "These two cards are where the explanation lives, so they still speak, once. Each lost the sentence that only reassured.",
      tiles: [
        old("The foot ended with “You can turn this off in Settings.” A sentence that says a control exists is a layout fault; Settings is where a setting is.", () => macPanel({ ...base, offer: V.question, rows: recent("Name") })),
        { badge: after("the question"), say: "Title 7 words, body 35, and one line for the exception. After Not Now the line still points at Settings, once.", stage: () => macPanel({ ...base, offer: question, rows: recent("Name") }) },
        old("Ended with “Your fill-in will be waiting.” The fill-in is simply there when the person comes back; saying so in advance was for the builder’s comfort.", () => macPanel({ ...base, offer: V.axNext, rows: [] })),
        { badge: after("what macOS will ask"), say: "What macOS will say, why, and the one thing to do there. 28 words.", stage: () => macPanel({ ...base, offer: axNext, rows: [] }) },
      ] },
    { id: "v3-03-mac-picture-questions", title: "Mac · The picture questions, trimmed",
      note: "The same cut on the direct download’s second question and on the App Store build’s only question. The card before macOS’s Screen Recording prompt is unchanged: every clause in it names something the person is about to see.",
      tiles: [
        old("The foot’s second sentence, again.", () => macPanel({ ...base, cap: quietApp(V.L.nothingFound), offer: V.pictureQ, rows: [] })),
        { badge: after("direct download"), say: "One line under the body: what is never pictured.", stage: () => macPanel({ ...base, cap: quietApp(L.nothingFound), offer: pictureQ, rows: [] }) },
        old("The App Store build’s card carried the same foot.", () => macPanel({ ...base, offer: V.storeQ, rows: recent("Name") })),
        { badge: after("App Store build"), say: "The same.", stage: () => macPanel({ ...base, offer: storeQ, rows: recent("Name") }) },
      ] },
    { id: "v3-04-mac-line-states", title: "Mac · The line under the text: what stays, and why",
      note: "The line stays because every state of it carries data or the one control that fixes something. One state did neither and is gone: “Passwords is never read” appeared every time such an app was in front, only to reassure. Four others are shorter.",
      tiles: [
        old("Eleven states. “… is never read” repeated a promise already made in the question and in Settings. Three lines were sentences where a phrase does.", () => lineCatalogue(V.catalogue)),
        { badge: after("ten"), say: "Nine worded states and no line. With a Never Read app in front the fill-in is today’s, with nothing said. “Nothing found in Notes” stays: it is the only sign that Notes was read.", stage: () => lineCatalogue(catalogue) },
        { badge: after("in place"), say: "As it sits in a fill-in.", stage: () => macPanel({ ...base, cap: line.nothing }) },
      ] },
    { id: "v3-05-settings-mac", title: "Settings on the Mac · A label is the setting; a sentence only where it adds a fact",
      note: "Settings is the other place the explanation lives, so sentences stay here, cut to what a label cannot say: when, where, what becomes of it, and what it costs. A sentence that repeated its own label is gone.",
      tiles: [
        old("Each switch carried a sentence, two of them restating their label (“Looks in the text you last copied…”, “Cutling never reads or pictures any window of these apps”).", () => macSettings(V.direct(false))),
        { badge: after("direct download"), say: "Suggest from Copied Text needs no sentence. The Never Read list needs none either; its footnote keeps the one fact the list does not show.", stage: () => macSettings(direct(false)) },
        { badge: after("App Store build"), say: "One switch, one sentence. Nothing under the list.", stage: () => macSettings(store) },
        old("A refused permission showed a sentence, a link, and a troubleshooting paragraph for a rare fault, to everyone.", () => macSettings(V.direct(true, { status: V.L.setAccessOff, link: V.L.openSystemSettings, help: V.L.setStale })), "macOS says no"),
        { badge: after("macOS says no"), say: "The same three words as the picker’s line, and the link. The rare fault’s fix moves to the Help page.", stage: () => macSettings(direct(true, { status: L.needsAccess, link: L.openSystemSettings })) },
      ] },
    { id: "v3-06-settings-iphone", title: "Settings on the iPhone · Say the other state, not the mechanism",
      note: "Under a switch, the house rule is to say what off means or the one constraint, not to narrate what on does. Each sentence here is now that.",
      tiles: [
        old("Three paragraphs describing how each switch works.", () => phone({ under: "chat", sheet: P.iosSettings(V.phoneV2), sheetTop: 64 })),
        { badge: after(), say: "“Off: only when you tap Look in Copied Text. Needs Full Access.” “For 10 minutes after Fill a Cutling. Stores the values found, not the text or picture.” “Runs on this iPhone. Nothing is sent to Apple or used to train a model.”", stage: () => phone({ under: "chat", sheet: P.iosSettings(phoneSet), sheetTop: 64 }) },
      ] },
    { id: "v3-07-keyboard-and-editor", title: "iPhone · Two smaller cuts: the keyboard’s key and the editor’s footnote",
      note: "The key that answers a tap with nothing now names the state as the Mac’s line does. The editor’s footnote narrated what its own row does.",
      tiles: [
        old("“Nothing to Use in Copied Text”.", () => phone({ kb: V.kbNone })),
        { badge: after(), say: "“Nothing Found in Copied Text”, the same words as “Nothing found in Notes”.", stage: () => phone({ kb: kbNone }) },
        old("Under Suggest: “Cutling offers a value of this kind when it finds one in what you are doing.”", () => phone({ under: "chat", sheet: editor(), sheetTop: 300 })),
        { badge: after(), say: "The row says Suggest and what it suggests. Nothing under it.", stage: () => phone({ under: "chat", sheet: editor(), sheetTop: 300 }) },
      ] },
  ];
  window.FLOWS.push(...mine);
})();
