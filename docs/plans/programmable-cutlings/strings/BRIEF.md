# Programmable cutlings: what each new string means

Cutling is a snippet app. Saved texts are "cutlings", typed from Cutling's keyboard on iPhone and pasted from a picker on the
Mac. A cutling can hold blanks that are filled in each time it is used. Since 2026-11-29 a cutling can also type what one of the
person's shortcuts (Apple's Shortcuts app) returns, type a piece of text only when a condition holds (If / Otherwise / End If,
the Shortcuts app's own three words), and pick a value from a small table by another value (courier JNE gives JNE's tracking link).

No locale is the source the others are translated from; English is a peer. Write each string from its meaning below, the way
that language's iOS and macOS talk, with:

- the words the language's `Cutling/<lang>.lproj/Localizable.strings` already uses: its "cutling", its blank ("Next Blank",
  "Nothing here fits a blank"), "Choices", "From %@", "Reading %@…", "Needs permission to read windows", the card
  "Next, macOS will ask you" and its text, and the politeness level of its newest strings;
- Apple's own words wherever Apple has one, read from this Mac's Shortcuts tables
  (`/System/Library/PrivateFrameworks/WorkflowKit.framework/…/Localizable.loctable`, ContentKit, WorkflowUI): the app's name
  Shortcuts, shortcut, If, Otherwise, End If, "Shortcut Result" (Apple's name for what Run Shortcut returns), Condition, Input,
  Value, Automation, Shortcut Name, Search Shortcuts, is / is not / contains;
- `%@` kept exactly (reorder with `%1$@` `%2$@`), `${name}` and `${value}` kept exactly in I5, `**…**` kept around the same
  words in M3, “Shortcuts Events” left in English in M3 (macOS shows that name untranslated in its question).

Strings marked *every use* show each time a cutling is used: a phrase, never a sentence, eight words at most.

## Keys

`app` = Cutling, `all` = every target that draws pills (Cutling, CutlingKeyboard, CutlingShare, CutlingAction, CutlingWidgets,
CutlingMessages), `act` = CutlingAction, `kb` = CutlingKeyboard, `info` = `Cutling/<lang>.lproj/InfoPlist.strings`.

| ID | Key | In | Where, role | Must mean |
|---|---|---|---|---|
| A1 | Shortcuts and Logic | app | Editor, Add Variable list: section header beside "Filled In When Used" and "Dates and Times". | The group holding the three parts below: shortcuts, and logic. |
| A2 | Shortcut Result | app | Row title in that list, and the title of its form. | A part of the cutling that types what a shortcut returns. Apple's "Shortcut Result". |
| A3 | What a shortcut returns | app | Grey sample under A2. Phrase. | Whatever a shortcut gives back. |
| A4 | If | app | Row title, form title, and the label of the form's first picker. | Apple's If action, by its Shortcuts name. |
| A5 | Text typed only when… | app | Grey sample under A4. Ends in an ellipsis: the sentence is left open. | Text that is typed only when (something holds). |
| A6 | Lookup Table | app | Row title and form title. | A table that turns one value into another. |
| A7 | JNE → jne.co.id/track | app | Grey sample under A6: a courier's name and its tracking page. | Data, the same everywhere. |
| P1 | If %@ | all | Grey pill inside the cutling's text. `%@` is one of C1 to C7. *Every use.* | "If Plan is Pro". |
| P2 | Otherwise If %@ | all | Pill. `%@` is one of C1 to C7. *Every use.* | "Otherwise, if Plan is Team". |
| P3 | Otherwise | all | Pill, and the word L25 names. *Every use.* | Apple's Otherwise. |
| P4 | End If | all | Pill closing the If. *Every use.* | Apple's End If. |
| P5 | %@ → Table | all | Pill for a lookup table. `%@` is the blank it reads, e.g. "Courier". *Every use.* | Courier, looked up in a table. Right-to-left scripts point the arrow the other way. |
| C1 | %@ is %@ | all | Only ever inside P1 or P2. First `%@` a blank's name, second a value: "Plan", "Pro". | Plan is Pro, in the word order "If …" needs. |
| C2 | %@ is not %@ | all | As C1. | Plan is not Pro. |
| C3 | %@ contains %@ | all | As C1. | Note contains "urgent". |
| C4 | %@ is empty | all | As C1, one `%@`. | Nothing was filled in for Plan. |
| C5 | %@ is not empty | all | As C1. | Something was filled in for Plan. |
| C6 | time is before %@ | all | As C1. `%@` a clock time, "12:00". | The time now is earlier than 12:00. |
| C7 | time is after %@ | all | As C1. | The time now is later than 12:00. |
| D1 | the day is %@ | all | Only ever inside P1 or P2, when the If looks at the day. `%@` is L24, X1 or the system's name of a day of the week ("Monday"). | Today is a weekend day, a weekday, or Monday: "If the day is Weekend". |
| D2 | the day is not %@ | all | As D1. | Today is not that. |
| F1 | Running %@… | app, act | One grey line under a Shortcut result's field while its shortcut runs, beside a spinner; the Mac picker's line too. `%@` the shortcut's name, "Tracking status". *Every use.* | That shortcut is running now. |
| F2 | Run Again | app, act | Small button after a run that gave nothing. *Every use.* | Run the shortcut once more. |
| F3 | No answer from Shortcuts | app, act | iPhone, same line: the Shortcuts app never came back with a result. *Every use.* | Shortcuts gave no answer. |
| F4 | Stopped in Shortcuts | app, act | iPhone: the person cancelled the run inside the Shortcuts app. *Every use.* | It was stopped in Shortcuts. |
| F5 | %@ returned nothing | app, act | The shortcut ran and gave back no text. *Every use.* | "Tracking status" returned nothing. |
| F6 | No shortcut named %@ on this Mac | app, act | No shortcut has that name. *Every use.* | This Mac has no shortcut called "Tracking status". |
| F7 | Needs permission to run shortcuts | app, act | Mac: the person said no to macOS's question. Twin of "Needs permission to read windows". *Every use.* | Cutling has not been allowed to run shortcuts. |
| F8 | No shortcut named %@ on this iPhone | app, act | As F6 on iPhone. *Every use.* | This iPhone has no shortcut called "Tracking status". |
| F11 | No shortcut named %@ on this iPad | all | As F8 on iPad. F6, F8 and F11 are in every target since `ShortcutRun.missingText` moved to `ShortcutResults.swift`. *Every use.* | This iPad has no shortcut called "Tracking status". |
| F9 | %@ didn’t finish | app, act | The run ended in an error. *Every use.* | "Tracking status" did not finish. |
| F10 | %@ took too long | app | The run passed 20 seconds. Apple has “%@” took too long to run. *Every use.* | "Tracking status" took too long. |
| L1 | Name in Shortcuts | app | Shortcut Result form, text field placeholder. | The shortcut's name as the Shortcuts app shows it. |
| L2 | Search Shortcuts | app | Mac, search field over the list of the person's shortcuts. Apple's "Search Shortcuts". | Search your shortcuts. |
| L3 | Loading your shortcuts… | app | Mac, beside a spinner while that list loads. | Your shortcuts are being fetched. |
| L4 | iOS doesn’t let an app list your shortcuts, so type the name as it is in Shortcuts. | app | iPhone, footer under L1. | Apps can't see the list of your shortcuts on iOS; type the name exactly as Shortcuts shows it. |
| L5 | Input | app | Section header over a field whose placeholder is the existing "None". The field names the blank whose value the shortcut receives. Apple's "Input". | What is handed to the shortcut. |
| L6 | Use Latest Value For | app | Picker label; its options are L7 to L10. | How long the last result stays good enough to type without running the shortcut again. |
| L7 | 15 Minutes | app | Option of L6. | A span of 15 minutes. |
| L8 | 1 Hour | app | Option of L6. | One hour. |
| L9 | 1 Day | app | Option of L6. | One day. |
| L10 | 1 Week | app | Option of L6. | One week. |
| L11 | The keyboard and the share sheet can’t run a shortcut. They type its latest value while it is newer than this. | app | Footer under L6. | Cutling's keyboard and the share sheet cannot run shortcuts; they type the last result as long as it is younger than the span picked above. |
| L12 | Run Now | app | Button in the form. | Run this shortcut right now, to try it. |
| L13 | Latest Value | app | Row label; beside it the last result and its age. | The most recent result. |
| L14 | In Shortcuts, open “%@” and add Update Cutling Value as its last action. | app | iPhone, step 1 of 3 under L19. `%@` the shortcut's name, or L15 when none is typed. The action's name is I1, word for word. | In the Shortcuts app, open that shortcut and put the action "Update Cutling Value" at its end. |
| L15 | your shortcut | app | Stands where L14's `%@` is, inside its quotation marks. Lower case. | The person's own shortcut, not yet named. |
| L16 | Give it the shortcut’s result. | app | Step 2. "It" is the action of L14. | Hand that action what the shortcut produced. |
| L17 | Run the shortcut from an automation: when an app opens, or every morning. | app | Step 3. Apple's "Automation". | Let an automation run the shortcut, for example whenever a certain app is opened, or each morning. |
| L18 | Open Shortcuts | app | Button under the steps. | Open the Shortcuts app. |
| L19 | Keep It Fresh with an Automation | app | iPhone, section header over the three steps. | An automation keeps the value up to date. |
| L20 | A Blank or Shortcut Result | app | If form, first option of the picker labelled A4: what the If looks at. | One of this cutling's blanks, or one of its Shortcut results. |
| L21 | The Day | app | Second option. | Which day of the week today is. |
| L22 | The Time | app | Third option. | What time it is now. |
| L23 | Test | app | Picker label over O1 to O7. Apple's If action calls this slot "Condition". | Which comparison is made. |
| O1 | is | app | Option of L23. Apple's "is". | Equals. |
| O2 | is not | app | Option. Apple's "is not". | Does not equal. |
| O3 | contains | app | Option. Apple's "contains". | Has this text somewhere in it. |
| O4 | is empty | app | Option. | Nothing was filled in. |
| O5 | is not empty | app | Option. | Something was filled in. |
| O6 | is before | app | Option, when the If looks at the time. | Earlier than the time picked. |
| O7 | is after | app | Option. | Later than the time picked. |
| L24 | Weekend | all | If form, day picker, beside X1 and the seven day names; also the `%@` of D1 and D2. | Saturday or Sunday. |
| X1 | Weekdays | all | Same picker, the option after L24; also the `%@` of D1 and D2, so it is written in the form that completes them (most languages: one weekday, in the singular). | A day from Monday to Friday. |
| W1 | Which Day | app | Label of that picker. | Which day the If looks for. |
| W2 | Time of Day | app | If form, label of the clock picker shown when the If looks at the time. | The clock time the present time is compared with. |
| L25 | The text between If and Otherwise is typed only when this is true. | app | Footer of the If form. "If" and "Otherwise" are the pills A4 and P3, same words. | What stands between the If pill and the Otherwise pill is typed only when the condition above holds. |
| L26 | Pick By | app | Lookup Table form, section header over a field that takes a blank's name. | The blank whose value picks the row. |
| L27 | When %@ Is | app | Placeholder of each row's left field. `%@` the blank's name, "Courier" (or the existing "Name"). The right field's placeholder is V1. | When Courier is (this) … then type (that). |
| L28 | Add Row | app | Button. | Add one more row to the table. |
| L29 | Anything Else | app | Grey label of the last row, then an arrow and a V1 field. | Any value that no row names. |
| L30 | %@ offers these as its choices. | app | Footer. `%@` the blank's name. Use the file's "Choices". | The blank "Courier" will offer the rows' left-hand values as its choices. |
| V1 | Value | app | Placeholder of the If form's value field and of the table's right-hand fields; in the Shortcuts app, the name of the action's second parameter. Apple's "Value". | A value. |
| I1 | Update Cutling Value | app | Name of Cutling's action in the Shortcuts app. Built like the file's "Get Cutling Text". | Replace the value Cutling keeps for a shortcut. |
| I2 | Keep a shortcut's result in Cutling, so the keyboard types it without running the shortcut. | app | That action's description in Shortcuts. | Stores a shortcut's result in Cutling so that Cutling's keyboard can type it without the shortcut having to run. |
| I3 | Shortcut Name | app | Parameter name. Apple's "Shortcut Name". | The shortcut's name. |
| I4 | For Input | app | Optional parameter name. | The input this result belongs to (the order number it was looked up for). |
| I5 | Update ${name} to ${value} | app | The action's one-line sentence in Shortcuts; `${name}` shows as the shortcut's name, `${value}` as the value. | Set the value kept for that shortcut to this value. |
| M1 | From Shortcuts · %@ | app | Mac picker, small detail under a suggested value. `%@` the shortcut's name. Built on the file's "From %@". *Every use.* | This value came from Shortcuts, from that shortcut. |
| M2 | Latest value · %@ | app | Same place. `%@` an age the system writes, "3 hr ago". *Every use.* | The last value known, and how old it is. |
| M3 | macOS will say Cutling wants to control “Shortcuts Events”. That is the part of macOS that runs shortcuts. Cutling uses it only to run the shortcuts your cutlings name, **on this Mac**, and type what they return. | app | Mac picker, card titled with the existing "Next, macOS will ask you", shown once before macOS's own question. Twin of the file's card about “control this computer”. | macOS is about to say Cutling wants to control "Shortcuts Events". That is the piece of macOS that runs shortcuts. Cutling uses it only to run the shortcuts named in your cutlings, on this Mac, and to type what they return. |
| K1 | No Value Yet | kb | Keyboard, one wide key that cannot be tapped: a Shortcut result that has never been run. *Every use.* | There is no value yet. |
| K2 | No Value for %@ | kb | Same key. `%@` what was filled in the blank the shortcut reads, "A-20517". *Every use.* | There is no value for A-20517. |
| N1 | NSAppleEventsUsageDescription | info | The line macOS prints in its own question about Shortcuts Events. One sentence. | Cutling runs the shortcuts named in your cutlings and types what they return. |

## What to write

`group_<x>.py` in this folder: `T = {"<lang>": {"A1": "…", …}}`, every ID but A7, and `B = {"<lang>": {"<ID>": "…"}}`, each
sentence put back into English without looking at the key. `group_h.py` holds the six keys added on 2026-11-29 (X1, W1, W2,
D1, D2, F11) for every language. `python3 scripts/apply-programmable-strings.py` checks the placeholders and adds the keys a folder lacks,
never changing a line that is there. `--check` only reports and exits 1 while a folder lacks a key or a string is malformed,
`--refresh` rewrites a changed value inside the script's own block, and `--backcheck` writes `backcheck.md` from the `B` tables.

Languages Apple ships no Shortcuts tables for on this Mac (bg, sr, et, lt, lv, fil, sw, fa, ur, bn, gu, kn, ml, mr, or, pa,
ta, te) have If, Otherwise, End If and the app's name from the file's own words or the meaning alone; a native reader has
not seen them.

## Known limits of the keys themselves

- The forms' "Name" and "None" placeholders reuse older keys of the same meaning.
- Closed on 2026-11-29 by keys of their own: the day picker's Monday-to-Friday option (X1, was the stamp's "Weekday"), the
  picker labels (W1, W2, were "Day" and "Time"), the day pill (D1, D2, was C1 with the engine's raw words) and the iPad (F11).
