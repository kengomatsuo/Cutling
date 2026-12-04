# Setup guide for Cutling 2.0: build spec

Cards REL-65, REL-67 and REL-68. Written 2026-12-04 from the step-by-step comparison in
[docs/research/onboarding/keyboard-setup-compare.md](../../research/onboarding/keyboard-setup-compare.md) (its sheets K0 to
K5 and its ten ranked changes) and, for the closing pages, the references in
`docs/research/onboarding/first-run-compare/notes.md`. Not approved yet: the owner picks from the images first. Nothing in
the app has been changed.

Scope: the setup guide's six pages (Welcome, Add the Keyboard, Try It, What You Can Do, Sync Across Devices, You're All
Set), the About Full Access sheet, and Cutling's page in Settings. The walkthrough (`Cutling/TutorialOverlay.swift`) is
REL-69 and is not touched here.

## What is delivered

| What | Where |
|---|---|
| Mocks: each page whole, light and dark, today's page beside the best app's and the new one, 22 sheets | `~/Downloads/Claude/cutling-keyboard-setup/` |
| Start here: the six pages in order | `00-the-setup-guide-light.png`, `-dark.png` |
| Each new screen alone, for the builder's side-by-side | `screens/<id>-light.png`, `-dark.png` in that folder (16 screens) |
| Data file: every word, size, colour, symbol, time, state and storage key | [keyboard-setup/spec.json](keyboard-setup/spec.json) |
| The mock, drawn only from that file | [keyboard-setup/mock.html](keyboard-setup/mock.html) |
| Check script | [keyboard-setup/check.mjs](keyboard-setup/check.mjs) |
| Renderer | [keyboard-setup/render.mjs](keyboard-setup/render.mjs) |
| Today's pages as shot, the references, the symbols | `keyboard-setup/shots/`, `refs/`, `sym/` |

`node render.mjs <folder>` redraws every image. `node check.mjs --images <folder> --doc ../keyboard-setup.md` prints any
number or sentence the mock or this page's value tables hold that `spec.json` lacks; its output is at the end of this
page. The three drawn loops play in a browser: serve the folder and open `mock.html?screen=A1&play=1` (`F1`, `T1`).

`spec.json` is the source. Where this page and the file disagree, the file wins and this page is wrong.

`.gitignore` keeps only the `.md` files under `docs/plans/`, so the `keyboard-setup/` folder is on this Mac's disk and in
no commit. Whoever commits this page adds the folder with `git add -f`.

In the light sheets the Now column is the page as shot on 2026-12-04 (`keyboard-setup-compare/cutling/c01` to `c20`). No
dark shots exist, so in the dark sheets the Now column is redrawn from the source by the same code that draws the new
pages, and says so.

## The design in one paragraph

Cutling already has the shortest road to a working keyboard of any app compared, and keeps it: no page is added. The two
pages where a person acts become numbered steps, and each gets a picture the app draws itself. On Add the Keyboard the
picture is Settings' own rows at their real size, in iOS's words for the person's language, tapping themselves: Keyboards,
then the Cutling switch, with Allow Full Access appearing under it and left off. The lines under it start with the thing
to touch and end with the way back, and Full Access moves under the word Optional with the two sentences that answer
Apple's alert. Try It becomes Switch to Cutling, since the hold on the globe is the one gesture nobody can guess: its one
line follows the keyboard on screen, a drawn keyboard corner plays the hold and the slide, and Continue arrives only when
a cutling has been typed. The three closing pages each shrink to one glance and say only what is true: three ways to add
a cutling, a sync switch named for what it is and already on, and a last page that lists what is on.

## Page by page

| Page | Where it teaches worse today | Best elsewhere | What changes | Sheet |
|---|---|---|---|---|
| Welcome | Does not say how short setup is. Its privacy row says sync is off until turned on; 2.0 starts it on | Gboard counts the steps on its first screen; Apple Journal is the shape Cutling has | A grey line under the title, "Set up in two steps."; the privacy row's sentence | `01-welcome` |
| Add the Keyboard | An English recording 155 pt wide in all 76 languages, which turns Full Access on; Full Access is numbered as a step; no way back is named; nothing helps a person who lands on Settings' first page | Grammarly plays a drawn picture of Apple's rows and counts the steps; Wispr Flow draws only the rows that matter and answers the fear beside the switch | Step 1 of 2; Settings drawn by the app in the person's language; lines led by symbols; the way back; a line for the lost that shows only on a failed return; Optional | `02-add-the-keyboard` |
| About Full Access | The switch was shown only in the recording; its first row is English in every other language | Wispr Flow puts the reassurance on a drawing of the switch | The drawn rows, here tapping Allow Full Access. Words unchanged; the first row gets translated | `03-about-full-access` |
| Try It | One grey line in the smallest type, the same whichever keyboard is up; Continue before anything is tried; switching back never taught | Grammarly pictures the menu with its row lit; Wispr Flow makes the instruction the largest type and holds Next until the try | Title Switch to Cutling, Step 2 of 2; Keyboard Added in the bar; a line per state; the drawn globe; Skip in the bar; Continue on success; how to switch back | `04-switch-to-cutling` |
| What You Can Do | Seven rows over two screens; the first two repeat what was just done by hand; Continue waits for the scroll | Sundrop: three rows; Craft: one thing a page, never held | Three ways to add a cutling and the warning, on one screen; Continue live at once | `05-what-you-can-do` |
| Sync Across Devices | Says "Turn on" over a switch that is on; the label is a verb; nothing says what off means | MacroFactor: switch and sentence as one object; stoic: where the data goes | One row in the guide's row shape, a true sentence, and what off means | `06-sync-across-devices` |
| You're All Set | Says "tap" the globe, the third name for one gesture; says nothing of what was set up | Facebook lists what was done; Messenger gives each item its state | What is on, read live, then the gesture in the same words as every page | `07-youre-all-set` |
| Cutling's page in Settings | Says nothing about setup | Grammarly prints its steps there | A first group whose footer is the two lines | `08-cutlings-page-in-settings` |

