import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

let marker = String(Placeholders.marker)
let sample = "On my way! See you {\(marker)When: soon | in 10 minutes | in an hour}."

// Fill a Blank is done when the field holds the sentence with its blank filled, by any answer.
check(LessonRules.isFilled(text: "On my way! See you in 10 minutes.", cutlingValue: sample), "an answer key's answer")
check(LessonRules.isFilled(text: "On my way! See you at the gate.", cutlingValue: sample), "Type with Your Keyboard")
check(LessonRules.isFilled(text: "Hello. On my way! See you soon. Bye", cutlingValue: sample), "inside a longer field")
check(!LessonRules.isFilled(text: "On my way! See you .", cutlingValue: sample), "an empty blank is not filled")
check(!LessonRules.isFilled(text: "", cutlingValue: sample), "an empty field")
check(!LessonRules.isFilled(text: "Cutling typed this for me.", cutlingValue: sample), "another cutling's text")
check(!LessonRules.isFilled(text: "Cutling typed this for me.", cutlingValue: "Cutling typed this for me."), "a cutling with no blank")
check(LessonRules.isFilled(text: "Hi Maya, thanks!", cutlingValue: "Hi {\(marker)Name}, thanks!"), "a typed blank")
check(LessonRules.isFilled(text: "a.b (c)", cutlingValue: "a.b (c) {\(marker)X}") == false, "regex characters in the text are literal")

// The lessons.
check(Lesson.allCases.map(\.key) == ["lessonDone.use", "lessonDone.fill", "lessonDone.make", "lessonDone.edit"], "stored keys")
check(LessonRules.visible(fillInsOn: true) == [.use, .fill, .make, .edit], "four lessons")
check(LessonRules.visible(fillInsOn: false) == [.use, .make, .edit], "three while fill-ins are off")
check(LessonRules.next(done: [.use], fillInsOn: true, keyboardAdded: true) == .fill, "next after setup's try")
check(LessonRules.next(done: [], fillInsOn: true, keyboardAdded: false) == .make, "lessons that need the keyboard are skipped without it")
check(LessonRules.next(done: [.use, .fill, .make], fillInsOn: true, keyboardAdded: true) == .edit, "the last one")
check(LessonRules.next(done: [.use, .fill, .make, .edit], fillInsOn: true, keyboardAdded: true) == nil, "all done")
check(LessonRules.next(done: [.use, .make, .edit], fillInsOn: false, keyboardAdded: true) == nil, "fill-ins off: three are all")
check(LessonRules.remaining(done: [.use], fillInsOn: false) == 2, "remaining counts only the visible")

// Lesson 4 reads the store, never a tap.
check(LessonRules.startTask(spot: .library, textChanged: false) == .edit, "starts at edit")
check(LessonRules.startTask(spot: .library, textChanged: true) == .delete, "text already changed")
check(LessonRules.startTask(spot: .deleted, textChanged: false) == .recover, "already deleted")
check(LessonRules.startTask(spot: .gone, textChanged: false) == .edit, "gone: added again, starts at edit")
check(LessonRules.advance(.edit, spot: .library, textChanged: false) == .edit, "edit waits")
check(LessonRules.advance(.edit, spot: .library, textChanged: true) == .delete, "edit done")
check(LessonRules.advance(.edit, spot: .deleted, textChanged: false) == .recover, "deleted without editing skips ahead")
check(LessonRules.advance(.delete, spot: .library, textChanged: true) == .delete, "delete waits")
check(LessonRules.advance(.delete, spot: .deleted, textChanged: true) == .recover, "delete done")
check(LessonRules.advance(.recover, spot: .deleted, textChanged: true) == .recover, "recover waits")
check(LessonRules.advance(.recover, spot: .library, textChanged: true) == .done, "recover done")
check(LessonRules.advance(.recover, spot: .gone, textChanged: true) == nil, "deleted for good ends the practice")
check(LessonRules.advance(.done, spot: .gone, textChanged: true) == .done, "done stays done")

// Cost: the check runs on every keystroke in the practice field.
let start = Date()
for _ in 0..<2000 { _ = LessonRules.isFilled(text: "Hello. On my way! See you in 10 minutes. Bye", cutlingValue: sample) }
let per = Date().timeIntervalSince(start) / 2000 * 1000
print(String(format: "isFilled: %.3f ms per call", per))
check(per < 1, "isFilled under a millisecond")

if failures == 0 { print("LessonRules: all passed") } else { print("\(failures) failed"); exit(1) }
