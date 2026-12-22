# App Store description: meaning brief

What each added line of Cutling's App Store description (`fastlane/metadata/<locale>/description.txt`
for iOS, `fastlane/metadata_mac/<locale>/description.txt` for Mac; today both trees hold the same
text) must mean. No locale is the source the others are translated from: each line is written
fresh in its language from this brief, in the voice of the description already in that file.

## Last bullet: the Mac clipboard history skips concealed items

- Where: the final line of the "Why Cutling?" bullet list, after the colour-label and icon bullet,
  with the same bullet mark and punctuation the file's other bullets use.
- Meaning: Cutling's Mac clipboard history skips items that a password manager marks as concealed.
  Unmarked text can still appear in the history.
- Length: one line, about as long as the longest bullet already in the file.
- Words: name the history and the password manager the way the app's own strings in that language
  do (`Cutling/<lproj>/Localizable.strings`, the line about items flagged as concealed by password
  managers being ignored). Keep "Cutling" and "Mac" in their brand form.
