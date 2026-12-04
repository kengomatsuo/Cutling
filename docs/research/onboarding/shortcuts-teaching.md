# How the best apps teach their Shortcuts, and what Cutling should do

Researched 2026-12-04 for Cutling 2.0. Every claim below points at a saved file. The source ledger, one row per source with its URL, is [shortcuts-teaching/notes.md](shortcuts-teaching/notes.md) (58 rows: 56 with files, 2 gated). Screens are in `shortcuts-teaching/shots/`, page text in `shortcuts-teaching/pages/`, code in `shortcuts-teaching/code/`. "Row N" means row N of that ledger. UNSURE marks what no saved source confirms.

Nothing here was installed, bought or signed in to. In-app screens come from Mobbin's library and from pictures the vendors publish; no app was run on a device in this pass.

## What Cutling ships today

- Ten App Shortcuts, registered in `Cutling/CutlingAppShortcutsProvider.swift`, in this order: Add from Clipboard, Copy Cutling, Save Text, Get Cutling Text, Latest Cutling, New Text Cutling, New Image Cutling, Save Image, Search Cutlings, Open Cutling.
- One teaching element: a `SiriTipView` for Add from Clipboard in the settings form (`Cutling/KeyboardView.swift`, about line 303), dismissible, with no Shortcuts button.
- The setup guide's "What You Can Do" page (`Cutling/SetupPages.swift`) has five rows; none mentions Siri, Spotlight or Shortcuts.

## Five facts from Apple that decide the design

1. **Voice and Spotlight need no setup.** App Shortcuts work the moment the app is installed; the old Add to Siri button is no longer needed ("It's already added"). Apple's replacement for that button is a tip that shows the phrase (rows 1, 29, 31). So for these two, the teaching is "say this" or "type this". There is nothing to add.
2. **Apple says where the tip goes:** immediately before or after an action the person may want to repeat, and it should be dismissible (rows 1, 30). Apple's own sample puts the tip directly under the content the phrase fetches, with the on-screen value filled into the phrase (row 40).
3. **Setup is only needed for the hardware and for building.** Action button: Settings, Action Button, swipe to Shortcut, Choose a Shortcut (rows 34, 55). Back Tap: Settings, Accessibility, Touch, Back Tap (row 35). Control Center and Home Screen have their own paths (row 38). The HIG says App Shortcuts can be placed on the Action button (row 1). UNSURE whether Back Tap's list shows App Shortcuts or only shortcuts in the person's own collection.
4. **iOS 27 changed the Shortcuts app.** App Shortcuts sit behind a button at the top left of the Shortcuts screen, under "App Shortcuts", then the app's name (row 32). Automations are now added from inside a shortcut (Edit, then Automation), not from a separate tab, and Apple's What's New sheet says so (rows 37, 54). A person can also describe a shortcut in words and have it assembled (row 54). Printed steps for automations will go stale; steps for the Action button have not changed.
5. **Phrases with a cutling's name need one launch.** A phrase with a parameter does not work until the app has run once and has something to offer (row 29). "Copy <cutling> from Cutling" cannot be taught on first launch with an empty library.

Two more that affect the words:

- Add from Clipboard opens the app (`openAppWhenRun = true` in `Cutling/AddFromClipboardIntent.swift`). On a locked phone Siri asks to unlock before a shortcut that opens an app (row 33). Do not promise "without unlocking" or "without opening Cutling" for it.
- Apple's editorial rule: "App Shortcuts" and "the Shortcuts app" in title case and plural; a single "shortcut" in lowercase. Apple's own one-line definition of a shortcut is "a quick way to get things done with your apps, with just a tap or by asking Siri" (rows 1, 53). The HIG says App Shortcuts are not supported on macOS; on the Mac, Cutling's actions appear in the Shortcuts app only (row 1). UNSURE whether Spotlight on the Mac runs them.

## The patterns

Each pattern: where it appears, what it shows, the words, the action it offers, who ships it, and how it would serve someone who has never opened Shortcuts.

### P1. The spoken phrase, shown beside the action

