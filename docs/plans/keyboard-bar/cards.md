# Build cards for the keyboard without its top bar (draft, for the recommended design)

Written from the recommended design in `README.md`, before the owner has picked. If he picks A or B these cards
are rewritten; nothing is built from them until then. Each card can be tested before it is built: a tester writes
the failing tests from the acceptance criteria, a builder makes them pass. Values come from `mocks/spec.json` (keys
in brackets). `Contexts:` and `Neighbours:` follow `~/claude-house-rules/docs/design-questions.md` sections 1, 2
and 6.

Mocks are the labelled pictures in `~/Downloads/Claude/cutling-keyboard-bar/<device>/`, drawn by
`mocks/build.mjs`. A screen card's proof is the builder's own screenshots on an iPhone with Face ID (6.9-inch),
an iPhone that draws its own globe (4.7-inch, and again with Display Zoom at 320 pt) and an iPad (13-inch), in
light and dark, compared against the named mock, plus the card's value table with the measured column filled in.
Any difference is a defect in the build, never a reason to edit the mock.

The keyboard's look is frozen outside what a card names: before and after shots of the same seeded store on the
same simulator go with every card, and a state the card does not name must match pixel for pixel.

Cutling ships on Apple platforms only, so every Android keyboard line is "n/a: no Android app".

