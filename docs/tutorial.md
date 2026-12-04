# How to Use Cutling: the four lessons

Replaced the 13-step coach-mark walkthrough (REL-69). Build spec: [plans/release-2.0/walkthrough.md](plans/release-2.0/walkthrough.md);
research: [research/onboarding/walkthrough.md](research/onboarding/walkthrough.md). iPhone and iPad only; the Mac shows none of it.

## What a person meets

- A card at the top of the library, after the setup guide's last page on an install that began on 2.0: a ring of four parts,
  "How to Use Cutling" and "Next: <lesson>". Its close button sets `lessonsCardClosed` and shows `LessonsWhereTip` once. The card
  leaves when the last lesson is done, and is absent while searching and in Select mode.
- How to Use Cutling (`LessonsSheet`, `Cutling/Lessons.swift`): a sheet of four rows, opened by the card or by the row in Keyboard
  settings (`LessonsRouter`). Nothing starts by itself.
- 1. Use a Cutling, 2. Fill a Blank, 3. Make Your Own: pages on `PracticeScreen`, the field with the keyboard up that Switch to Cutling
  uses too. The line follows the keyboard (`SystemKeyboardRecorder.cutlingUp`, `fillInUp`), and Continue arrives only once the field
  holds the result.
- 4. Edit, Delete and Recover: `EditLessonPage`, then `EditPractice` and `LessonStrip` in the real library, the editor and Recently
  Deleted. Each task is read from the store (`LessonRules.advance`), never from a tap. Nothing is dimmed or disabled.

## What is stored

`lessonDone.use`, `.fill`, `.make`, `.edit`, `lessonsOffered`, `lessonsCardClosed`: `Bool`s in `UserDefaults.standard`, each written
once (`LessonProgress`). A lesson done anywhere completes itself (`LessonProgress.refresh`): setup's try (`setupTypedOnce`), the
keyboard in any app (empty files `keyboardTapped` and `keyboardFilled` in the App Group's `Lists/`, written by the keyboard because a
shared default is dropped without Full Access, `LessonMarks`), a fill through the app's Fill In form, and any cutling that is not a
sample. `hasSeenInteractiveTutorial` stays as the flag that lets the contextual tips show.

## Samples

Try Me (setup) and On My Way (`Cutling.fillSampleID`, fixed so two devices make one synced record) are the app's: neither counts
toward the free five (`CutlingStore.isSample`), and recovering either never opens the unlock sheet.

## Notices

The keyboard posts `com.matsuokengo.Cutling.fillInShown` and `fillInHidden` when its fill-in screen opens and closes. A notice that
never arrives leaves the page on its tap line, which still reads true.

## Quiet tips

`LessonQuiet.isActive` is true while a lesson page or the strip is up; `FillInTip.lessonActive`, the Shortcuts teaching and the
contextual tips wait on it.

## Tests

`Tests/LessonRules` (pure rules), `CutlingUITests/LessonsWalkUITests.swift` (one walk of the four lessons).
