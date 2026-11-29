# New strings for card ASG121: what each one means

Cutling is a snippet app: saved texts are "cutlings", typed from Cutling's keyboard on iPhone and pasted from a picker on the Mac.
A cutling can hold blanks (fill-ins) that are filled in each time it is used. Write each string from its meaning below, the way
that language's iOS and macOS system UI talks, reusing the words the language's existing `Cutling/<lang>.lproj/Localizable.strings`
already uses: its form of "Cutling"/"cutlings", "Suggest for Input Types" (the neighbouring section's title, whose wording the new
"Suggest for Words" must match), its word for a blank/fill-in field, "Suggestions" (as in `CutlingKeyboard/<lang>.lproj`).

| # | key (English as shown) | what it means and where |
|---|---|---|
| 1 | Suggested Blanks | Title over a row of chips under a cutling's text in the editor. Each chip is a value found in the text (an order number, a date, a name) that one tap turns into a blank. Title case in English. |
| 2 | Suggest for Words | Editor section title, sitting just above "Suggest for Input Types" and built the same way: this cutling is suggested when the person types these words. Also the Settings switch that turns the feature on or off. |
| 3 | Type one of these words and this cutling comes first. | Footer under that section's list of words. "comes first" = appears at the top of the keyboard / picker. |
| 4 | Add a word | Placeholder in a text field where the person types a new word for the list. |
| 5 | Add Blank | Name of the undo step after a chip was tapped (shown as "Undo Add Blank" in the Edit menu). |
| 6 | Hide Suggested Blanks | Accessibility label of the ✕ button that hides the Suggested Blanks row for this cutling for good. |
| 7 | Remove %@ | Accessibility label of a word chip's remove button; %@ is the word. |
| 8 | %@: %@ | Accessibility label of a value chip: first %@ the kind (Order Number), second the value (A-20481). Keep both %@ in order; change only the separator if the language writes it differently (French "%@ : %@"). |
| 9 | A cutling comes first when you type words it is about. The words stay on this device. | Footer of the Settings switch "Suggest for Words" on iPhone, and its description on the Mac. |
| 10 | From copied text | Small note at the right of the Mac picker's "Suggestions" header: these cutlings are suggested because of text the person just copied. Sentence case. |
| 11 | Suggestions | Header of that group in the Mac picker; use the same word as the keyboard's `CutlingKeyboard/<lang>.lproj` "Suggestions". |

## What to write

`docs/research/ondevice-ml/strings/<group>.py` defining `T = {"<lang>": [s1, ..., s11], ...}` in the order above, one entry per
language code given to you (the base language; regional folders take it). Then `<group>-backcheck.md`: each string translated back
into English without looking at the English, so a reader can see the meaning held.
