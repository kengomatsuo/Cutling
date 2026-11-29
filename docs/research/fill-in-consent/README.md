# Explaining smart fill-ins before and while they read another app (card ASG273)

Read 2026-11-29. Numbers in square brackets are rows in [`notes.md`](notes.md); every row names the saved file. The
design under review is [docs/plans/smart-fill-ins/README.md](../../plans/smart-fill-ins/README.md) ("Privacy and
consent") and picture `04 Mac - the first time (permission).png`. Pictures of the shipped flows are in `shots/`.
Nothing here was tested on people; where I recommend rather than report, I say so.

## The answer in brief

- **Explain: yes, always, in Cutling's own words.** A rationale made a grant 2.7 times more likely and raised
  people's sense of having decided knowingly [1]; the system prompts say what, not why [12]; and macOS describes
  Accessibility and Screen Recording at their widest and most alarming [15, 17].
- **When: at the first fill-in that has a blank Cutling could fill, not at launch.** The feature is optional and
  unclear, which is the case every platform guide sends to "in context" [7, 10, 12, 42]. In context with a rationale
  was the best cell in the one experiment that crossed timing with rationale: 92% granted, against 74% for up front
  with no rationale [1]. Picture 04 already does this.
- **Then, every time it reads: the source line ("From Mail · subject").** This is the persistent notice [5],
  Apple's "attribution" [9], ChatGPT's app chip [26], Recall's tray icon [27], and what App Review 2.5.14 asks for
  [11]. It does more for trust than the first question does, because it keeps the read visible.
- **In Settings: one sentence under each switch, and the Never Read list.** That's the on-demand layer [5] and the
  easy withdrawal App Review requires [11].
- **Off by default, turned on by the in-context question.** Defaults decide most privacy choices [33]. Recall, which
  also ran on device, had to be pulled back from on-by-default to opt-in [27].
- **Words: a title of up to 7 words, a body of up to 35 words in two or three sentences, and one line for the
  exception.** Each must say what is read, what the person gets, and where it goes. The current draft is 7 + 33 + 5
  words and is close. Three phrases need fixing (see "Changes to the drafted words").

## Should Cutling explain at all?

Yes. Three lines of evidence agree.

1. **People decide by expectation.** In Google's in-situ study, the main reason people granted or refused a
   permission was whether they expected the app to need it [4]. Most of the time, people block access they did not
   expect [2, 3]. Nobody expects a snippet app to read their mail. An explanation is what makes the read expected.
2. **Rationales help, in both grant rate and understanding.** A rationale made a grant 2.73 times more likely, and it
   was the only thing that raised the feeling of an informed decision once timing was accounted for [1]. People
   shared more when the purpose was specific and served them, and less when it was vague or served the developer
   [29].
3. **The OS will not explain it for Cutling, and what it does say frightens.** The Accessibility alert offers Open
   System Settings or Deny. Apple's help page then warns that an app with Accessibility gets "your contacts,
   calendar, and other information" [15]. The Screen Recording prompt says the app can record "personal or
   sensitive information" and, on macOS 15, asks again every month [17].

One caution. An explanation raises yes rates even when people do not understand it [30]. So judge the words by
whether a tester can say back what Cutling reads, not by how many say yes (see "How to test the words").

## When, and where

| Moment | What appears | Why | Sources |
|---|---|---|---|
| First launch, onboarding | Nothing about fill-in reading. At most, the existing tour can show that blanks can be filled | Ask at launch only if the app cannot work without it. People cannot weigh a benefit they have not yet seen, so setup notices are skipped | [5, 7, 10, 42] |
| First fill-in with a blank Cutling could fill (Mac) | The question card where the suggestions will appear: Not Now / Turn On | In context, with the rationale, at the moment the benefit is visible. This was the 92% cell in [1]; Material says people allow "when they want to use the feature it enables" | [1, 7, 12, 42] |
| Turn On, when Accessibility is not yet allowed | Cutling's own line first ("macOS will open Privacy & Security; turn on Cutling there"). Then System Settings. Then a check mark in the picker once the grant lands | The OS gives no why, and Apple's own text about this grant is the scary one. Alfred 6 and Wispr Flow both confirm the grant inside the app | [15, 19, 24] |
| First time an app shares no text, only if the first switch is on | The second question (picture 04, tile 3) | A separate practice gets a separate choice: a screenshot route is a bigger step than reading text. Wispr Flow also keeps screenshots behind a second switch, off by default | [5, 11, 23] |
| Every read | The source line, the found values, and "Nothing to suggest from X" or "X is never read" | A persistent, non-blocking notice. Attribution helps people accept a suggestion and forgive a wrong one | [5, 9, 26, 27] |
| Settings, any time | A switch per source with one sentence, and the Never Read list | On-demand notice. An easy way to withdraw | [5, 11, 25, 26] |
| When the practice changes | Ask again | A new purpose or source needs new consent (5.1.2(ii)). A changed practice deserves a new notice | [5, 11] |

**Ask once.** Not Now should not come back as a card. Frequent prompts habituate people and teach them to click
through [5, 18, 35], and the visibility and frequency of a request shape how people judge it [2]. There is one
catch: a common reason to refuse is knowing you can change it later [4]. So Settings must really be where the
plan says. I'd suggest one quiet line in the picker after Not Now, "Off · Settings", where the source line would
otherwise be. That is my suggestion, not a finding.

**Where on screen.** Inside the picker, in the space the suggestions will fill (picture 04, tile 1), not as a sheet
or alert. That's the "context-dependent" placement in [5]. It also keeps Cutling's question from looking like the
system's: the experiment recommends marking a rationale as the app's own, distinct from the OS dialog [1], and Apple forbids
pre-screens that imitate the alert [7, 43].

## How many words

| Example | Length | Source |
|---|---|---|
| Apple purpose string | One active sentence, how and why | [7] |
| Alfred 6 permission card | One sentence per permission, naming features | [19] |
| Grammarly help | Two sentences of benefit, then steps | [20] |
| Recall setup screen | About 80 words: one line of what, three points (benefit, stays on PC, control), a question, two buttons | [27] |
| Cutling draft, first question | Title 7, body 33, exception 5 | plan |

Recall carried the most suspicion of any of these and needed about 80 words. Cutling's read is smaller: one
window, on request, kept in memory. So 35 to 45 words is enough. Spend them on three facts, in this order: what
the person gets, what is read and when, and where it goes. Shih found the benefit has to be the person's, and
specific [29]. Bravo-Lillo found that against habituation, the key fact has to sit where the eye lands [35]. That
fact is "read on this Mac".

Settings sentences: one sentence, up to about 30 words (the plan's are 23 to 33).

## What to say about privacy and on-device processing

- **Say "on this Mac" / "on this iPhone", not "on-device".** It's the plain form of Apple's own claim ("without data
  leaving your device") [36]. Cutling can say it without Apple's Private Cloud Compute caveat, because it never uses
  it.
- **Say what is read, in its smallest true form.** "The window you were in when you opened Cutling." Concrete limits
  beat general reassurance: TextExpander answers the keylogger fear with "up to 30 keystrokes… in volatile memory"
  [21], and Wispr Flow lists exactly which fields and apps it skips [23].
- **State the exception, and only what is true.** Both TextExpander and Wispr Flow admit that a password field the
  app does not mark as secure may be read [21, 23]. Cutling skips `AXSecureTextField`, which has the same limit.
  "Password fields are never read" overclaims. "Fields marked as passwords are never read" doesn't.
- **"Nothing is kept" has to be true too.** The plan keeps a value the person actually used as a recent value
  (`FillInMemory`). The read text is not kept, but the used value is. Say what the read text does: "What it reads
  isn't saved or sent."
- **Name Apple Intelligence where it is used**, on the names switch, as the plan does. Say whether anything trains a
  model (nothing does) [8].
- **Don't lean on controls to carry trust.** More visible control makes people share more, not less [34]. Recall's
  on-device promise did not save it; opt-in, a visible indicator and exclusions did [27]. Cutling's real
  protection is the small read: one window, at the moment of use, in memory. The words should describe that.

## Off by default, or on

- **Mac, reading the front window: off until Turn On.** Defaults decide outcomes (20% joined under opt-in, 75%
  under opt-out [33]). Apple asks for permission before AI uses messages, with a way out [8]. Wispr Flow ships it on
  by default, but it sends the text to its servers and tells regulated users to turn it off [23]. Cutling has the
  better story and should not borrow the worse default.
- **Mac, picture route: off, behind its own question.** It carries the scariest prompt macOS has, which may repeat
  [17]. One more option needs testing before anything is built: the system window picker
  (`SCContentSharingPicker`). The person picks the window, and one developer reports that no Screen Recording grant
  is needed then [39, 40]. If that holds on macOS 15 to 27, the frightening prompt disappears, at the cost of one
  pick per use. UNSURE; put it in card SF0.
- **Copied text: on.** It needs no grant, the person put it there themselves, and Cutling's History already holds it.
  That flow stays inside its context [6]. Android's guide prefers this kind of route over asking for a permission
  [13].
- **Dates: on, no explanation needed.**
- **iPhone: no new grant.** Full Access is already held for Paste. iOS's own Full Access alert is notorious [41], so
  don't re-raise it. The one-time Suggest from Copied Text key (picture 12) is the in-context opt-in, and one
  sentence in Settings covers the rest.

## Buttons on the two questions

- **The first question is Cutling's own consent, not a pre-alert.** Two choices, Not Now / Turn On, is right. Equal
  visual weight follows Recall's "No, don't save" / "Yes, save" [27] and Google's "Don't block the user" [12].
- **The second question leads straight into a macOS prompt, so Apple's pre-alert rules apply** [7, 43]. Rename
  "Allow…" to "Turn On…" or "Continue…": Apple names "Allow" on a pre-screen button as manipulation. The HIG also
  wants a single button with no way out. Google wants a way out [12]. A Not Now is defensible here, because the
  question is a feature choice and not only a pre-alert. That's my reading, and UNSURE how App Review would see it.
- **Tell people, in one clause, what macOS will say next.** For example: "macOS will warn that this lets Cutling see
  your screen; Cutling only takes the window you were in." This is my recommendation, not a sourced finding. It
  follows from [15, 17] and from the advice to show that the rationale comes from the app [1].

## The shipped flows (pictures in `shots/`)

| App | When it asks | What it says | Shot |
|---|---|---|---|
| Alfred 6 | First launch, one setup screen with a card per permission and a check mark when granted | One feature sentence per card | `alfred-onboarding.png`, `alfred-request-permissions.png`, `alfred6-accessibility-access.png` [19] |
| Wispr Flow | Setup. Allow cards; Continue only when both are granted. Context Awareness on by default; the screenshot option off | Long help page listing what is skipped, plus a sensitive-use warning | `page-wispr-setup-guide.jpg`, `page-wispr-context-awareness.jpg` [23, 24] |
| Superwhisper | First launch for Accessibility. Context is a per-mode switch, off in most built-in modes | Three named kinds of context, and when each is captured. History shows what was sent | `page-superwhisper-context.jpg` [25] |
| ChatGPT for Mac | When the person picks Work with Apps | A chip names the app or file being read, with an × | `chatgpt-work-with-apps-banner.png`, `chatgpt-work-with-apps-setting.png` [26] |
| Microsoft Recall | Setup (OOBE), opt-in after the backlash | Benefit, "stay on your PC", control; "No, don't save" / "Yes, save" | `recall-oobe-optin.png`, `recall-windows-hello.png` [27] |
| Grammarly | When the desktop app needs it | Two sentences of benefit, the steps, revocable | `grammarly-accessibility-pane.png`, `page-grammarly-accessibility.jpg` [20] |
| TextExpander | Install. Help pages answer the keylogger fear with numbers | "never stores or sends your keystrokes" | `page-textexpander-keystrokes.jpg` [21] |
| 1Password | When Universal Autofill is turned on | Names each macOS setting and why | `page-1password-universal-autofill-settings.jpg` [22] |
| macOS itself | Screen Recording re-prompt (macOS 15) | "including personal or sensitive information" | `macos-sequoia-screen-recording-monthly-prompt.jpg` [17] |
| Apple HIG | Correct and prohibited pre-alert screens | "Next" only; no Cancel, no X, no "Allow" | `apple-hig-privacy-custom-messaging-*.png` [43] |

Not seen: Raycast's in-app Accessibility flow (no public page beyond "some commands prompt" [28]), CleanShot X (no
official help page found), Rewind/Limitless (no first-party page saved, so not cited), and Apple's Screen Time and
Apple Intelligence setup screens (only Apple's privacy text was saved [36, 37, 38], no screenshot).

## Changes to the drafted words

These are proposals against `mocks/spec.json`, in the owner's style.

> **Fill blanks from the app in front?**
> Cutling can read the window you were in when you opened it and fill the names, dates and numbers it finds. It is
> read on this Mac; what it reads isn't saved or sent.
> Fields marked as passwords are never read.
> [Not Now] [Turn On]

> **Read WhatsApp from a picture of its window?**
> WhatsApp shares no text with other apps. Cutling can take a picture of that one window, read it on this Mac and
> delete it at once. macOS will ask for Screen Recording and warn about your whole screen.
> [Not Now] [Turn On…]

Settings, Suggest from the App in Front: "…Everything is read on this Mac. What it reads isn't saved or sent." That
replaces "Nothing is saved", which the recent-values memory makes untrue.

## How to test the words

Elbitar's measures [1] and Tan's warning [30] suggest testing for understanding, not grant rate. After a tester sees
the card, ask three questions: what will Cutling read, when, and where does it go? The words pass when testers say
"the window I was in, when I open Cutling, it stays on my Mac" without prompting. Also count how many find the
switch again after Not Now [4].

## Open (UNSURE)

- Whether macOS 27 still re-asks for Screen Recording monthly [17], and whether `SCContentSharingPicker` avoids the
  grant on macOS 15 to 27 [40].
- How App Review treats a Not Now on a screen that leads into a system prompt [7, 11].
- The current iOS 27 Full Access alert wording [41].
- Effect sizes in Tan 2014 and Harbach 2014. Both papers are cited from summaries, not read in full [30, 32].