`09-small-iphone-and-ipad` shows the two step pages on an iPhone SE and in an iPad form sheet. `10-motion` shows the
three loops frame by frame and the touch mark's speed and acceleration across the seam.

## Decisions, and what is left out

| Decision | Why |
|---|---|
| The recording and its two mp4 files go; the app draws the rows | REL-67: a recording is one language. The rows' words are read from sentences every locale already has, so they cost no translation and cannot disagree with the line beside them |
| The drawn rows take no touch, are hidden from VoiceOver, and a mark taps them by itself | The still drawing of Settings was dropped once because it looked pressable (ASG105). A picture that moves by itself with a touch mark on it reads as a demonstration; the lines beside it carry the same content for VoiceOver |
| The loop leaves Allow Full Access off | It is optional (App Review 4.4.1). The row is shown, in iOS's words, so the person knows where it is; turning it on is played only on About Full Access, which a person opens by choice |
| Apple's alert is never drawn | A drawn copy of a system alert invites a tap and imitates iOS. The Optional lines and the sheet's third row answer it in words |
| The count is the page's subtitle | It keeps every title where it is, needs no new control, and is one string. Numbered discs on the lines would then be a second count, so the lines lead with symbols |
| No Continue on Switch to Cutling until a cutling is typed; Skip in the bar | A green button that leaves before the try teaches nothing; Wispr and Grammarly both hold it. Skip stands where Set Up Later stood a page earlier, so nobody is held |
| The globe picture shows bars for the other keyboards and blank keys | Every person's keyboard list and letters differ; the only word in it is the keyboard's own name |
| The line for the lost shows only after a failed return | It never shows to someone who needed no help. If the device check finds Open Settings lands on Settings' first page, it is the first line from the start (`rules.settingsLanding`) |
| Welcome keeps its shape and gets no icon | Every page's title starts at the same height; an icon over one title would break that |
| What You Can Do drops Switch, Insert, Copy Images and Storage Limits | Switch and Insert were just done by hand (Switch returns as the first row if the try was skipped); images are on Welcome, and the keyboard says Copied when one is tapped; the limits are in Settings and in their own alert |
| Reused strings wherever one exists | Each new sentence is hand-translated 76 times. Ten are new; 47 are reused as they are |

Left out, with where it goes:

- **The library after setup and the More menu.** The research's change 8 (a reminder in the library after Set Up Later;
  the warning triangle on Keyboard Setup only when the keyboard is off, never for Full Access alone, `MainContentView`
  `refreshKeyboardStatus`) is not a setup page. It belongs with REL-69. One thing depends on it: You're All Set now shows
  Full Access as a plain Off beside Optional, and the More menu's triangle a moment later says the opposite.
- **The walkthrough.** REL-69. References saved for it are rows 10 to 15 of `first-run-compare/notes.md`.
- **A picture on the iPhone SE's Switch to Cutling page.** Under 120 pt is left above the keyboard there, so the line
  teaches alone (`breakpoints.small`).

## Words

New strings, each hand-translated into all 76 locale folders. Bold marks a name iOS shows; the translator writes it as
iOS 27.2 shows it in that language (REL-29).

| Key in `spec.json` | Swift key | Where |
|---|---|---|
| `welcome.subtitle` | `Set up in two steps.` | Welcome, subtitle |
| `welcome.private.detail` | `No account, nothing collected. Cutlings sync only through your own iCloud.` | Welcome, third row |
| `count` | `Step %lld of %lld` | Subtitle of Add the Keyboard and Switch to Cutling |
| `add.back` | `Tap %@ **Cutling** at the top of the screen to come back.` | Add the Keyboard, second line. `%@` is `Image(systemName: "arrowtriangle.backward.fill")` |
| `add.lost` | `If you don’t see **Keyboards**, scroll to the bottom of Settings and find **Cutling** among your apps.` | Add the Keyboard, third line, lost state only |
| `try.skip` | `Skip` | Switch to Cutling, toolbar |
| `try.next` | `Cutling works this way in every app. To go back to your usual keyboard, touch and hold the globe key again.` | Switch to Cutling, under the green line |
| `sync.detail` | `iCloud keeps your cutlings up to date on every device signed in to your Apple Account.` | Sync Across Devices |
| `sync.off` | `Off: cutlings stay on this device.` | Sync Across Devices, under the sentence |
| `sync.unavailable` | `Sign in to iCloud in Settings to sync.` | In place of `sync.off` when the device has no iCloud account |