- **Where:** inline in the screen where the action lives; under the content the phrase would fetch.
- **Shows:** Apple's `SiriTipView`: the Siri mark, the phrase in quotes, a close button.
- **Words:** the app's own first phrase, for example "Save clipboard to Cutling". Streaks' help lists four such phrases in quotes and says Siri will ask which task (row 42).
- **Action:** none; the person says it. Dismiss closes it. Streaks adds a settings switch, "Show Siri Tips" (row 42).
- **Ships it:** Apple's Food Truck sample, under the chart (`shortcuts-teaching/code/apple-foodtruck-TopFiveDonutsView.swift`, line 39); Streaks (UNSURE where in the app, no picture found); Cutling today, but in settings, away from the action.
- **First-timer:** strong. Nothing to set up and nothing to learn about the Shortcuts app. Weak alone, because many people will not speak to a phone in public; pair it with the Spotlight wording from Apple's guide, "swipe down on the Home Screen and type" (rows 31, 36).

![Things: the Siri orb with the phrase](shortcuts-teaching/shots/t-things-help-shortcuts-voice.jpg)
![Things: Spotlight with the shortcut as its result](shortcuts-teaching/shots/t-things-help-shortcuts-spotlight.jpg)

### P2. Apple's link to the app's page in Shortcuts

- **Where:** a settings section, or the bottom of a teaching page.
- **Shows:** Apple's `ShortcutsLink` button (row 3).
- **Action:** opens the app's own page in the Shortcuts app.
- **Ships it:** BookPlayer, as the only thing in a "Shortcuts" settings section (row 41). PastePal's docs show the destination: its page in Shortcuts with four tiles (row 48).
- **First-timer:** weak alone. It drops the person in an unfamiliar app with ten tiles and no instruction. Useful as the last line of a page that has already taught one shortcut, with a sentence saying what they will see.

