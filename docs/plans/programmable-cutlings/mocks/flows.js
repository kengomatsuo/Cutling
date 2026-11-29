// The pictures: one flow each, its tiles left to right. States are composed from spec.json's seed and strings; a title,
// a note and a caption are the picture's own words to the owner, not app copy.
(function () {
  const S = window.SPEC, D = S.seed, L = S.strings, X = window.PROG, G = window.STAGE, { say, MARK } = X;
  const q = (t) => `“${t}”`, b = (t) => `<b>${t}</b>`;
  const RATE = "Today’s rate", TRACK = "Tracking status", rate = D.results[RATE].value, status = D.results[TRACK].value, A = D.ages;
  const STEP = (t) => ["step", t], NEW = (t) => ["new", t], WARN = (t) => ["warn", t], PLAIN = (t) => ["", t];
  const recent = (label) => (D.recent[label] || []).map((t) => ({ k: "recent", t }));
  const who = { Name: D.customer, "Order number": D.order };
  const NO_ANDROID = " Android: n/a, Cutling has no Android app.";

  // ---- Mac states -------------------------------------------------------------------------------------------
  const macChat = (key, typed) => ({ name: D.chats[key].contact, bubbles: D.chats[key].bubbles.map((t) => ["in", t]), typed });
  const list = { count: 8, rows: [{ cutling: "rate", sel: true }, { cutling: "quote" }, { cutling: "track" }, { cutling: "hours" }, { cutling: "left" }, { cutling: "address" }, { cutling: "email" }] };
  const running = (name) => ({ spin: true, html: say("running", b(name)) });
  const warn = (html, link) => ({ icon: "exclamationmark.triangle.fill", html, link });
  const rateRun = { cutling: "rate", at: RATE, results: { [RATE]: { s: "run" } }, cap: running(RATE), foot: "paste", busy: true };
  const rateTyped = X.typed("rate", { results: { [RATE]: rate } });
  const trackTyped = X.typed("track", { values: who, results: { [TRACK]: status } });
  const latestRow = (v, age) => ({ k: "sug", t: v, s: say("srcLatest", age) });

  // ---- iPhone states ------------------------------------------------------------------------------------------
  const ids = ["rate", "quote", "track", "hours", "left", "address"];
  const grid = (o = {}) => ({ cards: ids.map((id) => ({ cutling: id, tap: id === o.tap, results: o.fresh ? { [RATE]: rate } : undefined })) });
  const app = (o = {}) => X.appGrid({ cards: ids.map((id) => ({ cutling: id, tap: id === o.tap, copied: id === o.copied })), toast: o.copied ? say("copiedNamed", D.cutlings[o.copied].name) : null });
  const pasteKey = { t: L.kbPaste, icon: "doc.on.clipboard" };
  const rateSent = (now) => [["t", "USD 1 = "], ["now", now], ["t", " right now."]];
  const oldChip = { icon: MARK.r, t: status, note: A.older };
  const RAW_RATE = "USD 1 = {shortcut name=\"Today’s rate\"} right now.", RAW_HOURS = "Thanks for your message. {#if day is weekend}We’re closed today and will reply on Monday.{:else}We’ll reply within the hour.{/if}";

  window.FLOWS = [
    { id: "overview", wrap: 2300,
      title: "Programmable cutlings · Three new parts a cutling can hold",
      note: "A cutling can already hold blanks and dates. In 2.0 it can also type the result of one of your Shortcuts, type a piece of text only if a condition holds, and pick a value from a table. In the editor each is a pill. Green pills become text; grey pills decide and type nothing.",
      tiles: [
        { badge: NEW("Shortcut Result"), say: "Runs your shortcut and types what it returns: today’s rate, a parcel’s status, the next free slot in your calendar.", stage: () => G.explain({ cutling: "rate", ctx: { results: { [RATE]: rate } }, when: "What is typed" }) },
        { badge: NEW("If · Otherwise · End If"), say: "Text that is typed only when a condition holds. The condition reads a blank, a Shortcut result, the day or the time. The words are the ones Apple’s Shortcuts uses.", stage: () => G.explain({ cutling: "hours", when: "What is typed on a Sunday" }) },
        { badge: NEW("Lookup Table"), say: "A value picked by another value. Here the courier you choose picks its tracking link, and the same table gives Courier its choices.", stage: () => G.explain({ cutling: "left", ctx: { values: { Name: D.customer } }, when: "What is typed when Courier is JNE" }) },
        { badge: PLAIN("Where a shortcut can run"), say: "If and Lookup Table work everywhere. A shortcut runs only where Apple lets an app run one; elsewhere Cutling types the value the shortcut last gave on that device.", stage: () => G.map([
          { icon: "command", t: "Mac picker (⌘⇧V)", s: "Runs it each time, in the background: about half a second, up to 6 on the first run.", tag: "Live", live: true },
          { icon: "square.grid.2x2.fill", t: "iPhone and iPad app", s: "Runs it each time. Shortcuts opens for about a second and comes back.", tag: "Live", live: true },
          { icon: "keyboard", t: "iPhone and iPad keyboard", s: "Types the latest value. iOS lets no keyboard run a shortcut.", tag: "Latest value" },
          { icon: "square.and.arrow.up", t: "Share sheet (Fill a Cutling)", s: "Types the latest value, like the keyboard.", tag: "Latest value" },
          { icon: "mic", t: "Siri and Shortcuts actions", s: "Copy Cutling and Get Cutling Text use the latest value.", tag: "Latest value" }]) },
      ] },

    { id: "mac-1-runs", wrap: 2600,
      title: "Mac picker · The shortcut runs and its result is pasted",
      note: "Dewi asks for today’s rate. You press ⌘⇧V, pick the cutling and press Return. Cutling runs the shortcut in the background (no window opens) and pastes when the answer is in: about half a second, and up to 6 seconds the first time after the Mac starts.",
      tiles: [
        { badge: STEP("1 · Pick the cutling"), say: "In the list a Shortcut result shows as a pill with the Shortcuts mark and the shortcut’s name. Return pastes, as for any cutling.", stage: () => G.macScene({ chat: macChat("rate"), panel: X.macList(list) }) },
        { badge: STEP("2 · It runs"), say: "The picker shows the text with the shortcut still running, and the line says which. Return is already given, so there is nothing to press. You can type the value yourself, or Esc.", stage: () => G.macPanel(X.macFill(rateRun)) },
        { badge: NEW("3 · Pasted"), say: "The answer arrives, the picker closes and the finished text is in your reply.", stage: () => G.macScene({ chat: macChat("rate", rateTyped) }) },
      ] },

    { id: "mac-2-input",
      title: "Mac picker · A shortcut that reads a blank runs once the blank is filled",
      note: "Parcel update has two blanks and one Shortcut result. Tracking status is a shortcut that takes an order number, so it can only run when that blank has a value.",
      tiles: [
        { badge: STEP("1 · The blanks, as today"), say: "The fill-in is the one you know. The Shortcut result waits in the sentence under its name, with the Shortcuts mark.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: "Name", field: { text: who.Name }, rows: recent("Name"), foot: "next" })) },
        { badge: STEP("2 · The blank it reads"), say: "Type the order number and press Return. Nothing is left for you to fill, so the button reads Paste.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: "Order number", values: { Name: who.Name }, field: { text: who["Order number"] }, rows: recent("Order number"), foot: "paste", tab: true })) },
        { badge: STEP("3 · It runs with that number"), say: "Cutling hands A-20517 to the shortcut and waits for the answer, then pastes.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, results: { [TRACK]: { s: "run" } }, cap: running(TRACK), foot: "paste", busy: true })) },
        { badge: NEW("Or Tab, to check it first"), say: "Tab instead of Return stops on the result like on any blank. Its value sits selected, so typing replaces it; Return pastes.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, field: { text: status, picked: true }, results: { [TRACK]: { s: "done", v: status } }, rows: [{ k: "sug", t: status, s: say("srcShortcut", L.justNow), sel: true }], foot: "paste", tab: true })) },
      ] },

    { id: "mac-3-first-time",
      title: "Mac picker · The first time, macOS asks once",
      note: "macOS asks before any app may run shortcuts. Cutling says what is coming in its own words first, as it does before the other macOS questions, because clicking macOS’s alert would otherwise close the picker on a half-written reply.",
      tiles: [
        { badge: STEP("1 · Cutling says what is coming"), say: "Once, the first time a cutling runs a shortcut on this Mac. The card sits where the list would be.", stage: () => G.macPanel(X.macFill({ cutling: "rate", at: RATE, offer: { icon: MARK.r, title: L.scNextTitle, body: L.scNextBody, yes: L.continue }, foot: "paste" })) },
        { badge: STEP("2 · macOS asks"), say: "macOS’s own question, drawn as a placeholder. The wording and the buttons are Apple’s; the green sentence is the one Cutling supplies.", stage: () => G.sysStage([{ t: "“Cutling” wants access to control “Shortcuts Events”.", s: "Allowing control will provide access to documents and data in “Shortcuts Events”, and to perform actions within that app.", ours: L.scPurpose, buttons: ["Don’t Allow", "Allow"], note: "macOS’s own alert appears here, over whatever is on screen.", x: 60, y: 150, w: 400 }]) },
        { badge: NEW("Allow"), say: "The same fill-in is back with what you had typed, and the shortcut runs. macOS does not ask again.", stage: () => G.macPanel(X.macFill(rateRun)) },
        { badge: WARN("Don’t Allow"), say: "Every Shortcut result on this Mac is then a blank you type. The line says why, and its link opens the right page of System Settings.", stage: () => G.macPanel(X.macFill({ cutling: "rate", at: RATE, cap: warn(L.needsShortcuts, L.openSystemSettings), rows: [], foot: "paste" })) },
        { badge: PLAIN("Cutling Settings"), say: "Settings shows the same state and the same way back. It is a status, not a switch: the permission is macOS’s to hold.", stage: () => G.macWindow({ window: X.mac.settings(false), w: 600, h: 230 }) },
      ] },

    { id: "mac-4-fails",
      title: "Mac picker · When the shortcut gives nothing back",
      note: "After 20 seconds, on an error or on an empty answer, the result becomes the blank you are on. One line says which, with a link when a click can fix it. The last value the shortcut gave on this Mac is offered as a row with its age. It is never typed for you.",
      tiles: [
        { badge: WARN("Took too long"), say: "Twenty seconds passed. Yesterday’s value is a row you can take with Return, or type today’s. Run Again tries once more.", stage: () => G.macPanel(X.macFill({ cutling: "rate", at: RATE, cap: warn(say("tookTooLong", b(RATE)), L.runAgain), rows: [latestRow(D.results[RATE].earlier, A.yesterday)], foot: "paste" })) },
        { badge: WARN("Didn’t finish"), say: "The shortcut stopped with an error: no network, or one of its steps failed. This order has no earlier value, so the list is empty.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, cap: warn(say("didntFinish", b(TRACK)), L.runAgain), rows: [], foot: "paste", tab: true })) },
        { badge: WARN("Returned nothing"), say: "The shortcut ran and gave no text. Running it again would not help, so there is no link; the fix is inside the shortcut.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, cap: warn(say("returnedNothing", b(TRACK))), rows: [], foot: "paste", tab: true })) },
        { badge: WARN("No shortcut by that name"), say: "The cutling came from your iPhone through iCloud and this Mac has no shortcut called Tracking status. The link opens the cutling to pick another.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, cap: warn(say("noShortcut", b(TRACK)), L.editCutling), rows: [], foot: "paste", tab: true })) },
        { badge: PLAIN("You typed first"), say: "If you type the value while the shortcut is still running, your text stays. The answer arrives as a row you can take; it never replaces what you typed.", stage: () => G.macPanel(X.macFill({ cutling: "track", at: TRACK, values: who, field: { text: "on its way" }, results: { [TRACK]: { s: "done", v: status } }, rows: [{ k: "sug", t: status, s: say("srcShortcut", L.justNow) }], foot: "paste", tab: true })) },
        { badge: PLAIN("Dark"), say: "The same states in the dark appearance.", stage: () => G.macPanel(X.macFill({ cutling: "rate", at: RATE, cap: warn(say("tookTooLong", b(RATE)), L.runAgain), rows: [latestRow(D.results[RATE].earlier, A.yesterday)], foot: "paste" }, true), { theme: "dark" }) },
      ] },

    { id: "logic",
      title: "If and Lookup Table · They decide as you fill in, everywhere, with no shortcut",
      note: "If, Otherwise, End If and a lookup table need no permission and no waiting, and work the same in the Mac picker, the keyboard, the app and the share sheet. A part that isn’t typed leaves no gap, and a blank inside it isn’t asked.",
      tiles: [
        { badge: STEP("Mac · Courier is JNE"), say: "Courier’s choices are the table’s rows. With JNE chosen, the sentence already holds JNE’s tracking link.", stage: () => G.macPanel(X.macFill({ cutling: "left", at: "Courier", values: { Name: who.Name }, field: { text: "JNE", picked: true }, rows: D.choices.Courier.map((t, i) => ({ k: "option", t, sel: !i })), foot: "paste", tab: true })) },
        { badge: NEW("Mac · Choose J&T"), say: "The link changes with the choice, and the sentence about Sundays appears: it is inside If Courier is J&T.", stage: () => G.macPanel(X.macFill({ cutling: "left", at: "Courier", values: { Name: who.Name, Courier: "J&T" }, field: { text: "J&T", picked: true }, rows: D.choices.Courier.map((t, i) => ({ k: "option", t, sel: i === 1 })), foot: "paste", tab: true })) },
        { badge: NEW("Keyboard · the same"), say: "On the keyboard the choices are value keys, as today, and the bar shows the sentence with the link already in.", stage: () => G.phone({ under: G.chat({ chat: "left", kb: true }), kb: { sent: [["t", "…with "], ["now", "JNE"], ["t", ". Track it here: jne.co.id/track."]], keys: D.choices.Courier.map((t, i) => ({ t, tick: !i })), ret: "insert" } }) },
        { badge: NEW("A condition on the day asks nothing"), say: "Today is Sunday, so tapping Thanks, we’ll reply types the weekend text at once. On Monday the same tap types the other one.", stage: () => G.phone({ under: G.chat({ chat: "hours", typed: X.typed("hours"), kb: true }), kb: { cards: ["hours", "rate", "track", "left", "address", "email"].map((id) => ({ cutling: id })) } }) },
      ] },

    { id: "kb-1-latest",
      title: "iPhone keyboard · A fresh latest value is typed at once",
      note: "iOS lets no keyboard run a shortcut, so the keyboard types the value the shortcut last gave on this iPhone: from the last run in the app, or from the Update Cutling Value action. While that value is newer than its limit (one hour unless you set another), it is simply typed. The keyboard’s keys and parts are the ones it has today.",
      tiles: [
        { badge: STEP("1 · The card shows the value"), say: "The rate was updated 12 minutes ago. The card’s pill shows the value it will type, the way a date pill shows today’s date.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: grid({ tap: "rate", fresh: true }), taps: [[".kcard.tap", 62, -10]] }) },
        { badge: NEW("2 · Tap: typed"), say: "One tap types it, as for any cutling. Nothing to read and nothing to confirm.", stage: () => G.phone({ under: G.chat({ chat: "rate", typed: rateTyped, kb: true }), kb: grid({ fresh: true }) }) },
        { badge: NEW("With a blank"), say: "Rate for a customer has one blank. The keyboard asks for the blank only; the rate is already in the sentence.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: { sent: [["t", "Hi "], ["now", "Name"], ["t", ", today USD 1 = " + rate + "."]], keys: [...D.recent.Name.map((t) => ({ t })), pasteKey], ret: "insert" } }) },
      ] },

    { id: "kb-2-old", wrap: 2700,
      title: "iPhone keyboard · An old value is offered with its age; no value is a blank to type",
      note: "A value past its limit is never typed for you. The keyboard opens its fill-in on the result and offers the old value on one full-width key, with its age. With no value at all the result is an ordinary blank. Nothing here is a new kind of key: the full-width key is the one Look in Copied Text uses. The keyboard never runs anything, so nothing can fail here, and it asks for no permission: the latest value is read without Full Access.",
      tiles: [
        { badge: WARN("1 · The value is 3 hours old"), say: "Past its one-hour limit, the card’s pill goes back to the shortcut’s name: tapping will not type a value on its own.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: grid({ tap: "rate" }), taps: [[".kcard.tap", 62, -10]] }) },
        { badge: STEP("2 · Offered, with its age"), say: "The result is the waiting blank. Tap the key to use the old value anyway, or type today’s on your own keyboard.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: { sent: rateSent(RATE), latest: { v: rate, age: A.old, tap: true }, keys: [pasteKey], ret: "insert" }, taps: [[".own.latest.tap", 120, 0]] }) },
        { badge: NEW("3 · Taken"), say: "The key is ticked and the bar shows the sentence as it will be typed. The green key inserts.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: { sent: rateSent(rate), latest: { v: rate, age: A.old, tick: true }, keys: [pasteKey], ret: "insert" } }) },
        { badge: WARN("No value yet"), say: "The cutling came from your Mac and its shortcut has never run on this iPhone. It is a blank to type; the quiet key says why and cannot be tapped.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: { sent: rateSent(RATE), quiet: L.kbNoValue, keys: [pasteKey], ret: "insert" } }) },
        { badge: WARN("A shortcut that reads a blank"), say: "Tracking status has a value only for an order it already ran with. For a new order, type the status here, or tap the card in the app, where the shortcut runs.", stage: () => G.phone({ under: G.chat({ chat: "track", kb: true }), kb: { sent: [["t", "…your order " + D.order + " is "], ["now", TRACK], ["t", "."]], quiet: say("kbNoValueFor", D.order), keys: [pasteKey], ret: "insert" } }) },
        { badge: PLAIN("iPad"), say: "The same keys at the iPad keyboard’s own sizes.", stage: () => G.pad({ chat: "rate", kb: { sent: rateSent(RATE), latest: { v: rate, age: A.old }, keys: [pasteKey], ret: "insert" } }) },
      ] },

    { id: "app-1-runs",
      title: "iPhone app · Tap a card: Shortcuts opens for about a second and hands the result back",
      note: "iOS gives an app one way to get a shortcut’s answer: open Shortcuts, let it run, and be opened again with the result. So in the app the shortcut runs every time, and you watch Apple’s app for about a second. The iPhone asks for no permission for this, so there is nothing to refuse. The iPad app does the same.",
      tiles: [
        { badge: STEP("1 · Tap the card"), say: "Today’s rate has no blanks. In the app a Shortcut result shows by name, because it will be run, not read.", stage: () => G.phone({ under: app({ tap: "rate" }), taps: [[".acard.tap", 4, -34]] }) },
        { badge: STEP("2 · Shortcuts runs it"), say: "Apple’s Shortcuts comes to the front and runs Today’s rate. Nothing to tap.", stage: () => G.phone({ under: G.shortcutsRun(RATE), crumb: "Cutling" }) },
        { badge: NEW("3 · Back, and copied"), say: "Shortcuts opens Cutling again with the answer. The finished text is copied, with the feedback every card gives.", stage: () => G.phone({ under: app({ copied: "rate" }), crumb: "Shortcuts" }) },
        { badge: STEP("With blanks"), say: "Parcel update opens today’s fill-in sheet. The Shortcut result is a row that says where its value will come from; you can also type into it. Copy runs the shortcut.", kbd: "Keyboard: the focused field stays above the keyboard and the form scrolls under it." + NO_ANDROID, stage: () => G.phone({ under: app(), sheet: X.fillForm({ cutling: "track", values: who }), sheetTop: 64 }) },
        { badge: NEW("Back, filled and copied"), say: "After the same second in Shortcuts the sheet shows the finished text, says Copied and closes.", stage: () => G.phone({ under: app(), sheet: X.fillForm({ cutling: "track", values: who, results: { [TRACK]: { s: "done", v: status } }, copied: true }), sheetTop: 64, crumb: "Shortcuts" }) },
      ] },

    { id: "app-2-fails",
      title: "iPhone app · When Shortcuts gives nothing back",
      note: "If no answer comes within 20 seconds, the shortcut is stopped, or Shortcuts has none by that name, the fill-in sheet opens (or stays) with the result as a field to type. One line under it says which. The last value for the same input is a chip with its age; nothing is filled for you. Copy tries the shortcut again as long as the field is empty.",
      tiles: [
        { badge: WARN("No answer"), say: "Cutling waited 20 seconds, or you came back by hand. The old status for this order is a chip, marked 2 days old.", kbd: "Keyboard: the result’s field has the focus; it and its chip row stay above the keyboard." + NO_ANDROID, stage: () => G.phone({ under: app(), sheet: X.fillForm({ cutling: "track", values: who, focus: TRACK, notes: { [TRACK]: L.noAnswer }, chips: { [TRACK]: [oldChip] } }), sheetTop: 64, sheetKb: true }) },
        { badge: WARN("Stopped"), say: "You stopped the shortcut in Shortcuts, or it ended with an error. This order has no earlier value, so there is no chip.", kbd: "Keyboard: as in the first tile.", stage: () => G.phone({ under: app(), sheet: X.fillForm({ cutling: "track", values: who, focus: TRACK, notes: { [TRACK]: L.stopped } }), sheetTop: 64, sheetKb: true }) },
        { badge: WARN("No shortcut by that name"), say: "The cutling came from your Mac and this iPhone has no shortcut called Tracking status.", kbd: "Keyboard: as in the first tile.", stage: () => G.phone({ under: app(), sheet: X.fillForm({ cutling: "track", values: who, focus: TRACK, notes: { [TRACK]: say("noShortcutPhone", q(TRACK)) } }), sheetTop: 64, sheetKb: true }) },
      ] },

    { id: "share-1",
      title: "Share sheet · Fill a Cutling types the latest value, like the keyboard",
      note: "A share sheet cannot open another app either, so Fill a Cutling never runs a shortcut. A result with a fresh value is drawn filled. One without is a blank left, and its row opens the fill-in. Nothing can fail here and no permission is asked. The share icon’s Add to Cutling only saves a cutling, so nothing changes there.",
      tiles: [
        { badge: STEP("1 · Share the message"), say: "Select the customer’s message and choose Fill a Cutling, as today.", stage: () => G.phone({ under: G.chat({ chat: "track" }), over: G.shareSheet({ title: D.chats.track.bubbles[1], kind: "Text" }) }) },
        { badge: NEW("2 · Fresh value: Copy"), say: "Rate for a customer has a fresh rate, so nothing is missing and it has Copy. Parcel update’s shortcut has no value for this order: a blank is left, so it has an arrow.", stage: () => G.phone({ under: G.chat({ chat: "track" }), sheet: X.fillSheet({ found: [{ icon: "person.fill", t: D.customer }, { icon: "number", t: D.order }], list: [{ cutling: "quote", values: who, results: { [RATE]: rate }, full: true }, { cutling: "track", values: who }], offer: false }), sheetTop: 64 }) },
        { badge: STEP("3 · The one with a blank left"), say: "Its fill-in opens with the name and number already in. The result cannot run here; the status from 2 days ago is a chip with its age.", kbd: "Keyboard: the result’s field has the focus and stays above the keyboard with its chip row." + NO_ANDROID, stage: () => G.phone({ under: G.chat({ chat: "track" }), sheet: X.fillForm({ cutling: "track", values: who, focus: TRACK, chips: { [TRACK]: [oldChip] } }), sheetTop: 64, sheetKb: true }) },
        { badge: NEW("4 · Take it or type, then Copy"), say: "Tapping the chip fills the field and the preview. Copy puts the finished text on the clipboard.", stage: () => G.phone({ under: G.chat({ chat: "track" }), sheet: X.fillForm({ cutling: "track", values: { ...who, [TRACK]: status }, chips: { [TRACK]: [{ ...oldChip, on: true }] } }), sheetTop: 64 }) },
      ] },

    { id: "edit-ios-1", wrap: 2500,
      title: "Editor on iPhone · Add a Shortcut result",
      note: "The text page and its bar are today’s. Variables gains one group. iOS lets an app run a shortcut but not list them, so on the iPhone you type the shortcut’s name; Run Now proves the name before a customer sees it.",
      tiles: [
        { badge: STEP("1 · Tap { } in the bar"), say: "The cursor is where the rate should go.", kbd: "Keyboard: the text fills the page and scrolls; the bar rides 10 pt above the keyboard, as today." + NO_ANDROID, stage: () => G.phone({ under: X.textPage({ cutling: "rate", pieces: [["t", "USD 1 = "]], caret: 0, on: "curlybraces", barBottom: 346 }), syskb: true, taps: [".tpbar i.on"] }) },
        { badge: STEP("2 · Variables"), say: "A new group, Shortcuts and Logic, under the blanks. Each row is a symbol, a name and what it gives.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", pieces: [["t", "USD 1 = "]], barBottom: 40 }), sheet: X.forms.variables({ on: "r" }), sheetTop: 64, taps: [".vrow.on"] }) },
        { badge: STEP("3 · Name the shortcut"), say: "Its name as it is in Shortcuts. Input is the blank the shortcut reads, if it reads one. The limit is how old a value the keyboard may type.", kbd: "Keyboard: the name is the form’s first row and does not move when the keyboard rises; the rows under it scroll.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", pieces: [["t", "USD 1 = "]], barBottom: 40 }), sheet: X.forms.shortcut({ name: RATE, focus: true }), sheetTop: 64, sheetKb: true }) },
        { badge: STEP("4 · Run Now"), say: "Shortcuts opens for a second and the form shows what came back. A wrong name is found here.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", pieces: [["t", "USD 1 = "]], barBottom: 40 }), sheet: X.forms.shortcut({ name: RATE, latest: [rate, L.justNow] }), sheetTop: 64 }) },
        { badge: WARN("A wrong name"), say: "Run Now found no shortcut called that. The line says so under the button, before the cutling is ever used.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", pieces: [["t", "USD 1 = "]], barBottom: 40 }), sheet: X.forms.shortcut({ name: "Todays rate", fail: say("noShortcutPhone", q("Todays rate")) }), sheetTop: 64 }) },
        { badge: NEW("5 · The pill"), say: "A green pill with the Shortcuts mark and the shortcut’s name. Tap it to open the form again.", kbd: "Keyboard: as in the first tile.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", caret: 2, barBottom: 346 }), syskb: true }) },
      ] },

    { id: "edit-ios-2",
      title: "Editor on iPhone · If, Otherwise, End If, and a lookup table",
      note: "Both are in Variables, in the same group. An If is made in a form of three choices, so nobody writes a condition by hand. In the text its three grey pills mark where the part starts, turns and ends; deleting any one removes all three and keeps the text.",
      tiles: [
        { badge: STEP("If: three choices"), say: "What to look at (a blank, a Shortcut result, the day, the time), how to compare, and the value. Otherwise is a switch.", stage: () => G.phone({ under: X.textPage({ cutling: "hours", barBottom: 40 }), sheet: X.forms.cond({ q: D.cutlings.hours.pieces[1][1], otherwise: true }), sheetTop: 300 }) },
        { badge: NEW("In the text"), say: "The grey pills type nothing. The text they decide sits on a faint band, so you can see how far the If reaches.", kbd: "Keyboard: the text scrolls so the cursor’s line stays above the bar." + NO_ANDROID, stage: () => G.phone({ under: X.textPage({ cutling: "hours", caret: 5, barBottom: 346 }), syskb: true }) },
        { badge: STEP("Lookup table: two columns"), say: "When Courier is this, type that. Anything Else catches a courier the table doesn’t list.", kbd: "Keyboard: the row being typed scrolls to stay above the keyboard.", stage: () => G.phone({ under: X.textPage({ cutling: "left", barBottom: 40 }), sheet: X.forms.lookup({ key: "Courier", focus: 1 }), sheetTop: 64, sheetKb: true }) },
        { badge: NEW("In the text"), say: "Courier is an ordinary choice whose options come from the table, so JNE and J&T are written once.", kbd: "Keyboard: as in the second tile.", stage: () => G.phone({ under: X.textPage({ cutling: "left", caret: 9, barBottom: 346 }), syskb: true }) },
      ] },

    { id: "edit-mac", wrap: 1900,
      title: "Editor on Mac · The same three in the Edit Cutling window",
      note: "Add Variable gains a second section. Each opens a popover under the button, like Ask Each Time does today. On the Mac Cutling can list your shortcuts, so you pick one instead of typing its name; opening that list is also where macOS asks its question the first time.",
      tiles: [
        { badge: STEP("Add Variable"), say: "Three new entries under their own heading.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "rate", pieces: [["t", "USD 1 = "]], caret: 0, sbOn: true }), over: [[X.mac.menu("r"), 22, 448]], h: 820 }) },
        { badge: STEP("Your shortcuts, loading"), say: "The first list after the Mac starts takes up to 4.5 seconds, so the popover says so.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "rate", pieces: [["t", "USD 1 = "]], caret: 0, sbOn: true }), over: [[X.mac.shortcut({ state: "loading" }), 12, 452, 58]], h: 820 }) },
        { badge: NEW("Pick, set, try"), say: "Pick the shortcut, the blank it reads and how old a value the keyboard may type. Run Now shows what it returns.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "rate", caret: 2, sbOn: true }), over: [[X.mac.shortcut({ state: "list", picked: RATE, latest: [rate, L.justNow] }), 12, 452, 58]], h: 940 }) },
        { badge: NEW("If"), say: "Three pop-up buttons read as a sentence: Day is Weekend. Otherwise is a switch.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "hours", sel: 1, sbOn: true }), over: [[X.mac.cond({ q: { s: "Day", op: "opIs", v: "Weekend" }, otherwise: true }), 12, 452, 58]], h: 820 }) },
        { badge: NEW("Lookup table"), say: "The table in a popover: a row per courier, and Anything Else.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "left", sel: 5, sbOn: true }), over: [[X.mac.lookup({ key: "Courier" }), 12, 452, 58]], h: 820 }) },
        { badge: WARN("If macOS said no"), say: "Without the permission Cutling cannot list shortcuts. The name stays as written and the line leads to System Settings.", stage: () => G.macWindow({ window: X.mac.editor({ cutling: "rate", sel: 1, sbOn: true }), over: [[X.mac.shortcut({ state: "denied", picked: RATE }), 12, 452, 58]], h: 820 }) },
      ] },

    { id: "fresh",
      title: "Keeping the keyboard’s value fresh · the Update Cutling Value action",
      note: "The keyboard can only type what a shortcut last gave. So the shortcut itself can hand its result to Cutling: one action at its end, run from an automation. Cutling never opens, and the keyboard then always has today’s rate. The editor explains this once, on its own page.",
      tiles: [
        { badge: STEP("1 · The editor explains it"), say: "From the Shortcut Result form, Keep It Fresh with an Automation. Three steps and a button.", stage: () => G.phone({ under: X.textPage({ cutling: "rate", barBottom: 40 }), sheet: X.forms.keepFresh({ name: RATE }), sheetTop: 64 }) },
        { badge: STEP("2 · One action, last"), say: "Update Cutling Value is Cutling’s own action in Shortcuts (ringed). It takes the result’s name and the text, in the background.", stage: () => G.phone({ under: G.shortcutsEditor({ name: RATE, actions: [{ t: "Get contents of <u>api.example/rates</u>" }, { t: "Get <u>Value</u> for <u>USD</u> in <u>Contents of URL</u>" }, { ours: true, t: say("actSummary", `<u>${RATE}</u>`, "<u>Dictionary Value</u>") }] }) }) },
        { badge: STEP("3 · An automation runs it"), say: "iOS runs a personal automation without asking: when WhatsApp opens, or every morning at 8.", stage: () => G.phone({ under: G.automation({ rows: [{ t: "When WhatsApp is opened", s: "Run “" + RATE + "”" }, { t: "Every day at 8:00", s: "Run “" + RATE + "”" }] }) }) },
        { badge: NEW("4 · The keyboard has it"), say: "You open WhatsApp, the automation has just run, and the card already shows today’s rate.", stage: () => G.phone({ under: G.chat({ chat: "rate", kb: true }), kb: grid({ fresh: true }) }) },
      ] },

    { id: "older",
      title: "A device still on Cutling 1.6 · The new parts show as the text they are stored as",
      note: "A cutling written in 2.0 reaches every device through iCloud. A device that has not updated yet shows and types the new parts as plain text. Nothing is lost: the same cutling reads correctly once that device has 2.0.",
      tiles: [
        { badge: WARN("In the 1.6 app"), say: "The card shows the stored text. It is never mistaken for a blank called “shortcut” or “if day is weekend”.", stage: () => G.phone({ under: X.appGrid({ cards: [{ cutling: "rate", raw: RAW_RATE }, { cutling: "address" }, { cutling: "email" }] }) }) },
        { badge: WARN("Typed from the 1.6 keyboard"), say: "The same text is typed as it is stored, so it is visibly wrong before it is sent.", stage: () => G.phone({ under: G.chat({ chat: "rate", typed: RAW_RATE, kb: true }), kb: { cards: ["address", "email"].map((id) => ({ cutling: id })) } }) },
        { badge: WARN("An If, on 1.6"), say: "Both branches are typed, with the three markers between them.", stage: () => G.phone({ under: G.chat({ chat: "hours", typed: RAW_HOURS, kb: true }), kb: { cards: ["address", "email"].map((id) => ({ cutling: id })) } }) },
      ] },
  ];
})();