Shared by every card below: who acts: n/a: one person, no roles. Country, currency, tax, time zone: n/a: these
screens show none (the clip's name carries a date, written as today). Offline: n/a: the keyboard reads the store on
the device, and the upload after a save is today's code, untouched.

---

## KB1. Prove that a key can open a menu on a tap, inside the keyboard

A throwaway branch: one extra key in the bottom row with a SwiftUI `Menu` of two rows. It decides whether KB3 is
built as drawn. Nothing from it ships.

- **Mock:** `iphone-light/rec-2-menu-full-access.png`, `ipad-light/rec-2-menu-full-access.png`.
- **Contexts:** iPhone with Face ID / iPhone with its own globe / iPad docked and floating / iPhone Duo outer and
  inner screen / iOS 17 (the floor) and iOS 27 / light and dark / VoiceOver on / hosts: Messages, Notes, Safari's
  address bar, a search field / Full Access on and off.
- **Neighbours:** n/a: the spike writes no record and is deleted after its film.
- **Text fields:** the host app's field. iPhone and iPad: the Cutling keyboard stays up at its own height while the
  menu is open; nothing in the host app moves. Android: n/a: no Android app.

Acceptance criteria:
- [ ] On each device and iOS above, a tap on the key opens a system menu of two rows, drawn whole inside the keyboard's own area, and the keyboard stays up.
- [ ] A tap on a row runs it; press, slide to a row and release runs it too.
- [ ] A tap outside the menu closes it and types nothing into the host field.
- [ ] With VoiceOver on, focus lands on the first row when the menu opens and returns to the key when it closes.
- [ ] The result is written into `README.md` under "What it costs": proved, with the film's path, or refused, with the iOS and device.
- [ ] If any line above fails on any device: KB3's menu is replaced by its fallback before KB3 starts. The Add key then brings today's bar into the top row (Add from Clipboard and the open-app arrow, pixel for pixel as today); the bar leaves when the key is tapped again, a cutling is typed or the keyboard hides.

---

## KB2. The grid takes the bar's row; the top row shows only when it has something to say

- **Mock:** `rec-1-at-rest.png` in all four device folders; `rec-5-hand-off.png`; `rec-6-full-access-needed.png`;
  `iphone-dark/rec-7-fill-in.png`.
- **Contexts:** unlocked / free under the limit / free at the limit (the hand-off) / Full Access on and off /
  iPhone portrait and landscape / iPhone with its own globe / iPad both ways up, docked and floating / iPhone Duo
  outer (compact) and inner (regular) screen / 0 cutlings (the empty state), 1, 6, 5,500 / a Suggestions section
  above the keys (an email field, a word typed before the cursor) / a fill-in in progress and one resumed after
  the keyboard was torn down / light and dark / Reduce Motion / right-to-left languages / the previous build:
  n/a: the keyboard ships inside the app, and the `cutling://open`, `settings` and `unlock` links are unchanged.
- **Neighbours:** `KeyStyle.keyboardHeight` returns what it returns today in every state, so the input view's
  height never changes and the host never moves / `state.handOff` keeps its exits (the keyboard hides, a cutling
  is typed) / the new "Full Access needed" state is held in memory only, entered by a tap on an image cutling with
  Full Access off, and left when the keyboard hides, a cutling is typed or Full Access turns on / the grid's scroll
  offset is kept when the top row arrives or leaves / the grid still reuses its cells, so a taller grid holds one
  more row of cells and no more / every reader of the bar is walked: card KB5.
- **Text fields:** the host app's field (the message field in the mocks). iPhone and iPad: the Cutling keyboard
  stays up at 294 pt (iPhone), 210 pt (iPhone landscape) or 402 pt (iPad) in every state, so the field sits where
  it sits today and nothing in the host moves. Android: n/a: no Android app.

Acceptance criteria:
- [ ] At rest, with Full Access on or off, no top row is drawn: the first row of keys starts `spacing` under the keyboard view's top (6 pt iPhone, 8 pt iPad).
- [ ] The grid is 242 pt tall on iPhone portrait, 170 pt on iPhone landscape and 328 pt on iPad; the keyboard's height is 294, 210 and 402 pt as today.
- [ ] With 9 or more cutlings a 440 pt wide iPhone shows 6 whole keys and 26 pt of the next row; a 13-inch iPad shows 15 whole keys and 56 pt of the next row.
- [ ] At the free limit the top row holds today's hand-off bar and the grid is 180 pt (240 pt on iPad); a screenshot of that state differs from today's only in the bottom row.
- [ ] The hand-off leaves when the keyboard hides or a cutling is typed; no timer removes it. A typed cutling fades the row's content and the row closes, the cards moving back up in the same spring that moved them down (owner's choice, 1 Dec: an empty place read as a gap in the keyboard).
- [ ] With Full Access off, a tap on an image cutling copies nothing and brings today's line "Enable Full Access for Clipboard" with its arrow into the top row; no toast shows. The line opens `cutling://settings`, the arrow `cutling://open`.
- [ ] That line leaves when the keyboard hides, a cutling is typed, or Full Access is turned on, by the same rule: the row closes and the cards move back up.
- [ ] A fill-in looks as it does today: its bar in the top row, its keys in a 180 pt (240 pt) area; before and after shots match outside the bottom row.
- [ ] The top row arrives and leaves in one spring of 0.35 s with 0.2 bounce (`motion.topRow`), the grid moving with it; a film shows no frame where the gap between the row and the first keys is wider than `spacing` + 2 pt.
- [ ] Under Reduce Motion the row fades and the grid takes its new place at once.
- [ ] With a Suggestions section, its title is the first thing under the view's top, with the paddings it has today.
- [ ] The empty state ("No Cutlings Yet") opens `cutling://open` on a tap and reads as a button to VoiceOver.
- [ ] With 5,500 cutlings, `scripts/keyboard-memory.sh` reports a peak no higher than before plus the cost of one more row of keys, and under the 77 MB limit.
- [ ] Scrolling, the keys' 0.8 scale and fade, the Inserted and Copied marks and the duplicate pulse match before-shots and a before-film.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Grid at rest | top, height | 0, 242 pt iPhone / 328 pt iPad (`kb.*.spacing + keyHeight + spacing` + `spacing` + `gridHeight`) | |
| First key row | top inset, side inset, gap | 6 / 6 / 6 pt iPhone, 8 / 6 / 8 pt iPad (`kb.*.spacing`, `kb.padX`) | |
| Key | height, min width, radius, surface | 64 pt, 140 pt, 10 pt, `KeyStyle.keyColor` (iPad 80, 180) (`kb.*.cardHeight`, `cardMinWidth`, `kb.radius`) | |
| Top row when shown | top, height | 9 pt, 44 pt iPhone / 12 pt, 64 pt iPad (`spacing` x 1.5, `keyHeight`) | |
| Hand-off bar | fill, edge, label, arrow | rgba(0,190,134,0.12), 1.5 pt #00BE86, 17 pt semibold #00875F light / #00BE86 dark, 22 pt (`kb.handOff`) | |
| Full Access line | glyph, label, colour | lock.fill 13 pt medium, 14 pt regular, secondary (iPad 16, 16) (`kb.bar`, `kb.*.iconPt`, `buttonTextPt`) | |
| Keyboard | height | 294 / 210 / 402 pt (`KeyStyle.keyboardHeight`) | |

---

## KB3. The Add key and its menu

Built after KB1 says the menu works. If KB1 failed, the menu lines below become the bar named in KB1.

- **Mock:** `rec-1-at-rest.png`, `rec-2-menu-full-access.png`, `rec-3-menu-no-full-access.png` in all four
  device folders; `add-key-glyph.png`; `iphone-dark/rec-7-fill-in.png`.