![PastePal's page inside the Shortcuts app](shortcuts-teaching/shots/pp-pastepal-docs-siri-shortcut.png)

### P3. A settings list of shortcuts with an add button on each

- **Where:** Settings, a row named "Siri Shortcuts" or "Siri".
- **Shows:** a list; each row a name and a + or Apple's Add to Siri button. After adding, the row shows the phrase in quotes and Edit.
- **Words:** Target: "Use custom voice commands to save time and taps." Todoist's footer: "Create your own shortcuts to be used with Siri or with the Shortcuts app." Binance and Uber Eats put the sentence to say under each title.
- **Action:** opens Apple's sheet with the phrase in large type and "Shortcut added. To use it, say this phrase to Siri." (row 15).
- **Ships it:** Target, Todoist, Headspace, Uber Eats, Binance, Lumy, MyDyson, Google Drive (rows 14-22); Paste described the same in 2020 (row 47); Yoink's old list (row 49).
- **First-timer:** this is the pre-2022 pattern. With App Shortcuts the adding step is gone, so copying it would teach a step that does not exist. Keep three things from it: groups under plain headers (Target), the phrase in quotes under each name (Binance), and full-sentence names that say where the content goes (Yoink: "Add clipboard contents to Yoink").

![Target: grouped list, added row shows its phrase](shortcuts-teaching/shots/m09-target-siri-shortcuts-list.webp)
![Apple's sheet after Add to Siri](shortcuts-teaching/shots/m10-target-system-added-sheet.webp)
![Uber Eats: two shortcuts, each with what to ask](shortcuts-teaching/shots/m13-ubereats-voice-command-settings.webp)

### P4. One hero shortcut first, the full list after, a video for the stuck

- **Where:** its own page, reached from a settings section with a verb button ("Set Up Siri Shortcuts").
- **Shows:** one paragraph on what Shortcuts gives; then "Try setting up the most-used Halide Shortcut: firing the shutter" with one centred button; a link "Stumped? Watch our quick video!"; then "Here are all the shortcuts you can add:" as a plain list.
- **Action:** one button for the hero; a + per row for the rest. After adding, the button turns into a check with the phrase under it.
- **Ships it:** Halide Mark III (rows 4-6).
- **First-timer:** the best single screen found. It answers "which one do I start with" before showing the catalogue, and it gives a way out for someone who is lost. For Cutling the hero is Add from Clipboard, and the button becomes "try it" rather than "add it", since nothing needs adding.

![Halide: entry in settings](shortcuts-teaching/shots/m01-halide-settings-entry.webp)
![Halide: hero shortcut, video link, then the list](shortcuts-teaching/shots/m02-halide-siri-and-halide.webp)
![Halide: after adding](shortcuts-teaching/shots/m03-halide-added-state.webp)

### P5. A one-line offer at the moment the need appears, or on the object

- **Where:** in the flow, right after the action; or on the detail screen of the thing the shortcut acts on.
- **Shows:** one sentence and one button, at the size of a list row.
- **Words:** Apple Store: "Create a Siri Shortcut to check the status of your recent orders." Gojek: "Add a phrase to check the status of item purchased." Transit: cards titled "Get Next Departures" with "Ask Siri to launch Transit to see next arrivals."
- **Action:** Add to Siri (old button) in all three; Transit adds a footer pointing to the full list in settings.
- **Ships it:** Apple Store app, on the order "Thank you." screen (row 8); Gojek, in order tracking (row 39); Transit, on a line's own sheet (row 7).
- **First-timer:** strong, and it is what Apple's guidance asks for (fact 2). The person has just done the thing by hand, so the offer needs no explanation.

![Apple Store: offer under the order number](shortcuts-teaching/shots/m14-applestore-thankyou-add-to-siri.webp)
![Transit: shortcuts for this line](shortcuts-teaching/shots/m04-transit-add-siri-voice-shortcuts.webp)
![Gojek: one card in the order flow](shortcuts-teaching/shots/m30-gojek-order-tracking-add-to-siri.webp)

### P6. A ready-made shortcut, added in one tap

- **Where:** the last page of a feature guide; a "Shortcuts" page in settings; a tile on Home; a gallery on the web.
- **Shows:** the shortcut's name, one line of what it does, a button "Add to Shortcuts" with the Shortcuts icon.
- **Action:** opens an iCloud shortcut link, which shows Apple's own sheet (the tile, "About This Shortcut", a blue "Add Shortcut"); after the tap the person is in the Shortcuts app with the new tile first (row 11). Apple's Gallery uses the same words, "Add Shortcut" (row 53).
- **Ships it:** Bevel, as the fourth page of "Sleep alarm: Get started" and again in Settings, Shortcuts (rows 9, 10); Riveo (row 11); Things, 27 tiles on the web under five headers (row 43); Spokenly, as step 2 of its setup (row 45).
- **First-timer:** strong for anything that needs more than one action or must live in the person's own collection (an automation, a Back Tap target). The person builds nothing. Cost to Cutling: each ready-made shortcut is a file on iCloud that must be kept working across iOS versions, in every language. UNSURE whether Apple's sheet looks the same on iOS 27; the saved capture is older.

![Bevel: last page of a feature guide](shortcuts-teaching/shots/m05-bevel-add-shortcuts-onboarding.webp)
![Bevel: the same offer in settings](shortcuts-teaching/shots/m25-bevel-settings-shortcuts-page.webp)
![Apple's Add Shortcut sheet, reached from Riveo](shortcuts-teaching/shots/m22-riveo-system-add-shortcut-sheet.webp)
![Things: gallery of ready-made shortcuts](shortcuts-teaching/shots/t-things-help-shortcuts-gallery-chrome.jpg)

### P7. An explainer page: a picture and two sentences

- **Where:** Settings, a "Shortcuts" row carrying the Shortcuts app icon.
- **Shows:** an illustration, what Shortcuts is for, sometimes one setting.
- **Words:** Raycast: "Trigger through the Action Button, ask Siri, or go one step further by integrating Raycast into custom Shortcuts." Hue: 'Add shortcuts to your widgets in the Shortcuts app. Search "Hue" and create your own actions.'
- **Action:** Raycast offers none. Hue offers "Create shortcuts" and "Learn more about shortcuts".
- **Ships it:** Raycast (row 12), Philips Hue (row 13).
- **First-timer:** weak. It names what is possible and leaves the person to work out how. One thing to keep: Hue tells the person the exact word to search for once they are in Shortcuts.

![Raycast](shortcuts-teaching/shots/m06-raycast-apple-shortcuts.webp)
![Philips Hue](shortcuts-teaching/shots/m07-hue-create-shortcuts.webp)

### P8. Numbered steps, a button that takes you there, and Apple's real screen

Other categories, same job: teaching a system surface the app cannot operate for the person.

- **Where:** a setup page inside onboarding or settings.
- **Shows:** one line of why; a recording or a redrawn copy of Apple's own screen; three or four numbered steps with the control names in bold.
- **Words:** Orbit: "1 Open the Share Menu, 2 Swipe to the end and tap More, 3 Tap Edit and add Orbit". Rodeo compresses it to one line: "More → Edit → Add → Done!"
- **Action:** a button inside step 1 that opens the real system sheet ("Open Share Menu"); Skip or Done; Rodeo ends with "Added it" and "Try Again" because the app cannot detect the result.
- **Ships it:** Orbit (row 23), Matter (row 24), Cosmos (row 25), Rodeo (row 26), Vocabulary for Lock Screen widgets (row 27).
- **First-timer:** strong for the Action button and Back Tap, which are exactly this kind of trip. One limit: those apps can open the share sheet from a button. UNSURE whether any allowed link opens Settings at Action Button; no saved reference does it, and Spokenly's guide uses the written path and a screenshot instead.

![Orbit: steps with a button in step 1](shortcuts-teaching/shots/m19-orbit-set-up-sharing-steps.webp)
![Cosmos: Apple's list redrawn](shortcuts-teaching/shots/m21-cosmos-add-extension-steps.webp)
![Matter](shortcuts-teaching/shots/m20-matter-set-up-link-saving.webp)

### P9. Ready-made routines offered as a switch

- **Where:** during setup.
- **Shows:** a one-sentence definition of the unfamiliar word ("A Routine is when Alexa takes multiple actions at once for easier control"), then a ticked ready-made routine with its phrase in quotes; Skip and Next.
- **Ships it:** Amazon Alexa (row 28).
- **First-timer:** the idea is right (define the word, then hand over a finished one), but an iOS app cannot switch on an automation for the person. Take the one-sentence definition only.

![Alexa](shortcuts-teaching/shots/m24-alexa-choose-routines.webp)

### P10. Help on the web: examples first, then ways to run, then building

- **Where:** the vendor's support site, linked from the app.
- **Shows:** Things orders its page as Shortcuts Gallery, Run Your Shortcuts, Build Your Own Shortcuts; each way to run gets one paragraph and one tight crop of Apple's real UI (rows 43, 44). Actions lists every action with an info button in the app and an example shortcut per action on the site (row 51). Drafts says the actions are best viewed in the Shortcuts app and teaches by example articles (row 52).
- **First-timer:** good as the second stop, poor as the first: the person has to leave the app to learn. Even the apps best known for Shortcuts teach here, not in the app, which is the gap the owner wants Cutling to close. Toolbox Pro and Data Jar teach nothing; they sell to people who already know Shortcuts (row 57).

### P11. A row in the What's New sheet

- **Where:** the sheet shown once after an update.
- **Shows:** Apple's own "What's New in Shortcuts" on iOS 27: three rows, each a blue symbol, a bold title and grey detail, one Continue button (row 54). This is the layout Cutling's `AppleSheetPage` already draws.
- **First-timer:** announces, does not teach. Right for telling 1.x owners the feature exists and sending them to the teaching page.

![Apple: What's New in Shortcuts, iOS 27](shortcuts-teaching/shots/a05-apple-ios27-sim-whats-new-in-shortcuts.png)

### P12. One short guide per trigger: Action button, Back Tap, Control Center

- **Where:** Spokenly's docs: after the shortcut exists, "Choose a trigger" offers three, each its own section.
- **Shows:** per trigger, who it is for ("For an iPhone with an Action Button, such as iPhone 15 Pro and newer"), the Settings path as three short steps, a real screenshot with a red arrow on the control people miss, and the gesture that runs it.
- **Ships it:** Spokenly, an iOS keyboard app and the closest product to Cutling in this set (rows 45, 46); Apple's guide has the same paths in text (rows 34, 35, 55); Things gives one paragraph per trigger (row 44); copycopy, a clipboard rival, sells the outcome under one name, "Quick Capture" (row 50).
- **First-timer:** strong, if shown only for hardware the phone has. Apple's own note names the step people miss: after swiping to Shortcut you must tap the button below it and pick one, "otherwise the Action button does nothing" (row 55).

![Spokenly: setup in three steps, then choose a trigger](shortcuts-teaching/shots/s-spokenly-docs-setup-steps-chrome.jpg)
![Spokenly: Action Button settings with the arrow on the control to tap](shortcuts-teaching/shots/s-spokenly-action_button_setup.jpg)
![Apple: the Action button settings screen](shortcuts-teaching/shots/a04-apple-iphone-guide-action-button-settings.png)

### P13. Teaching someone to build an automation

- **Ships it in the app:** nobody found. Things gives it one sentence on the web ("you can also set up an Automation to have your shortcuts automatically run themselves", row 43). Apple's guide has the steps, and they changed in iOS 27 (row 37).
- **First-timer:** the hardest thing on the list and the one whose steps moved this year. An app that prints the steps takes on keeping them right for each iOS version.

## Ranked for a first-time Shortcuts user in Cutling

Ranked by how much a person who has never opened Shortcuts can do after seeing it, against what it costs Cutling to keep true.

| Rank | Pattern | Why here |
|---|---|---|
| 1 | P5 with P1: the phrase offered at the moment, on the object | Zero setup, taught by the thing the person just did. Apple's stated placement, Apple's own app does it, and Cutling already owns the view |
| 2 | P4: a Shortcuts page with one hero and the list after | Gives the feature a home, answers "which one first", holds everything else on this list |
| 3 | P12 drawn as P8: Action button guide, Back Tap as fallback | The one piece of real setup most people will want; the path is short and stable; Spokenly shows the format |
| 4 | P6: one ready-made shortcut | Only way to hand a first-timer something multi-step without building. Ranked below 3 because of upkeep |
| 5 | P2: ShortcutsLink as the page's last line | Right as "see all ten", wrong as the only teaching (where Cutling is now) |
| 6 | P11: a What's New row | Tells existing owners; sends them to rank 2 |
| 7 | P10: a web page of examples | Worth having later for people who want to build |
| 8 | P7: explainer only | Informs without teaching |
| 9 | P3: Add to Siri list | Teaches a step that no longer exists; mine it for layout |
| 10 | P13 and P9: automation steps in the app | Steps changed in iOS 27; link to Apple instead |

## Recommendation

Build ranks 1, 2, 3, 5 and 6 for 2.0. Hold 4 and 7 until there is a reason.

1. **Tips where the action happens.** Move the Siri tip out of settings. Show it once after a save from the clipboard, and under a cutling's text on its detail screen with that cutling filled into the phrase, the way Food Truck fills in its timeframe (row 40). Under the phrase add the silent route in Apple's words: swipe down on the Home Screen and type Cutling (row 36). Keep it dismissible and add one settings switch for all tips, as Streaks does (row 42). Do not show the cutling-name phrase until a cutling exists (fact 5).
2. **A Shortcuts page built from `AppleSheetPage`**, opened from a settings row that carries the Shortcuts icon (Raycast, row 12) and from the setup guide. Top to bottom, following Halide (rows 4-6):
   - A title that names the outcome, not the technology, the way copycopy says "Quick Capture" (row 50).
   - One line borrowed from Apple's definition of a shortcut (row 53).
   - The hero: the phrase "Save clipboard to Cutling" in quotes, large and alone, as Apple's own sheet sets a phrase (row 15), with the two ways to run it (ask Siri; swipe down and type Cutling).
   - Three rows for the triggers, shown only where the hardware exists: Siri, Search, Action Button.
   - The other nine under three plain headers (Target, row 14), each with a full-sentence name and its phrase in quotes beneath (Binance row 19, Yoink row 49).
   - Last, `ShortcutsLink`, with one sentence saying what opens and that in the Shortcuts app the word to look for is Cutling (Hue, row 13).
3. **An Action button guide** as its own short page: who it is for, three numbered steps (Settings, Action Button; swipe to Shortcut; tap Choose a Shortcut and pick Cutling's), a real iOS screenshot with the arrow on Choose a Shortcut (rows 46, 55), and a self-confirm button since the app cannot see the result (Rodeo, row 26). Back Tap gets the same page shape for phones without the button, once it is confirmed that Back Tap lists App Shortcuts.
4. **One row in the 2.0 What's New sheet** that opens the Shortcuts page (row 54).
5. **Automations: one sentence and a link** to Apple's "Add automations" page (row 37). No printed steps.
6. **On the Mac**, the page says the actions are in the Shortcuts app and drops Siri phrases, Spotlight and the Action button, pending the check below.

Before any of this is drawn, three things need a device, because no saved source settles them:

- Whether Back Tap's shortcut list, and the Action button's picker, show Cutling's App Shortcuts without the person first adding one to their own collection. If not, rank 4 (a ready-made "Save Clipboard to Cutling" shortcut) moves up, because Back Tap would need it.
- What the hero does on a locked phone, given that Add from Clipboard opens the app.
- Whether App Shortcuts appear in Spotlight on macOS 27, against the HIG's "not supported in macOS".

## What was not found

- No screen, in Mobbin or on the web, of a shipped third-party app showing `SiriTipView`; only Apple's sample code and Streaks' help text confirm the pattern is used (rows 40, 42, 58).
- No app that teaches automations inside the app.
- No in-app Action button guide; the format comes from Spokenly's web docs and from share-sheet guides in other categories.
- Bear, Fantastical, Overcast, Carrot Weather and Copilot: no Shortcuts teaching page reached (row 56). Paste's current help has no Shortcuts page; its only teaching found is a 2020 blog post (row 47).