One more needs translating though it is not new: the first row of About Full Access ("Full Access lets the keyboard copy
a saved image and add what you copied, and find a name or number in it when you tap Look in Copied Text.") is a key in no
locale but English, so 71 locales show it in English today (`spec.json` `untranslated`; found by `check.mjs`).

Reused as they are (the 47 keys of `spec.json` `existingCopy` not ending in `.old`; `check.mjs` finds every one in all 71 other locales, with the one exception above): the titles, "Tap
**Keyboards** and enable **Cutling**.", "Turn on **Allow Full Access** so the keyboard can copy images to your
clipboard.", "Optional", "Cutling types your text without it.", "Cutling has no account and collects nothing. What you
type is never sent anywhere.", "Switch to Cutling", "Touch and hold the globe key on your keyboard, then choose Cutling.",
"Tap a cutling and it's typed where you're writing.", "Keyboard Added", "Save from Anywhere", "Share text, links or images
to Cutling from any app.", "iCloud Sync", "Full Access", "On", "Off", and the rest.

No longer shown once every card is built (`spec.json` `retired`): the old subtitles, the three numbered lines' first, Try
It's title, subtitle and hint, five rows of What You Can Do, the old sync sentence and label, the old All Set sentence,
and the recording's two VoiceOver strings. They stay in the strings files until the unused-key check says no other screen
uses them.

## Settings in iOS's words

The drawn rows show three words: Keyboards, the keyboard's name, and Allow Full Access. They are read at run time from the
bold runs of two sentences every locale already has:

| Word | Sentence | Bold run |
|---|---|---|
| Keyboards | `Tap **Keyboards** and enable **Cutling**.` | first |
| the keyboard's name | the same | second |
| Allow Full Access | `Turn on **Allow Full Access** so the keyboard can copy images to your clipboard.` | first |

`AttributedString(localized:)` gives the runs; the run with strong emphasis is the word. All 76 locales carry the runs
(German: Tastaturen, Vollen Zugriff erlauben; Japanese: キーボード, フルアクセスを許可; Arabic: لوحات المفاتيح, السماح بالوصول الكامل). REL-29
set them to iOS 27.2's names, so the picture shows what Settings shows, and it can never show a word the line beside it
does not. The second run must equal the keyboard extension's `CFBundleDisplayName` in that locale; where a locale writes
the name differently in the sentence, the sentence is the one to fix.

## The two drawn pictures

Both are new SwiftUI views with `allowsHitTesting(false)` and `accessibilityHidden(true)`, pinned at
`dynamicTypeSize(.large)` (a picture of Settings is compared by shape; the lines beside it scale), mirrored in
right-to-left languages as Settings is. With Reduce Motion on, or Auto-Play Animated Images off, each holds its still
frame and nothing moves.

**SettingsDemo** (`component.settingsDemo`), in place of `SettingsDemoVideo` and `settings-demo-light.mp4` and
`-dark.mp4`. Mode `add` on Add the Keyboard, mode `fullAccess` on About Full Access.

| Part | Mock | Built |
|---|---|---|
| Frame | Content width by 204 (mode `fullAccess`: 156), radius 24, 1 pt `separator` stroke, `systemGroupedBackground` | |
| Bar | 40 high, title `headline`, back chevron 15 pt at 16 from the leading edge (second page only) | |
| Card | Inset 14, 6 under the bar, 14 above the frame's foot, radius 20, `secondarySystemGroupedBackground` | |
| Row | 48 high, 16 side padding, label `body`, separator 0.5 inset 16 | |
| Row icon | 29 square, radius 7, `systemGray`, keyboard symbol 15 pt white, 12 before the label | |
| Switch | 51 by 31, knob 27, 2 inset; chevron 13 pt `tertiaryLabel` | |
| Placeholder rows (first page) | A 29 square and a bar 10 high, radius 5, 132 and 96 wide, `systemFill` | |
| Touch mark | 44 circle, 2 pt ring; enters at 0.7 scale, rests at 1, presses to 0.86; lands at 0.72 of the width on the Keyboards row, on the switch's centre otherwise | |

First page: two placeholder rows, then Keyboards with its icon and chevron, under the title of the keyboard's name. Second
page: the keyboard's name with a switch, then Allow Full Access with its icon and a switch, under the title Keyboards.

| Loop `add`, 7 seconds long | Mock |
|---|---|
| Mark appears on Keyboards, over 0.2 | 1.2 |
| Tap; the row darkens for 0.1 | 1.8 |
| Second page pushes in over 0.35, the first sliding 0.3 of the width and fading | 1.9 |
| Mark appears on the Cutling switch | 3.2 |
| Tap; the knob crosses in 0.25 | 3.8 |
| Allow Full Access grows in under it over 0.3, its switch off | 4.1 |
| Dissolve back to the start over 0.4 | 6.6 |
| Still frame (Reduce Motion): the end, at | 5 |

| Loop `fullAccess`, 4.4 seconds long | Mock |
|---|---|
| Start: Cutling on, Allow Full Access off | 0 |
| Mark appears on the Allow Full Access switch | 1 |
| Tap; the knob crosses in 0.25 | 1.6 |
| Dissolve back over 0.4 | 4 |
| Still frame: the start, at | 0.5 |

**GlobeDemo** (`component.globeDemo`), on Switch to Cutling while another keyboard is up.

| Part | Mock | Built |
|---|---|---|
| Frame | 326 by 180 at design size, radius 24, 1 pt `separator` stroke, the keyboard's own background | |
| Blank keys | 8 a row, 32 by 38, radius 6, 6 apart, from 14; rows at 12 and 60 | |
| Globe | 26 pt at 18, 138; microphone 22 pt, 20 from the trailing edge | |
| List | 196 wide from 8, its foot 52 above the frame's foot, radius 22, padding 8; two bars (118 and 84 wide) in rows 32 high; the keyboard's name in a row 44 high, label inset 14 | |
| The lit row | Radius 14 fill behind the name | |
| After the choice | One key 150 by 56 at 14, 14, radius 10, the starter's symbol 15 pt and two bars | |

On iPhones with a home button and on iPads the globe is the second key of the bottom row, and the picture draws it there
(layout `inRow`, the globe's centre 80 from the leading edge) with the list rising from it.

| Loop `globe`, 5 seconds long | Mock |
|---|---|
| Mark appears on the globe | 0.8 |
| Press, and stay pressed | 1 |
| The list opens over 0.25, growing from 0.9 scale at its lower leading corner | 1.5 |
| Mark slides to the keyboard's name over 0.6, on `s(u) = 6u^5 - 15u^4 + 10u^3` | 2 |
| The row lights | 2.45 |
| Release: mark and list fade in 0.25; the keys change to Cutling's over 0.3 | 3 |
| Unseen, the mark glides back to the globe over 0.6 | 3.4 |
| Dissolve back over 0.4 | 4.6 |
| Still frame: the list open, the row lit, at | 2.8 |

Every loop ends on a rest and returns by a dissolve, so the seam is a rest on both sides. The touch mark is invisible
from its release to its next appearance, and on the globe loop it glides back while invisible, so its position never
jumps. `check.mjs` measures the mark across the seam: speed 0, acceleration 0, jump 0. The first render of the plot showed
a jump of 138 pt at the seam, which is why the glide back exists.

## System controls and assets

| Need | Where |
|---|---|
| `AppleSheetPage` gains `buttonHidden`, which leaves the bottom bar out | Switch to Cutling, until the try works |
| `ToolbarItem(placement: .principal)` holding a green `Label` | Keyboard Added, on Switch to Cutling |
| `ToolbarItem(placement: .topBarTrailing)` `Button("Skip")` | Switch to Cutling |
| `SystemKeyboardRecorder.cutlingUp` made observable (it already hears `keyboardShown` and `keyboardHidden`) | The line's state |
| `scenePhase` and `KeyboardStatus` | The lost state on Add the Keyboard |
| `FileManager.default.ubiquityIdentityToken` | Sync Across Devices, no iCloud account |
| `Settings.bundle/Root.plist`: one `PSGroupSpecifier` with `Title` and `FooterText`; a `Root.strings` in each locale folder | Cutling's page in Settings |
| SF Symbols: `keyboard`, `arrow.uturn.backward`, `arrowtriangle.backward.fill`, `questionmark.circle`, `photo.on.rectangle`, `globe`, `hand.tap`, `checkmark.circle.fill`, `lock.shield`, `icloud`, `square.and.arrow.up`, `doc.on.clipboard`, `exclamationmark.triangle.fill`, `chevron.left`, `chevron.right`, `mic`, `hand.wave.fill` | `spec.json` `symbols` |
| New files: none but Swift views and strings. No recording, no image | |
| Removed: `Cutling/settings-demo-light.mp4`, `-dark.mp4`, `Cutling/SettingsDemoVideo.swift`, `scripts/record-settings-demo.sh`, `scripts/render-settings-demo.sh`, `CutlingUITests/SettingsDemoRecordingUITests.swift` | REL-67a |

Storage (`spec.json` `storage`): `setupOpenedSettings` and `setupTypedOnce`, both `Bool` in `UserDefaults.standard`, each
written once.

The one text field is on Switch to Cutling. iPhone: it takes focus as the page appears, sits 25 pt under the header and
never moves; the page's bottom inset is the keyboard, nothing under the field needs scrolling because the picture is
sized to the room, and when the try works Continue appears 4 pt above the keyboard, which stays up. iPad: the form sheet
moves up with the keyboard as iOS moves every form sheet. Android: n/a, Cutling ships on iOS and macOS only.

## Cards

Each card's proof is the builder's own screenshots, on an iPhone and an iPad in light and dark, set beside the named mock
image at the same scale, with the card's value table filled in: the mock's value beside the value measured on the built
page. Any difference is a defect on the card. Cards that change no layout say so.

Build order: REL-65a's device check first; REL-67b's strings can run beside everything; REL-65a and REL-65b need REL-67a.

### REL-65a. Add the Keyboard counts its steps, leads each line with the thing to touch, names the way back, and marks Full Access optional

Touches `SetupGuide.addPage` and `SetupStepLine` in `Cutling/SetupFlows.swift`. Mock: `screens/A1`, `A2`, `A1s`, `A1p`;
sheets `02`, `09`.

Acceptance:
- On an iPhone and an iPad on iOS 26 or later and an iPhone on iOS 17, the page that Open Settings lands on is written on
  the card. If it is Settings' first page on any of them, `add.lost` is the first line from the start on that system.
- The subtitle reads "Step 1 of 2".
- Under the picture are two lines, each led by a symbol in the brand colour in a 24 pt column: `keyboard` with the
  Keyboards sentence, `arrow.uturn.backward` with `add.back`. No numbered disc is on the page.
- Under them, the word Optional, then the Allow Full Access sentence led by `photo.on.rectangle` in `secondaryLabel`, then
  the two sentences from About Full Access in `footnote`.
- After Open Settings is pressed and the app returns to the front with the keyboard still off, `add.lost` is a third
  line, led by `questionmark.circle`, and stays. It is absent on a first visit to the page.
- When the keyboard turns on, the guide moves to Switch to Cutling as it does today, with or without a relaunch.
- `openSettingsButton`, `aboutFullAccess` and `setupLater` keep their identifiers.

| Element | Mock | Built |
|---|---|---|
| Picture to first line | 16 | |
| Line | Symbol column 24, symbol 17 pt, 12 to the text, lines 12 apart, text `subheadline` | |
| Optional | 22 above, 8 below, `subheadline` semibold `secondaryLabel` | |
| Optional details | 4 under the sentence, 2 apart, `footnote`, in the text column | |

Contexts: language (76 locales; in right-to-left ones the inline mark points the other way, as iOS's does, and the
symbols lead from the right); Reduce Motion (the picture is still, the lines unchanged); device (iPhone SE: the page
scrolls to Optional, `A1s`; iPad form sheet: 88 pt insets, `A1p`; Dynamic Type: the lines scale, the page scrolls); data
(n/a: the page reads none); client (iOS 17 has no Apps page in Settings, which is why `add.lost` names none; iOS relaunches
the app when the keyboard is switched, so `setupOpenedSettings` is stored); entry (first launch, Keyboard Setup Guide in
the keyboard manager, Keyboard Setup in the More menu: all open the same `SetupGuide`); way out (Set Up Later, back).
What the account bought, who acts: n/a, one person, no gate.

Neighbours: every route to the same outcome (the keyboard can also be added through General, Keyboard, Keyboards, Add New
Keyboard; `KeyboardStatus` reads the result, so the guide moves on by either road); replay (opening the guide again with
the keyboard on skips this page, as today); the list is closed (`SetupStepLine` has no other user; `OnboardingCaptureUITests`
and `SetupChecksUITests` find the page by the identifiers kept above); a resume finds its work (`setupOpenedSettings`
survives the relaunch; it is never cleared, and once the keyboard is on the page is not shown). Exits, ownership, partial
failure, old client: n/a, one flag written once on one device.

### REL-67a. Settings is drawn by the app in iOS's words for the person's language, and the English recording is gone

New `SettingsDemo` view; removes the files listed under System controls. Touches `Cutling/SetupFlows.swift`
(`addPage`, `FullAccessSheet`) and `.claude/rules/app-code.md`, which names the recording. Mock: `screens/A1`, `A2`, `F1`;
sheets `02`, `03`, `10`.

Acceptance:
- In every one of the 76 locales the picture on Add the Keyboard shows that locale's Keyboards and Allow Full Access as
  the bold runs of its two sentences give them, and the keyboard's name; a screenshot per locale is on the card.
- No mp4 is in the app bundle, and no file named in the removal list remains.
- The loop runs as the `add` table gives it, and on About Full Access as the `fullAccess` table gives it; a film of each
  beside `mock.html?screen=A1&play=1` and `F1` is on the card.
- A touch on the picture does nothing. VoiceOver does not stop on it.
- With Reduce Motion on, or Auto-Play Animated Images off, the picture shows its still frame and does not move.
- In a right-to-left language the chevron, the switches and the push are mirrored.
- At the largest Dynamic Type size the picture's rows are the size they are at the default size.

The value table is the SettingsDemo table above; the times are the two loop tables, in seconds.

Contexts: language (the point of the card; a locale whose sentence lost its bold runs would show nothing, so `check.mjs`
counts them: 76 of 76); switches (Reduce Motion, Auto-Play Animated Images, Increase Contrast: the stroke is `separator`
and follows it); device (the picture is the content's width on every device and is never scaled); client (iOS 17 to 27:
the rows are Cutling's drawing, so they look the same on all; they follow iOS 27's look); entry (both pages that host
it). Account, who acts, data: n/a.

Neighbours: the list is closed (every reader of the recording: `SettingsDemoVideo.swift`, the two scripts, the recording
test, the two mp4 resources in the project, `.claude/rules/app-code.md`, the two VoiceOver strings; `docs/research` keeps
its frames); absent differs from failing (a sentence with no bold run draws the row without a label and logs it in
DEBUG; it never crashes). Writes: none.

### REL-65b. About Full Access shows which switch

Touches `FullAccessSheet`. Mock: `screens/F1`; sheet `03`.

Acceptance:
- Between the subtitle and the first row stands `SettingsDemo` in its `fullAccess` mode, 22 pt above the rows.
- The three rows and the button are as today.
- The first row's sentence is in the person's language in all 76 locales.

| Element | Mock | Built |
|---|---|---|
| Picture height | 156 | |
| Picture to first row | 22 | |

Contexts: language (as REL-67a); device (on a 667 pt screen the sheet scrolls; the picture is first, so it is seen);
entry (the link on Add the Keyboard only). Others n/a. Neighbours: n/a, the sheet reads and writes nothing.

### REL-65c. Try It becomes Switch to Cutling: a line that follows the keyboard, the globe pictured, and Continue when it has typed

Touches `SetupGuide.tryPage` and `TryField` in `Cutling/SetupFlows.swift`, `AppleSheetPage` in `Cutling/AppleSheet.swift`
(`buttonHidden`), `SystemKeyboardRecorder` in `Cutling/SystemKeyboardHeight.swift`. New `GlobeDemo` view. Mock:
`screens/T1`, `T2`, `T3`, `T1s`, `T1p`; sheets `04`, `09`, `10`.

Acceptance:
- Title "Switch to Cutling", subtitle "Step 2 of 2". The bar's centre shows a green check and "Keyboard Added" while the
  keyboard is on.
- While the field is empty and Cutling's keyboard is not the one up: the line is the touch-and-hold sentence in `body`,
  led by `globe`; under it the globe picture; no bottom button; Skip in the bar.
- When Cutling's keyboard comes up: the picture is gone and the line is the tap sentence, led by `hand.tap`. When the
  person switches away again without typing, the first state returns.
- When the field holds a text cutling's value: the green line, then `try.next`; Continue is at the bottom; Skip is gone.
- Skip and Continue both go to What You Can Do. The first time the try works, `setupTypedOnce` is set.
- The picture is 180 pt tall when that much room is left above the keyboard less 16; with less it shrinks keeping its
  shape; under 120 it is absent. On a phone with a home button and on an iPad its globe is in the key row.
- The loop runs as the `globe` table gives it; a film beside `mock.html?screen=T1&play=1` is on the card.
- `keyboardTestField` and `continueButton` keep their identifiers; `-OPEN_TRY_IT` still opens this page.

| Element | Mock | Built |
|---|---|---|
| Field | 44 high, radius 22, 16 side padding | |
| Field to line | 12 | |
| Line | Symbol column 24, symbol 20 pt, 12 to the text, `body` | |
| Line to picture | 12 | |
| Picture | 326 by 180 on an iPhone 17 | |
| Green line | Symbol 15 pt, 6 to the text; `try.next` 6 under it, `subheadline` `secondaryLabel` | |
| Bar status | Symbol 15 pt, 5 to the text, `subheadline` semibold `systemGreen` | |
| Continue | 52 high, 4 above the keyboard | |

Keyboard: as under System controls. The field never moves; nothing rides the keyboard until Continue does.

Contexts: language (two reused sentences and two new strings; the picture's one word is the keyboard's name); switches
(Reduce Motion: the picture holds its still; Full Access off: the try works without it); device (iPhone SE: line alone,
`T1s`; iPad: `T1p`; a hardware keyboard: no keyboard on screen, the line and picture show and Skip is the way on;
landscape: under 120 pt of room, so the line alone); data (the tap sentence names no cutling, so it holds for a library
with no Try Me; a library of images only cannot finish the try, and Skip is the way on); client (the page reopens here
after iOS relaunches the app, as today); entry (after Add the Keyboard, straight from Welcome when the keyboard is on,
`-OPEN_TRY_IT`); way out (Skip, back, Continue). Account, who acts: n/a.

Neighbours: every route to the same outcome (the keyboard reaches the field by the globe, by a tap that cycles to it, or
by already being the last one used: the state reads which keyboard is up, never how it got there); replay
(`setupTypedOnce` is written once and a second try changes nothing); absent differs from failing (no Darwin notice ever
arriving reads as "another keyboard is up", which shows the hold line: the safe side); the list is closed
(`KeyboardJourneyUITests` waits for `continueButton` or `keyboardTestField` on this page: it must now type before it looks
for Continue, or use Skip). Exits, ownership, old client: n/a.

### REL-65d. Cutling's page in Settings says what to tap and how to come back

Touches `Cutling/Cutling/Settings.bundle/Root.plist`, which is the bundle that ships (the one at the repository's root
holds developer switches), and adds a `Root.strings` in each locale folder inside the bundle. Mock: `screens/S1`; sheet
`08`.

Acceptance:
- The first group under Cutling Settings has the header "Keyboard" and the footer "Tap Keyboards and enable Cutling. Tap
  ◀ Cutling at the top of the screen to come back.", and no rows.
- The header and footer are in the person's language in all 76 locales, built from the app's own translations of
  "Keyboard", the Keyboards sentence and `add.back`, with the bold marks removed and `%@` written as ◀ (the mirrored mark in
  right-to-left languages, if a device shows iOS mirrors it there).
- The two groups already there are unchanged.

Layout: iOS draws it. No value table; the proof is the Settings screenshot beside `screens/S1`.

Contexts: language (today the bundle has no locale folders, so its existing titles are English everywhere; this card
adds the folders for its own two strings, and the builder may fill the existing four titles from the app's strings in
the same pass); device (iPhone and iPad Settings); client (iOS 17 to 27 all draw a rowless group as header and footer).
Others n/a. Neighbours: when a platform finds a special file by its exact name, the build emits that name for every
variant (`Root.strings` in each `<locale>.lproj` inside `Settings.bundle`, 76 of them); the list is closed (`Root.plist`
is read by Settings only). Writes: none.

### REL-67b. The new words exist in all 76 languages

Touches every `Cutling/*.lproj/Localizable.strings`. No mock.

Acceptance:
- The ten keys in the Words table, and the About Full Access first-row sentence, are keys in all 76 locale folders,
  hand-translated from the meaning with the screen in view (the `blind-translation` skill), never machine-translated.
- In each, a name iOS shows is written as iOS 27.2 shows it in that language and is bold where the English is.
- `plutil -lint` passes on every file. `node check.mjs` reports the untranslated count as 0 once `spec.json`'s
  `untranslated` entry is removed.

Contexts: language (all of it); the longest translation of `count` and `try.skip` is checked on Switch to Cutling's bar
and subtitle at 375 pt wide. Others n/a. Neighbours: the list is closed (the retired keys stay until the unused-key check
clears them; the guide is iOS only, so the Mac's strings need none of these).

### REL-68a. Welcome says setup is two steps and tells the truth about sync

Touches the welcome `AppleSheet` in `SetupGuide`. Mock: `screens/W1`; sheet `01`.

Acceptance:
- The subtitle "Set up in two steps." is under the title.
- The third row's sentence is `welcome.private.detail`.
- Titles, symbols, the other rows and Continue are as today.

No layout value changes: the subtitle is `AppleSheetHeader`'s own.

Contexts: language (two new strings); entry (first launch, and every reopening of the guide, which also starts here);
data (someone reopening the guide with the keyboard on goes from here to step 2: "two steps" still reads true, as the
count on the next page says 2 of 2). Others n/a. Neighbours: n/a, no write.

### REL-68b. What You Can Do fits one screen and never holds the reader

Touches `SetupWhatYouCanDoPage` in `Cutling/SetupPages.swift`. REL-66's screen E1 adds the Ask Siri row to the same view;
its words and symbol are that card's. Mock: `screens/C1`; sheet `05`.

Acceptance:
- Rows, in order: Save from Anywhere with "Share text, links or images to Cutling from any app."; Add from Clipboard with
  its sentence as today; Ask Siri (REL-66); the sensitive-data warning with its orange triangle.
- When the keyboard is on and `setupTypedOnce` is false, a first row leads them: `globe`, "Switch to Cutling", the
  touch-and-hold sentence.
- Continue is live as the page appears. `requiresReadingToEnd` is not passed.
- On an iPhone 17 the last row ends above the button with nothing to scroll.
- The scroll area keeps the identifier `howToUsePage`.

| Element | Mock | Built |
|---|---|---|
| Rows | 22 apart; symbol 34 pt in a 48 column; 11 to the text | |

Contexts: language (no new string of this card's); data (the first row is decided as the page opens and stays put);
device (iPhone SE and large Dynamic Type scroll, and Continue is live all the same); entry (after Switch to Cutling by
Continue or Skip, and after Set Up Later, where the keyboard is off and the Switch row is absent). Others n/a.

Neighbours: the list is closed (`CutlingUITests` shoots the store frame `04_KeyboardGuide` on this page and
`OnboardingCaptureUITests` finds it by `howToUsePage`: the frame's content changes, so `.claude/rules/aso-screenshots.md`
applies before any store set is rebuilt from it; `AppleSheetPage.requiresReadingToEnd` has no other caller and its tracker
can go). Writes: none.

### REL-68c. Sync Across Devices names its switch for what it is and says what off means

Touches `SetupICloudPage` in `Cutling/SetupPages.swift`. Mock: `screens/Y1`; sheet `06`.

Acceptance:
- One row in `AppleSheetRowView`'s shape: `icloud`, then "iCloud Sync" in `headline` with the switch at its trailing
  edge, then `sync.detail`, then `sync.off` in `footnote`.
- The switch shows the stored choice (on for a new install) and writes `iCloudSyncEnabled` to both stores as today.
- With no iCloud account on the device, `sync.unavailable` stands where `sync.off` does. The switch stays usable.

| Element | Mock | Built |
|---|---|---|
| Row | Symbol 34 pt in a 48 column; 11 to the text; 2 between label and sentence | |
| Sentence to the small line | 8 | |

Contexts: switches (sync on, sync off, switched while a sync is running: as today, the engine follows the key); device
with no iCloud account, and one signed in while the page is open (the small line follows on the next appearance; it need
not change under the reader); language (three new strings; "iCloud Sync" is reused); entry (the guide only; the keyboard
manager's own iCloud section is not changed). Others n/a.

Neighbours: every route to the same outcome (the same key is written here, in the keyboard manager and on Cutling's page
in Settings; all three write both stores, as today); absent differs from failing (a nil identity token means no account
and shows the sign-in line; an account that errors is the sync engine's to report, not this page's); old client (someone
who used Cutling before keeps the choice they had). Exits, replay: n/a, a switch.

### REL-68d. You're All Set lists what is on and names the gesture as every other page does

Touches `SetupDonePage` in `Cutling/SetupPages.swift`. New `SetupStatusList`. Mock: `screens/D1`, `D2`; sheet `07`.

Acceptance:
- With the keyboard on: three rows read live. Keyboard Added with a green check; iCloud Sync with On or Off; Full Access
  with Optional under it and On or Off. Then one `AppleSheetRowView`: `globe`, "Switch to Cutling", the touch-and-hold
  sentence. The word "tap" is not on the page.
- After Set Up Later: title "Ready to Save", the keyboard row with its sentence as today, then the iCloud Sync row. No
  Full Access row.
- Full Access off is drawn exactly as iCloud Sync off is: a grey word, no warning symbol.
- Get Started finishes setup as today.

| Element | Mock | Built |
|---|---|---|
| Status row | 44 high, symbol 22 pt in the 48 column, 11 to the label, label `body`, value `body` `secondaryLabel` | |
| Check, separator, note | Check 20 pt `systemGreen`; separator 0.5 from the text column; note `footnote`, 2 under the label | |
| Status list to the row under it | 26 | |

Contexts: switches (Full Access on or off, sync on or off, the keyboard removed in Settings while the guide is open: the
rows are read as the page appears and again when the app returns to the front); language (no new string); entry (after
Sync Across Devices on both paths). Others n/a.

Neighbours: every route to the same outcome (the rows read `KeyboardStatus` and `iCloudSyncEnabled`, the same facts the
keyboard manager shows, never a copy); the list is closed (the More menu's Keyboard Setup row still shows a warning
triangle while Full Access is off, which now contradicts this page; that rule is named under Left out and goes with
REL-69). Writes: none beyond `finish()`.

## Not confirmed

- Where Open Settings lands on a real iPhone. On the iOS 27.2 simulator it was Settings' first page, twice. REL-65a's
  first criterion settles it, and `rules.settingsLanding` says what each answer changes.
- The iPhone SE artboards (`A1s`, `T1s`) use estimated sheet and bar heights for iOS 26 on a 375 by 667 screen; no shot
  of the guide on that phone exists. The builder's SE screenshots decide whether the globe picture has its 120 pt.
- The mock's dark Now column is redrawn, not shot.
- Whether a rowless `PSGroupSpecifier` draws its footer directly under its header on iOS 17 as it does on later systems
  was not seen on a device.
- REL-66's Ask Siri row is drawn from that card's words as they stood on 2026-12-04.

## Check output, 2026-12-04

The 64 strings counted are the 47 reused and 17 of the old ones the Now column draws (two more old ones are built from a
number at run time and are not keys). The one not found is the About Full Access sentence named under Words. With a
number and a sentence planted in `mock.html` the script printed both and exited 1.

```text
$ node check.mjs --images ~/Downloads/Claude/cutling-keyboard-setup --doc ../keyboard-setup.md
numbers in mock.html: 187, all in spec.json: true
sentences in mock.html: 0
new copy keys: 10, each on a screen: true
existing strings in every one of the 71 other locales: 63 of 64; named as untranslated in spec.json: 1
locales carrying iOS's words as bold runs: 76 of 76
text styles: 24, screens: 16, sheets: 11, numbers in the build spec's value tables: 153
globe loop seam: speed 0, acceleration 0, jump 0
images found: 54 of 54
nothing in the mock that spec.json lacks
```