- **Contexts:** Full Access on and off / unlocked, free under the limit, free at the limit / the clipboard holds
  text, formatted text, an image, a GIF, nothing, something already saved / iPhone 320, 375, 393 and 440 pt wide,
  with and without its own globe / iPad / iPhone Duo outer and inner / landscape / light and dark / right-to-left /
  VoiceOver, Switch Control / a fill-in in progress / the longest of the 76 translations of each menu line.
- **Neighbours:** Add from Clipboard calls the one `addFromClipboard()` the bar calls today, so the free limit,
  the duplicate check, the 10,000-character cut, the upload and the waiting clip in `Pending/` are untouched; a
  second choice of the line for the same clip pulses the saved cutling and saves nothing / the symbol
  `cutling.badge.plus` is added to a catalog the keyboard target builds, and `docs/plans/symbol/src/ship.sh` lists
  that copy, so a redraw of the symbol reaches the keyboard / "Open Cutling" and the key's VoiceOver name are
  composed in each of the 76 languages, never translated from English / the globe, delete, space and return keys
  keep their gestures (delete's repeat, the space bar's trackpad) / a way back: before a save, a tap outside the
  menu; after it, n/a: the keyboard has no undo today and gains none here, the cutling is deleted in the app.
- **Text fields:** the host app's field. iPhone and iPad: the Cutling keyboard stays up at its own height; the menu
  opens over the keyboard's own keys and nothing in the host moves. Android: n/a: no Android app.

Acceptance criteria:
- [ ] The bottom row reads, in reading order: globe (only where Cutling draws it today), delete, Add, space, return.
- [ ] The Add key has delete's width, height, radius and surface, and carries `cutling.badge.plus` at 20 pt, light, in the primary colour.
- [ ] Delete and return are where they are today on every device (before and after shots), except at 320 pt with the globe drawn.
- [ ] The space bar is at least 76 pt wide at every supported width; at 320 pt with the globe drawn the small keys are 44 pt and return is 76 pt (`new.narrow`).
- [ ] A tap on the Add key opens a menu and saves nothing, types nothing and plays the key click.
- [ ] With Full Access on, the menu's lines are "Add from Clipboard" (doc.on.clipboard) and "Open Cutling" (arrow.up.forward.square), in that order.
- [ ] With Full Access off, the first line is "Enable Full Access for Clipboard" (lock.fill) and opens `cutling://settings`; the second is "Open Cutling".
- [ ] Add from Clipboard gives each outcome the bar gives today: a new cutling the grid scrolls to with the Added toast; the two free-count toasts at 4 and 5; the hand-off at the limit; Clipboard Empty; the image and text limits; a pulse on a cutling already saved.
- [ ] Open Cutling opens `cutling://open`.
- [ ] During a fill-in the Add key is drawn at 0.4 opacity, does nothing, and VoiceOver reads it as dimmed.
- [ ] VoiceOver reads the key by its new name and as a button, and each menu line by its words.
- [ ] In a right-to-left language the row mirrors as it does today and the Add key still follows delete.
- [ ] In each of the 76 languages both menu lines show whole, on one or two lines, on a 320 pt wide iPhone.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Add key | width, height, radius | 52 x 44 pt iPhone, 72 x 64 pt iPad, 10 pt (`kb.*.smallKeyWidth`, `keyHeight`, `kb.radius`) | |
| Add key | surface | `KeyStyle.keyColor`: #FDFDFD on the light capture, #434344 on the dark one (`bases.*.key`) | |
| Add key | glyph, size, weight, colour | `cutling.badge.plus`, 20 pt, light, primary (`new.addKey`) | |
| Add key | left edge | 64 pt on an iPhone with Face ID; 166 pt on iPad (after globe and delete) | |
| Space bar | width | 214 pt at 440, 149 at 375, 76 at 320 with the globe (`new.narrow`) | |
| Menu | lines, glyphs | system menu; `copy.add`, `copy.openApp`, `copy.enable`; doc.on.clipboard, arrow.up.forward.square, lock.fill | |
| Add key, pressed | overlay | black 25 % light, white 30 % dark, as every key (`themes.*.pressOverlay`) | |

---

## KB4. Toasts float over the grid

- **Mock:** `rec-4-toast.png` in all four device folders.
- **Contexts:** each toast (Added!, the two free-count toasts, Clipboard Empty, Image Limit, Text Limit) / the
  longest of its 76 translations / 320 pt wide iPhone to 13-inch iPad / the grid scrolled to its end, where the new
  cutling lands / a Suggestions title under it / the hand-off bar under it / light and dark / Reduce Motion /
  VoiceOver.
