# Cutling's keyboard setup beside the best keyboard apps, step by step (REL-65)

Written 2026-12-04. Cutling's screens were shot that day on the iPhone 17 simulator (iOS 27.2) from a fresh install of the build made from this tree, with Full Access left off. The other apps' screens come from Mobbin (Wispr Flow's whole setup flow, and apps in other trades that send a person to Settings and back), from the setup recordings saved on 2026-11-21 and looked at again here, from a Gboard recording on an iPhone 17 viewed in Chrome, and from the apps' help pages. Every file named below is in `keyboard-setup-compare/`; the source of each is a row in `keyboard-setup-compare/notes.md` (34 rows, 32 on disk, 2 looked at and not used). UNSURE marks what I could not confirm. Other apps' on-screen sentences are described, not copied; Cutling's own are quoted.

## The short answer

Cutling already has the shortest road to a working keyboard of any app here: 8 touches from first launch to a cutling typed into a field (Continue, Open Settings, Keyboards, the Cutling switch, back, hold the globe, choose Cutling, Try Me), against about 13 for Gboard, 16 for Grammarly and 16 or more for Wispr Flow (`../competitors/notes.md`, "Setup flows from recordings"). It asks for no account, survey or paywall, it plays a real recording of Settings, it moves on by itself when the keyboard is on, it reopens on Try It after iOS relaunches the app, the keyboard is never empty, and the try step finishes itself. It typed with Full Access off (`keyboard-setup-compare/cutling/c14-try-it-worked.png`).

It teaches worse than the best app at five places:

1. **Switching to the keyboard.** One grey line of words. Grammarly and Wispr Flow show the menu before the person opens it.
2. **Getting to Cutling's page in Settings and back.** The button opened Settings on its first page, twice, and no line says where Cutling is or how to return.
3. **Full Access.** It is numbered as a step, and the two sentences that would settle a worried person are one tap away while Apple's alert plays in the recording.
4. **Inside Settings.** Cutling's page there says nothing. Grammarly prints its steps on it.
5. **The recording.** It is the smallest picture of any app's, with labels at about 6.5 pt.

The ranked changes are at the end.

## K0. The first screen

![K0](keyboard-setup-compare/sheets/K0-welcome.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c01-welcome.png` | "Welcome to Cutling", three rows: Tap to Type, Images Too, What You Save Is Private | Continue |
| Wispr Flow | `keyboard-setup-compare/mobbin/wispr-setup-01.jpg` | One headline that setup starts now and one line that it is quick | One button, Set up |
| Gboard | `keyboard-setup-compare/shots/v-gboard-welcome-step1of2-0030.png` | The step count in the headline, the three Settings actions, and what Full Access sends | One button, Get Started |
| Apple Translate | `keyboard-setup-compare/mobbin/apple-translate-welcome-privacy-link.jpg` | Title, three rows | A privacy link over Continue |

**Clearest: Gboard**, because the first screen already says how many steps there are and what they are. Wispr is second for saying only how long it takes.

**Where Cutling is worse:** only in not saying how short setup is. Its welcome is Apple's own shape and should stay. The count belongs on the next two pages (change 7).

## K1. Adding the keyboard in Settings

![K1](keyboard-setup-compare/sheets/K1-add-keyboard.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c02-add-the-keyboard.png`; the recording's frames `keyboard-setup-compare/cutling/settings-demo-light-01.png` to `-13.png` | "Add the Keyboard", "Turn on Cutling in Settings, then come back.", then 1 "Open Cutling in your device's Settings app." 2 "Tap Keyboards and enable Cutling." 3 "Turn on Allow Full Access so the keyboard can copy images to your clipboard." | A looping 20-second recording of Settings 155 pt wide and 209 pt tall; "About Full Access"; Open Settings; Set Up Later in the bar. On return the guide moves to Try It by itself |
| Cutling, in Settings | `keyboard-setup-compare/cutling/c04-settings-after-open-settings.png`, `c06`, `c07`, `c08-settings-cutling-page.png`, `c09`, `c10` | Apple's pages. Cutling's own two groups on its page (iCloud Sync, Auto-detect Input Types) say nothing about setup | Open Settings landed on Settings' first page both times it was pressed; the way to Cutling was scroll to the end, Apps, Cutling |
| Grammarly | `keyboard-setup-compare/shots/v-grammarly-setup-step2of3-add-keyboard-0056.png` | A step count, a headline, one sentence of benefit | A picture of Apple's page that plays each tap with a ring on it; one button named for adding the keyboard, which opens Grammarly's page in Settings; a What's Full Access? link |
| Grammarly, in Settings | `keyboard-setup-compare/shots/v-grammarly-settings-grammarly-row-0104.png` | On its own page in Settings: a four-line how-to, then what to do if the Keyboards row is missing | The steps are on the screen the person is looking at when stuck |
| Gboard | `keyboard-setup-compare/shots/v-gboard-welcome-step1of2-0030.png` | Three lines, each led by the shape of the control to touch (a chevron, a switch, a switch) | One button |
| Wispr Flow | `keyboard-setup-compare/mobbin/wispr-setup-02.jpg`, `keyboard-setup-compare/shots/v-wispr-settings-fullaccess-alert-checklist-overlay-0037.png` | The rows to touch drawn at full size; inside Settings a floating card of four lines, the last one going back to the app | Go to Settings; a progress bar; the card stays up beside Apple's alert |
| Truecaller (another trade, same job) | `keyboard-setup-compare/mobbin/truecaller-open-settings-steps.jpg` | Four short lines led by the glyph of what to touch; the last is returning to the app, with the app's icon | One button that opens Settings; one grey line on what the app cannot see |
| Meta AI, Clue, Matter, Insight Timer | `keyboard-setup-compare/mobbin/meta-ai-bluetooth-settings-pictured.jpg`, `clue-health-settings-path.jpg`, `matter-share-menu-numbered-steps.jpg`, `insight-timer-health-access-pictured.jpg` | Meta AI draws only the switches that matter, large, and ends on returning; Clue writes the whole Settings path with each row's icon; Matter puts Skip beside the main button; Insight Timer shows Apple's sheet ahead of time and says what to press on it | |
| TypeWhisper | `keyboard-setup-compare/shots/v-typewhisper-not-showing-up-fallback-0224.png` | A page for when the keyboard does not show up | |

**Clearest: Grammarly**, because its teaching does not stop at the door of Settings. The picture plays the taps, the button lands on the right page, and the same steps are printed on that page with a line for when the Keyboards row is missing. Wispr's floating card is clearer still inside Settings, at a build cost the earlier research turned down (`README.md`, Rejected). Truecaller has the best step list: four lines, each starting with the thing to touch, the last one the way back.

**Where Cutling is worse, and what the better app does:**

- **Where Settings opens.** On the iOS 27.2 simulator the button opened Settings on its first page on both presses (`c04`, `c05`). Line 1 says to open Cutling in Settings and the recording starts on Cutling's page, so a person who lands on the first page has no instruction for the next three touches. UNSURE on a real iPhone; the earlier run saw the same on the simulator. Clue writes the whole path with icons, and Grammarly prints a line for when the expected row is missing.
- **The way back.** The subtitle says "then come back" and no line says how. Truecaller, Wispr and Meta AI each make returning the last step.
- **Nothing inside Settings.** Cutling's page there has room for words (its two groups already carry footers) and uses none for setup. Grammarly's four lines sit exactly there.
- **The picture is too small to read.** The recording is 39% of the screen's width; its 17 pt labels draw at about 6.5 pt, and on the Keyboards page, where most of its 20 seconds are spent, the lower 60% of the frame is empty grey. Grammarly's picture is 49% of the width with three rows in it; Wispr and Meta AI draw the rows at reading size.
- **The recording is in UK English** ("Mobile Data", "English (UK)"); a US phone shows "Cellular Data" (`c08`). In the other 75 languages the recording is English over translated steps, which the numbered lines cover.
- **No step count.** Gboard, Grammarly and Wispr each show one.
- **No word that it worked.** On return iOS relaunches the app (a blank frame, `keyboard-setup-compare/cutling/c12-back-in-cutling.png`) and Try It appears. ClipKeyboard says the keyboard was detected before moving on (`keyboard-setup-compare/code/clipkeyboard-KeyboardSetupOnboardingView.swift`).

## K2. Full Access

![K2](keyboard-setup-compare/sheets/K2-full-access.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c02-add-the-keyboard.png` (line 3), `keyboard-setup-compare/cutling/c03-about-full-access.png`, the recording's alert `keyboard-setup-compare/cutling/settings-demo-light-11.png` | Line 3 gives one reason (images). The sheet: "Cutling types your text without it.", Images and Clipboard, What You Type Stays Private ("Cutling has no account and collects nothing. What you type is never sent anywhere."), Apple's Warning | The sheet is behind the "About Full Access" link. The recording switches Full Access on and holds Apple's alert for about 4.5 of its 20 seconds. Later the keyboard itself asks when a feature needs it ("Enable Full Access for Clipboard") |
| Apple's alert | `keyboard-setup-compare/cutling/c11-settings-full-access-alert.png` | That the developer could send everything typed, card numbers and addresses named | Don't Allow, Allow |
| Wispr Flow | `keyboard-setup-compare/mobbin/wispr-setup-02.jpg` | A callout headed Your data is safe, one sentence on what Full Access is for, a footnote | The callout points at a drawing of the very switch; it is on the page that has the Settings button |
| Gboard | `keyboard-setup-compare/shots/v-gboard-welcome-step1of2-0030.png`, `keyboard-setup-compare/shots/gboard-2026-app-home-enabling-full-access-row-0024.png`, `keyboard-setup-compare/shots/v-gboard-keyboard-needs-fullaccess-0114.png`, `keyboard-setup-compare/pages/gboard-support-ios.txt` | Under the steps, two sentences stating what is sent to Google and what is not | A standing row, Enabling Full Access, first in the app's menu; the keyboard's strip asks for it when search is wanted |
| Grammarly | `keyboard-setup-compare/shots/v-grammarly-inapp-step2-fullaccess-animation-0116.png`, `keyboard-setup-compare/pages/grammarly-why-full-access.txt` | The picture plays Apple's alert with a ring on Allow | A What's Full Access? link under the button |
| Raycast (words only, screens not seen) | `keyboard-setup-compare/pages/raycast-manual-ios-keyboard.md` | Which features work without Full Access and which need it | The keyboard explains and offers Open Settings when a feature needs it |
| Apple Notes | `keyboard-setup-compare/mobbin/apple-notes-dictation-sheet.jpg` | One sentence of what the feature does, one small sentence of what is sent, a privacy link | One button |

**Clearest: Gboard**, because the page that asks is the page that answers. What Full Access turns on and what leaves the phone are stated in two plain sentences under the steps, with no link to follow, and the ask returns later as an ordinary row in the app. Wispr has the best placement (the reassurance touches the switch), with a claim more absolute than Cutling should copy.

**Where Cutling is worse, and what the better app does:**

- **It reads as required.** Line 3 is numbered like lines 1 and 2, and the recording turns Full Access on. Nothing on the page says the keyboard types without it. The sheet's subtitle says so in six words, one tap away. Raycast lists what works without it.
- **The answer to Apple's alert is off the page.** The recording shows the alert; the sentences that answer it ("What you type is never sent anywhere", "iOS shows the same warning for every keyboard") are in the sheet. Gboard and Wispr put theirs beside the steps.
- **After setup, off looks broken.** The More menu shows Keyboard Setup with a warning triangle while Full Access is off (`Cutling/MainContentView.swift` line 168: the keyboard needs attention when it is not added or Full Access is off). Gboard's row for the same state is a plain row.
- Cutling's sheet is the most honest text about Full Access in the set, and the keyboard's own ask matches Gboard's. Both stay.

## K3. Switching to the keyboard

![K3](keyboard-setup-compare/sheets/K3-switch.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c13-try-it-cutling-keyboard-up.png`, the real menu `keyboard-setup-compare/cutling/c15-globe-menu.png`, Apple's keyboard on the page `keyboard-setup-compare/cutling/c16-try-it-apple-keyboard.png` | Title "Try It", subtitle "Type with Cutling here.", and under the field, in grey: "Touch and hold 🌐 below, choose Cutling, then tap Try Me." | A field that takes focus by itself. No picture. The line is the same whichever keyboard is up |
| Grammarly | `keyboard-setup-compare/shots/v-grammarly-step3of3-switch-test-0120.png`, `keyboard-setup-compare/shots/v-grammarly-globe-menu-0122.png` | Step 3 of 3, a headline to switch, one line to hold the globe key below and pick Grammarly | A round zoom of the globe menu with Grammarly's row lit and the globe key under it, directly above the live keyboard. The menu that then opens matches it |
| Wispr Flow | `keyboard-setup-compare/mobbin/wispr-setup-05.jpg`, `keyboard-setup-compare/mobbin/wispr-setup-06.jpg` | The instruction is the page's title, with the globe drawn in it | A small drawn keyboard plays the hold and the menu; the real keyboard is up below; Skip |
| Dictus (code) | `keyboard-setup-compare/code/dictus-GlobeKeyTutorialPage.swift` | One instruction that changes: tap the field, then long-press the globe, then what to press on its keyboard | A drawn globe animation that waits until Apple's keyboard is up; its comments record testers stuck when the hint showed too early |
| Apple, Paste | `keyboard-setup-compare/pages/apple-support-add-keyboards.txt`, `keyboard-setup-compare/pages/paste-help-enable-keyboard.txt` | Apple's guide says touch and hold. Paste's help adds that a single tap goes to the next keyboard in the list, not to yours | |

**Clearest: Grammarly**, because the person sees the menu before opening it and knows which row is theirs. The picture sits where the eye already is, just above the globe key. Wispr is level on the picture and better on words: the instruction is the largest type on the page.

**Where Cutling is worse, and what the better app does:**

- **Words only, in the smallest type on the page.** The hold on the globe is the one gesture in setup nobody can guess, and the one needed every day afterwards. Cutling gives it a grey line under a title that says "Try It". Grammarly and Wispr draw it; Wispr makes it the title.
- **The line does not follow the screen.** With Cutling's keyboard already up it still says to hold the globe (`c13`). Dictus changes its line with the keyboard on screen. Cutling's keyboard already tells the app when it comes up (commit 935c94e67).
- **Three names for one gesture.** Try It says "Touch and hold", What You Can Do says "tap or hold" (`keyboard-setup-compare/cutling/c17-what-you-can-do-top.png`), You're All Set says "tap" (`keyboard-setup-compare/cutling/c20-youre-all-set.png`). A tap lands on another keyboard for anyone with three.
- **Switching back is not taught.** Apple asks keyboard apps to teach it (`apple/pages/hig-virtual-keyboards.json`). No app here does it well, so one line would put Cutling ahead.
- Not shot: Try It with Apple's keyboard up and the instruction showing. On this simulator the field opened on Cutling's keyboard (it was the last one used by earlier jobs), so `c16` was taken after the try had worked.

## K4. Trying it

![K4](keyboard-setup-compare/sheets/K4-try.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c13-try-it-cutling-keyboard-up.png`, `keyboard-setup-compare/cutling/c14-try-it-worked.png` | The keyboard holds one key, Try Me, with its text under the name. After the tap: "Cutling typed it. You're set." in green | Continue, always on. Worked with Full Access off |
| Wispr Flow | `keyboard-setup-compare/mobbin/wispr-setup-07.jpg`, `wispr-setup-10.jpg`, `wispr-setup-13.jpg`, `wispr-setup-14.jpg` | The next action is written inside the keyboard; afterwards the keyboard's own strip says it worked | Next appears under the field only after it worked; Skip all along; a second, richer try; one closing line |
| Grammarly | `keyboard-setup-compare/shots/v-grammarly-keyboard-installed-0129.png` | That the keyboard is installed, and which apps to go and type in | One button |
| hex (code) | `keyboard-setup-compare/code/hex-ios-Onboarding.swift` | | The step completes when the keyboard types into the field |

**Clearest: Wispr Flow**, because the hint and the praise are inside the keyboard, where the person is looking, and the page's button changes only when the try has worked. Cutling is close: the key is labelled with what it will type, the result is checked by the app, and it takes one tap.

**Where Cutling is worse:** the success line stops at "You're set." Grammarly's closing sentence says where to go and type next; Cutling says it three pages later. Small.

## K5. After setup

![K5](keyboard-setup-compare/sheets/K5-after.jpg)

| App | Screen | What it says | What it offers |
|---|---|---|---|
| Cutling | `keyboard-setup-compare/cutling/c17-what-you-can-do-top.png`, `c18-what-you-can-do-bottom.png`, `c19-sync-across-devices.png`, `c20-youre-all-set.png` | Seven rows of What You Can Do, an iCloud switch, "You're All Set!" | Continue is off until the list is scrolled to its end. After Set Up Later the last page tells the person to find Keyboard Setup Guide behind the keyboard button (from `Cutling/SetupPages.swift`, not shot) |
| Gboard | `keyboard-setup-compare/shots/gboard-2026-app-home-enabling-full-access-row-0024.png` | | What is left to set up is the first row of the app's own menu |
| TextExpander | `keyboard-setup-compare/shots/10-textexpander-appstore-home-setup-banner.jpg` | | A banner on Home until the keyboard is set up |
| TypeWhisper | `keyboard-setup-compare/shots/v-typewhisper-app-settings-keyboard-not-enabled-0016.png` | The Keyboard row says it is not enabled | |
| Bitmoji | `keyboard-setup-compare/pages/bitmoji-support-set-up-ios-keyboard.txt` | | Setup lives in a Keyboard tab of the app |

**Clearest: TextExpander and Gboard**, because unfinished setup stays visible where the person already looks, with no path to remember.

**Where Cutling is worse:** after Set Up Later the library shows no reminder that the keyboard is not on. The three closing pages are the owner's to keep (2026-11-21); the one thing in them no other app does is hold Continue until the list is read (`c17`).

## Changes for Cutling, ranked by how much they help a first-time user

None of this is built. Each new sentence is a string in 76 languages.

1. **Teach the switch with a picture and a line that follows the screen (K3).** While Apple's keyboard is up, the page's title is the instruction, in Apple's words (touch and hold the globe, choose Cutling), and a picture of the globe menu with Cutling's row lit sits between the field and the keyboard, drawn from `keyboard-setup-compare/cutling/c15-globe-menu.png`. When Cutling's keyboard comes up, the line becomes "Tap Try Me." From Grammarly's step 3, Wispr's title and Dictus' states. First because it is the only gesture in setup that cannot be guessed and the one used every day after.
2. **Say where Cutling is in Settings and how to come back (K1).** Check on a real iPhone where Open Settings lands. Whatever it shows, line 1 gains the fallback (if Settings opens on its first page: Apps, then Cutling) and a last line names the way back (the Cutling link at the top left of Settings). From Clue's written path and Truecaller's return step. If a real iPhone also lands on the first page, this is change 1.
3. **Make Full Access read as optional and safe on the page itself (K2).** Line 3 loses its number and gains the two facts now in the sheet: Cutling types text without it, and nothing typed is sent anywhere. "About Full Access" stays for the rest. From Gboard's two sentences under its steps and Raycast's list.
4. **Print the steps on Cutling's own page in Settings (K1).** A first group in the Settings bundle whose footer is the two or three steps and the way back. From Grammarly. One plist group and its strings.
5. **Show the recording at reading size (K1).** Crop it to the rows it touches and run it the width of the page, so labels draw near 15 pt, not 6.5. Record it in US English. From Meta AI and Wispr, which draw only the rows that matter.
6. **One name for the gesture on every page, and one line on switching back (K3).** "Touch and hold" in What You Can Do and You're All Set, as Try It and Apple say. Add to the success state where Cutling works next and that the globe returns to the usual keyboard. From Apple's guide, Paste's help and Grammarly's closing sentence.
7. **Count the steps (K0, K1).** "Step 1 of 2" on Add the Keyboard and "Step 2 of 2" on Try It. From Gboard, Grammarly and Wispr.
8. **After setup, warn only when the keyboard is off (K5).** The warning triangle on Keyboard Setup shows when the keyboard is not added, never for Full Access alone; after Set Up Later the library carries one reminder row until the keyboard is on. From Gboard's plain row and TextExpander's banner.
9. **Say it worked on the way back in (K1).** One line at the top of Try It that Cutling is on, after the relaunch. From ClipKeyboard.
10. **Let Continue on What You Can Do work at once (K5).** No app here holds a person on a page of reading.

## Keep: where Cutling is level with the best or ahead

- 8 touches to a typed cutling, no account, survey, notification ask or paywall first.
- A real recording of Settings with a mark on each tap. Grammarly animates a drawing and Raycast plays a video over Settings; the other apps show stills or nothing.
- Moves on by itself when the keyboard is on, and reopens on Try It after iOS relaunches the app.
- A starter cutling, so the keyboard is never empty, and a try step that finishes itself.
- Types with Full Access off; says so; the keyboard asks only when a feature needs it.
- Set Up Later, so the keyboard can wait and the library still opens.

## Not confirmed

- Where Open Settings lands on a real iPhone. On the iOS 27.2 simulator it was Settings' first page, twice.
- Grammarly's screens are from a recording dated 2024-07-08; two 2026 videos found showed no iPhone setup. Its 2026 flow may differ.
- Gboard's second step ("of 2") was not seen in either recording.
- The in-app setup screens of SwiftKey (it shows none in its recording), Paste, PastePal, Bitmoji, Fleksy, Typewise and Raycast were not seen; their rows rest on help pages.
- Mobbin has one keyboard app with setup screens, Wispr Flow. Searches for Gboard, Grammarly, Bitmoji and clipboard keyboards returned unrelated apps.
- Seen in passing, not part of the teaching: the Sync Across Devices switch was on in this fresh install (`keyboard-setup-compare/cutling/c19-sync-across-devices.png`) and Cutling's page in Settings shows iCloud Sync on (`c08`), while the guide's code starts it off. UNSURE whether that is this simulator's leftovers or the Settings bundle's default.
- The first walk of the guide by the capture test ran on the queue's iOS 17.2 simulator and stopped at a StoreKit sign-in alert; nothing from it is used.
