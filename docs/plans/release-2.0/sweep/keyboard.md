# Keyboard extension sweep (code read, line by line)

## VoiceOver labels to check

The eleven keyboard VoiceOver keys ("Next keyboard", "Delete", "return", "Search", "Send", "Go", "Done", "Join", "Route", "Continue", "Emergency Call") are in all 76 `CutlingKeyboard/*.lproj/Localizable.strings`. They were written from memory of iOS's own keyboard, with no device listened to. To check one, set the device language, focus a field of that return type with Apple's keyboard and VoiceOver on, and compare what it says.

- **"return" (plain return key), every non-English locale.** This is the least certain key: iOS shows a different word, or the English "return", depending on the language. Values used: de Zeilenumbruch, fr/fr-CA retour, es/es-MX intro, it invio, pt/pt-BR retorno, pt-PT mudar de linha, nl return, pl return, sv/da/nb/ro retur, fi rivinvaihto, ru Ввод, uk Ввід, tr satır başı, cs/sk/hu/id/ms/fil Enter, hr Novi red, sr Нови ред, sl Nova vrstica, bg Нов ред, el Αλλαγή γραμμής, et Reavahetus, lv Jauna rinda, lt Nauja eilutė, ca retorn, he שורה חדשה, ar سطر جديد, fa خط جدید, ur نئی لائن, th ขึ้นบรรทัดใหม่, vi Xuống dòng, sw Mstari mpya, ko 리턴, ja 改行, zh-Hans 换行, zh-Hant 換行, and the Indic locales a transliterated "return" (hi रिटर्न and the same in bn, gu, kn, ml, mr, or, pa, ta, te).
- **"Go".** fr Accéder against fr-CA Aller; de Öffnen; ja 開く; ro Accesează; id Buka. Apple may use OK or a plain "go" word in some of these.
- **"Join".** es Conectarse against es-MX Unirse; it Accedi; pt-PT Entrar; ja 接続; ko 연결. The word changes by whether iOS means joining a network or a call.
- **"Emergency Call".** ja 緊急電話, ko 긴급 전화, zh-Hant 緊急電話, fil left in English as Filipino iPhones show it.
- **"Done".** it Fine, ca Fet, da OK, sw Nimemaliza: iOS may use OK in these.
- **"Delete" in the Indic, Urdu and Filipino locales.** Written as a verb (hi डिलीट करें, gu ડિલીટ કરો, or ଡିଲିଟ୍ କରନ୍ତୁ, ur حذف کریں, fil I-delete). Apple's VoiceOver may say a shorter noun.
- **Regional folders that copy their base language** (de-DE, fr-FR, es-ES, nl-NL, pt-BR, en-GB/AU/CA/IN, ar-SA, ur-PK, bn-BD, sl-SI and the -IN Indic folders): no regional word was found that differs. es-MX, fr-CA and pt-PT have their own values.
- **The two clipboard toasts, "Text storage full" and "Added · shortened to fit", in all 76 files.** These are not Apple's words, so only fit and tone need a check. The shortened toast takes the place of "Added!", so it reuses each file's own word for "Added!" and its separator from "Added · 1 free left". That is a middle dot only in cs, de, ko and nl; elsewhere it is a full stop or comma, and English reads "Added. Shortened to fit.". Least sure: ru/uk say the end was cut "by the limit" (по лимиту / за лімітом); sl "da gre zraven"; ja 収まるよう短縮しました and zh 已截短以符合上限 may be long for a toast; th เพิ่มแล้ว ตัดท้ายให้พอดี; and ur, hi, gu, kn, pa, or, which use a "so it fits" verb that was not checked with a native reader.

