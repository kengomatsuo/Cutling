# Smart fill-ins v4: IT administrator, law firm, Toronto

Persona: 38, IT administrator at a law firm, deciding whether work Macs may run this. I read every word. Answers come only from the 11 screens, read in order (offer, ax, mail, line-reading, line-nothing, line-access, line-picture, line-warming, line-off, store-offer, store-recording).

## 1. What does the app read?

Two paths, on two screens:

- Text path (offer, ax): the window I was typing in. It reads names, dates and numbers from it. Password fields are excluded on this path.
- Screenshot path (store-offer, store-recording): one screenshot of the window I was typing in. It reads the words in it and lists names, dates and numbers. The screen does not say password fields are excluded on this path. It says only that apps on the "Never Read list" are never captured.

Other screens show it reads other apps too: "Reading WhatsApp...", "Nothing found in Notes", and "Read from a screenshot of WhatsApp". Mail (mail screen) shows names pulled into a reply from Mail's recipients. So the reach is wider than "the window I was typing in" alone.

## 2. When?

When a reply with blanks is opened. The screens show the read starting at that moment, not on a timer. The screens do not say whether it re-reads while the window stays open.

## 3. Where does it go: saved or sent?

The screens say "on this Mac", "isn't saved or sent" (text path), and "The screenshot isn't saved or sent" (screenshot path). Those are the only statements about storage and transmission. I see no statement on logs, caches, network traffic, the setup download, or what the app keeps after a restart. "Setting up screenshot reading, about 2 minutes" means a setup step runs, and the screen does not say what it fetches or from where. I would not accept "isn't saved or sent" as a control without a test.

## 4. How to turn it off

Before: "Not now" on the consent card. The off state reads "Filling from other windows is off" with a "Settings..." link, so the default is off.

After: "You can turn this off in Settings." The screens never show the Settings path, and no screen shows the switch itself. I cannot confirm the revert path from these screens. Also the two macOS grants (below) are not turned off by the in-app switch, as far as the screens say.

## 5. Words or phrases I do not understand

- "Fill this reply from your other window" (ambiguous: which windows, and which app is "other"?)
- "control this computer": the screen calls this macOS wording for any app that reads other windows. It is an OS-level permission, not an app setting. The screen does not give the exact permission name in macOS.
- "Screen & System Audio Recording": the screen says macOS "warns about your whole screen" and "may ask again each month". The screen says Cutling "records no sound", but the screenshot is of one window. The monthly re-prompt means an ongoing grant, not a one-time one.
- "Never Read list": the screen names it but does not say where it lives, who edits it, or whether it ships with defaults. A Never Read list that I cannot see is a control I cannot audit.
- "Setting up screenshot reading, about 2 minutes" (what is installed, and is it signed?)
- "Needs permission to read windows" with "Open System Settings"
- "Reading WhatsApp...", "Read from a screenshot of WhatsApp": the app is reading a messaging app, which the firm may not want on its machines.
- "Next Blank", "Paste", "1 of 2": interface, not policy.

## 6. Turn On, or allow at work? Why?

No, not on the firm's Macs now. Reasons, each from the screens:

1. Two broad macOS grants are needed. "Control this computer" (reads other windows and pastes) and "Screen & System Audio Recording" (whole-screen warning, re-asked monthly). Both are wider than the feature's one-window description.
2. The read covers other apps (WhatsApp, Notes, Mail) on the screens, while the consent text speaks only of "the window you were typing in".
3. Password exclusion is stated on the text path only. The screenshot path names only the Never Read list.
4. "Isn't saved or sent" is a claim, not a control. I need the storage and network behaviour verified by a test, and a Never Read list I can manage by policy.
5. The in-app off switch is named but not shown, so I cannot document the revert path for our users.

What would change my answer: a managed (MDM) profile that sets the grants and the Never Read list centrally, a written statement of what is stored and sent, and a pilot on one test Mac with network capture showing no outbound content from the read. Until then, I would block it on work Macs and put the question to the vendor in writing.