- **Neighbours:** the toast still lets touches through, so a key under it can be tapped / it is drawn above the
  grid and below nothing: no key, bar or menu covers it / its timers are today's (1.5 s; 2 s for a limit), and a
  second toast replaces the first / "Full Access Required" is no longer shown by the keyboard; its string stays
  in the catalogs until KB5 removes it.
- **Text fields:** the host app's field. iPhone and iPad: the keyboard stays up at its own height; the toast is
  inside the keyboard's view and nothing in the host moves. Android: n/a: no Android app.

Acceptance criteria:
- [ ] Each toast is a capsule as tall as a key (44 pt iPhone, 64 pt iPad), centred across the keyboard, its top 9 pt (iPad 12 pt) under the view's top, where today's toast sits.
- [ ] Its width is its words plus 18 pt each side, never under 132 pt and never over the keyboard's width less 12 pt.
- [ ] Its glyph is 13 pt semibold and its words 15 pt semibold in the primary colour, as today; words too long for the widest capsule shrink to 0.7 of their size before they are cut.
- [ ] It sits on the system's regular material with the shadow in `kb.toast.floatShadow`; over a key's name, and over the hand-off bar, its words keep a contrast of at least 4.5 to 1 in light and dark.
- [ ] It does not move the grid, and a tap on a key under it types that key.
- [ ] It arrives, holds and leaves as today (`motion.toast`); under Reduce Motion it fades.
- [ ] VoiceOver speaks the toast's words when it shows.
- [ ] After a save, the new cutling is in view and no part of the toast is over it.

| Element | Property | Mock (spec key) | Built (measured) |
|---|---|---|---|
| Toast | top, height, radius | 9 pt, 44 pt, 22 pt iPhone / 12, 64, 32 iPad (`spacing` x 1.5, `keyHeight`) | |
| Toast | side padding, min width, max width | 18 pt, 132 pt, view width less 12 pt (`kb.toast.floatPadX`, `floatMinWidth`) | |
| Toast | glyph, label, gap | 13 pt semibold, 15 pt semibold, 5 pt (`kb.toast`) | |
| Toast | surface, shadow | regular material (mock: `themes.*.toastFloatFill`), `kb.toast.floatShadow` | |
| "Added!" on a 440 pt iPhone | width | 132 pt (the minimum) | |

---

## KB5. The words, tests and store frames that still describe the bar

- **Mock:** n/a: no new screen. The frames to match are KB2's and KB3's.
- **Contexts:** the 76 languages of the setup guide / the store's iPhone, iPad and iPhone Duo frames in every store
  language / the site / promo films already published (left as they are).
- **Neighbours:** the list of readers, each walked: `Cutling/SetupPages.swift` line 36 ("tap the 'Add from
  Clipboard' button in the Cutling keyboard") / `CutlingUITests/CutlingUITests.swift` (the first key is tapped at
  0.71 and 0.79 of the screen's height) / `CutlingUITests/AppleFeedbackClipsUITests.swift` line 220 (the bar
  "38 pt above the top key row") / `CutlingUITests/KeyboardTestSupport.swift` / the comments in
  `CutlingKeyboard/FillInPanel.swift` and `docs/fill-ins.md` that say "where Add from Clipboard sits" /
  `docs/plans/unlock/cards.md` U4 ("replaces the Add from Clipboard row") / memory rule
  `cutling-keyboard-design-rules` ("the top bar (where Add from Clipboard sits)") / store frame
  `01_KeyboardInMessages` on iPhone, iPad and Duo.
- **Text fields:** n/a: this card adds no screen.

Acceptance criteria:
- [ ] The setup guide's line says how to save a clip in the new keyboard, composed in each of the 76 languages; a search of the app's strings for "'Add from Clipboard' button" finds nothing.
- [ ] Every UI test that taps a key or the bar by its place on screen passes on iPhone and iPad, with its place read from the new layout.
- [ ] One locale's capture run is timed first and the total stated; then `01_KeyboardInMessages` is captured again for iPhone, iPad and Duo in every store language, the frames are rebuilt, uploaded and read back with `fastlane/readback.rb`.
- [ ] The keyboard's strings no longer hold a key nothing shows ("Full Access Required" if KB2 left it unused), in all 76 catalogs.
- [ ] The comments, `docs/fill-ins.md`, the unlock card U4 and the memory rule name the top row as it now is.