Scope: CutlingKeyboard/*.swift, Cutling/CutlingStore.swift, Cutling/CutlingWords.swift, Cutling/FillIn*.swift, Cutling/RichText.swift (preview paths).
Nothing was run on a device or simulator; every finding is from the code path. Anything not confirmed by a run is marked UNSURE.
Ranked by how many people it hurts.

## 1. Key click ignores Settings > Sounds & Haptics > Keyboard Feedback (all users with keyboard clicks off)
- File: CutlingKeyboard/KeyboardViewController.swift:107 (`KeyboardSound.play`), used at :233, :332, :361, :376, :1460, :1506, :1513. `AudioFeedbackInputView` (:362) exists but nothing calls `UIDevice.current.playInputClick()`.
- Person does: has Keyboard Feedback > Sound switched off (or is in a meeting), taps a card, space, delete or return.
- Happens: every press plays a system sound through `AudioServicesPlaySystemSound`, which does not read that switch.
- Should: Apple's keyboard is silent when the switch is off; the supported route is `playInputClick()` on an input view that adopts `UIInputViewAudioFeedback`.
- How I know: code path above; docs/research/fill-ins-press-feedback.md (Q2, "What Cutling should do" item 4) names the same gap and it is still open. Haptics: the three `UIImpactFeedbackGenerator`s (:127, :1427, :360 and the ones in AddKeyStyle/KeyboardButtonStyle) never read the Haptic switch and are never `prepare()`d, and `KeyboardButtonStyle.feedback()` (:360) builds a fresh generator per tap, so the first tap after a pause lands late. Whether haptics fire at all with Full Access off is UNSURE (research doc says no Apple statement).
- Fix: route the click through `UIDevice.current.playInputClick()`; keep one prepared generator per kind.

## 2. A fill-in left open shows its panel in the next field or app, with no time limit
- File: CutlingKeyboard/KeyboardViewController.swift:565 (`viewDidDisappear` clears handOff, needsFullAccess, trackpad but not `keyboardState.fill`); :482 and FillInRules.swift:84-90 (the 15-minute `lifetime` and the `anchor != nil` check run only in `FillSession.load()`, i.e. after a process restart).
- Person does: taps a cutling with blanks, then dismisses the keyboard (taps outside, switches app) without cancelling. Later focuses another field or another app.
- Happens: the same keyboard process is reused; `keyboardState.fill` is still set, so the fill-in bar and keys come back in the new field at any age. Return then types the earlier cutling into the wrong field (and `finish` deletes `session.typed` if the text before the cursor happens to end with it).
- Should: only a session that left for the person's own keyboard (it has an `anchor`) survives a hide, and only for 15 minutes, as docs/fill-ins.md line 32 says ("The session survives keyboard switches, 15 minutes").
- Fix: in `viewWillAppear`, drop `keyboardState.fill` (and the saved one) when `anchor == nil` or `startedAt` is older than `FillSession.lifetime`.

## 3. Globe key (iPad, iPhone SE class) is not a keyboard key
- File: CutlingKeyboard/KeyboardViewController.swift:1925-1938.
- Person does: on a device where `needsInputModeSwitchKey` is true (the file itself says the iPad draws no globe of its own) taps the globe, or holds it for the keyboard list.
- Happens: tap switches, with no press highlight, no click, no haptic (a bare `onTapGesture`, not `instantPress`). Hold does nothing: `handleInputModeList(from:with:)` is never called, so the person cannot pick a specific keyboard.
- Should: Apple requires a keyboard that shows its own globe to give the list on long press; Apple's globe lights and clicks like any key.
- Also: the label `Text("Next keyboard")` (:1933) is in no Localizable.strings file (checked de.lproj and en.lproj), so VoiceOver says it in English in every language.
- Fix: UIKit long-press recognizer calling `handleInputModeList`, `instantPress(sound: .modifier)` for the tap, add the string.

## 4. Large libraries: the whole list is filtered, sorted and diffed on every state change, including every trackpad step
- File: CutlingKeyboard/KeyboardViewController.swift:1829-1845 (`cutlingGrid` body), :1768-1778 (`wordMatches`), Cutling.swift `pinnedOrdered` (sorts all), CutlingKeyGrid.swift:195-230 (`apply`).
- Person does: has about 5,000 cutlings; holds the space bar and slides, or taps cutlings.
- Happens: `state.trackpad` toggling, and each `moveCursor` -> `refreshWordBeforeCursor` changing `wordBeforeCursor`/`wordSuggested`, re-run the body: `filter { !isExpired }` (5,000 `Date()` reads), a case/diacritic-insensitive `range(of:)` over all names, a 5,000-entry Dictionary, a stable sort of all 5,000, and `apply` rebuilds `[[Item]]` and compares it. All on the main thread, per cursor step.
- Should: the trackpad follows the finger at Apple's speed; the list work happens only when the list or the suggestion inputs change.
- UNSURE: magnitude not measured; the cost is O(n) several times per step, and the trackpad is the one gesture where lag is felt at once.
- Fix: cache `live`/`remaining` keyed on `store.cutlings` version and the minute; compute `wordMatches` only when `wordBeforeCursor` has 2+ chars and reuse; skip `apply` when nothing visible changed.

## 5. Every text-cutling tap does file I/O and a full index rebuild on the main thread before and after the text goes in
- File: KeyboardViewController.swift:848 -> CutlingWords.swift:74-85 (`learn` -> `change`, `NSFileCoordinator` write, decode and encode of `words.json`, then `post()` of the Darwin notice); the keyboard's own observer (CutlingWords.swift ~280) then calls `rebuild()`; :297 `rebuild` maps all 5,000 cutlings (`name + wordsSource`, up to 2,000 chars each, `RichText.plainText` for rich ones) on the main thread, and runs `SensitiveContentType.detect` for all of them in the background.
- Person does: taps a card with Suggest by Keywords on (the default) and a big library.
- Happens: `learn` runs before `deleteBackward`/`insertText`, so the typed text waits on a coordinated file write of a file that holds learned words for every cutling (up to 24 each). Right after, a notice triggers a main-thread O(n) copy (about 10 MB of transient strings at 5,000 x 2,000) and a CPU-heavy rebuild. Cold start does the same three times (init `rebuild()`, the 250 ms `$cutlings` debounce, and `rebuildIfChangedOnDisk` at the first `viewWillAppear`, since `wordsFileDate` starts nil).
- Should: the text appears at once; learning is off the tap's path and does not re-index everything for one cutling's entry.
- UNSURE: timings not measured; `NSFileCoordinator` can also wait on the app's presenters.
- Fix: do `learn` after the insert and off the main thread; have the process that posted skip its own notice, update one entry in the index instead of a rebuild; skip the second and third rebuilds at start.

## 6. Space-bar trackpad moves the wrong way in right-to-left text
- File: KeyboardViewController.swift:1144-1150 (`wanted = index + characters`, `goalX ... + characters * step`).
- Person does: in Arabic, Hebrew, Persian or Urdu text holds the space bar and slides right.
- Happens: across steps are logical index steps, so in an RTL paragraph the caret goes left while the finger goes right. Up/down use the glyph's visual x, so a diagonal slide mixes the two.
- Should: Apple's cursor follows the finger visually.
- How I know: no bidi handling anywhere in `cursorOffset`; the app ships ar, he, fa, ur.
- Fix: in a paragraph whose base direction is RTL, negate `characters` (and the goal-x step), or step by visual order with `NSLayoutManager`.

## 7. Delete keeps clicking and buzzing for 2 seconds when nothing can be deleted
- File: KeyboardViewController.swift:689-693 (`hadText = proxy.hasText`), BackspaceRepeat :1445-1520.
- Person does: puts the cursor at the start of a field that has text, or deletes everything before the cursor with text after it, and holds delete.
- Happens: `hasText` is true, so the repeat runs: a haptic and a delete sound every 100 ms for 2 s, deleting nothing; the word phase then returns false and stops.
- Should: Apple's key stops feeding back when there is nothing before the cursor.
- Fix: base `hadText` on `documentContextBeforeInput` being non-empty (keep the empty-field Delete that Mail's To field needs, but do not repeat).

## 8. A picture added from the clipboard shows as a grey tile in the keyboard
**Status: fixed (CutlingStore.swift).** `makeThumbnail` now runs in the keyboard too, off the main thread on the store's one-at-a-time queue, with ImageIO `kCGImageSourceCreateThumbnailFromImageAlways` as the app does, for a picture up to 6 megapixels (24 MB decoded at most, since a PNG is decoded whole before it is scaled); a camera original over that still waits for the app's `makeMissingThumbnails`. Pictures synced in while the app is closed arrive only through the app's engine, so they already get theirs there. Not run on a device or simulator.
- File: CutlingStore.swift:976-985 (`makeThumbnail` is compiled out under `KEYBOARD_EXTENSION` and the comment says the app makes it at its next launch); KeyboardViewController.swift:2132-2158 (`addImageFromClipboard`) then `newlyAddedID` scrolls to it.
- Person does: copies an image, taps Add > Add from Clipboard.
- Happens: toast "Added!", grid scrolls to the new card, which draws the placeholder (no thumbnail file) with its "Image: date" name, until the person opens Cutling.
- Should: the new card shows its picture. Same for pictures synced in while the app is closed.
- Fix: write a small thumbnail in the keyboard with ImageIO `kCGImageSourceCreateThumbnailFromImageAlways` (a few hundred KB peak), not a full decode.

## 9. Return key is read by VoiceOver as its symbol
- File: KeyboardViewController.swift:1961-1976 (label set only during a fill-in), `ReturnKeyInfo` :1363.
- Person does: uses VoiceOver in a field whose return key is Send, Search, Go, Done, Next, Join, Route or Continue.
- Happens: the key is a button with no label, so it reads the symbol's description ("arrow up", "checkmark", "magnifyingglass", "return left").
- Should: "return", "Send", "Search", "Go", "Done", "Next" as Apple's keyboard says them.
- UNSURE: the delete key (:1941) also has no label or button trait of its own and relies on the symbol's description.
- Fix: map `returnKeyType` to a localized label; label delete "Delete" with the button trait.

## 10. Expired cutlings are purged differently by the keyboard than by the app
**Status: fixed (CutlingStore.swift), one rule for both processes.** Every removal, an expiry or the keyboard's own Delete, goes through `softDelete`: the app moves it to Recently Deleted and deletes it from iCloud; the keyboard queues it in `Lists/deleted-elsewhere.json` with its picture kept, and the app takes the queue in at every load and reload. Nothing in CutlingKeyboard/ needs to change. Details in data.md 7.
- File: CutlingStore.swift:473-518 (`purgeExpired`, `#else` branch for the extension), run from `CutlingStore.init -> load()` on every keyboard start and from the purge timer.
- Person does: sets an expiry on a cutling; the keyboard happens to wake first.
- Happens: the keyboard removes it and hard-deletes its image file; no Recently Deleted entry, no `enqueueDelete` for CloudKit. If the app wakes first the cutling is recoverable for 30 days and the delete is synced. The main app's `loadIfChanged` (:404-428) never enqueues deletes for what the keyboard dropped.
- Should: one rule (the data model promises 30-day recovery for deletions).
- UNSURE: whether the app's sync reconciles a record that vanished locally.
- Fix: the keyboard leaves expired cutlings in the file (it already hides them with `isExpired`) and lets the app purge.

## 11. Values and clips are cut short without a word
**Data-layer part fixed:** `canAdd(.text)` refuses once the 5,000,000-character total is used up, so the keyboard's existing guard stops the empty "Clip: ..." card. For the keyboard owner: that refusal's reason is the new key "You've reached the maximum of %lld characters across your text cutlings. Delete some text to add more.", translated in Cutling/*.lproj but not in CutlingKeyboard/*.lproj, which I left to you; copy that line from each locale if the keyboard shows the reason.
- Paste in a fill-in: KeyboardViewController.swift:1000 `prefix(FillInMemory.maxValueLength)` (200). A pasted address block or message is cut at 200 characters, mid-word; same at :1176 for a value typed on the person's own keyboard (`session.typed` keeps the full text, the inserted value gets 200).
- Add from Clipboard: :2161-2163 cuts to `textLimit`; the person gets "Added!" with no sign the clip lost its tail. When the 5,000,000-character budget is used up `textLimit` is 0, `prefix(0)` is "", `findDuplicateText("")` is nil, and an empty cutling named "Clip: ..." is added.
- Should: tell the person (toast "Clip shortened") and refuse an empty clip; let a pasted value run to the cutling's own limit or say it is cut.

## 12. `hasFullAccess` in the App Group can stay true after Full Access is turned off
- File: KeyboardViewController.swift:494 writes the flag; the comment at :473 says shared defaults take no write without Full Access. Readers: KeyboardStatus.swift:30, CutlingApp.swift:141, MainContentView.swift:162, KeyboardView.swift:52.
- Person does: turns Full Access on, uses the keyboard, then turns it off.
- Happens: the keyboard cannot write `false`, so the app keeps showing Full Access as on and hides the setup nudge.
- UNSURE: depends on the shared-defaults write failing exactly as that comment says.
- Fix: record `false` where the app can read it without the keyboard (for example have the app compare against a timestamp written only while access is on), or treat the flag as stale after N days without a write.

## 13. Reordered keys keep their old face; the Inserted mark can fail to show
- File: CutlingKeyGrid.swift:215-231. When the order of ids changes, the snapshot is applied without `reconfigureItems`; only the unchanged-order branch reconfigures.
- Person does: (a) a pin toggle, rename or iCloud change arrives with the keyboard up (Darwin reload) in the same update as a reorder; (b) taps a card whose tap also changes the Suggestions row (typing it learns words, `wordSuggested` changes, the card moves up).
- Happens: moved or renamed cards keep the old pin mark or name until the next update; in (b) `isCopied` is baked into the cell at configure time, so the Inserted mark may never draw on the moved card.
- UNSURE: not seen on screen; the next unchanged-order `updateUIView` fixes it, which is why it will look intermittent.
- Fix: after applying a changed snapshot also `reconfigureItems` on the visible items.

## 14. Smaller items
- `{clipboard}` with Full Access off types nothing (KeyboardViewController.swift:858 passes "" as the clipboard) and says nothing; a one-line hint would match how image cards ask for Full Access.
- Repeated taps: `markApplied` (:1038) clears after 1.2 s from the first tap, so a second tap on the same card within that window loses its mark early; `flashToast` (:2216) and `showExisted` start a new timer per call and an earlier timer hides the later toast.
- `InstantPress.track` (:146-157): after a vertical drift above 8 pt cancels the press, drifting back under 8 pt presses again with a second haptic and click, and lifting then fires the key; Apple's key does one press only.
- Suggest by Keywords switched off in the app while the keyboard is suspended: `refreshWordSuggestions` (:820) returns early when the context is unchanged, so the old Suggestions row stays until the text changes (`rank` checks `enabled`, but is not called).
- `keyboardAppearance` of the field is never read (grep: no match). UNSURE whether iOS 26/27 sets the input view's trait from it; if not, a dark-appearance field in a light-mode phone gets a light keyboard, unlike Apple's.
- `clipboardImageData` (:2100-2113): a pasteboard image offered only as HEIC falls to `UIPasteboard.general.image` then `pngData()`, a full decode and re-encode in a 77 MB process (the comment at :628 warns about exactly this on the copy path). UNSURE which formats Photos puts on the pasteboard.
- Fill-in bar's close button (FillInPanel.swift:48-57) has no press highlight, click or haptic, unlike every other key.

## Outcomes (keyboard session)
1. Sound: owner decision. `playInputClick()` honours the Keyboard Feedback switch but has one click only; Apple's delete and modifier clicks differ, and the owner judged the current sounds accurate. Haptic generators unchanged.
2. Fixed: a fill-in survives a hide only in the same field (documentIdentifier) or after leaving for the person's keyboard, within 15 minutes (`FillSession.survivesHide`).
3. Fixed: globe is a UIControl handing every touch to `handleInputModeList(from:with:)` (tap next, hold list), lights and clicks; label localized.
4. Not changed: per-step cost unmeasured; needs a 5,000-card trace before touching the list pipeline.
5. Partly: `learn` now runs off the main thread so the tap's text is not held by the words.json write; the rebuild-on-own-notice remains (unmeasured).
6. Fixed: across steps reverse in a right-to-left paragraph (`isRightToLeft(paragraphOf:in:)`).
7. Fixed: Delete repeats only with text before the cursor.
8, 10: CutlingStore.swift, handed to the data fixer.
9. Fixed: return key reads Send/Search/Go/Done/... and delete reads Delete, in 76 languages.
11. Fixed: fill-in paste and own-keyboard values go in whole (to the 10,000 cutling limit); Add from Clipboard says "Added · shortened to fit" when cut and "Text storage full" with no room, never saving an empty cutling.
12. Not changed: no API tells the app Full Access was turned off; needs a design.
13. Fixed: a changed snapshot reconfigures the keys that were on screen.
14. Fixed: one click per touch, a scroll-cancelled press stays cancelled; Inserted mark, toasts and the existed glow count from their latest showing; suggestions re-ranked on every show; the field's keyboardAppearance is followed. Not changed: {clipboard} hint without Full Access, HEIC pasteboard decode, fill-in close-button feedback.
