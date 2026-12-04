//
//  LessonRules.swift
//  Cutling
//
//  The four lessons' pure rules (docs/plans/release-2.0/walkthrough.md `rules`): which lessons there are, which is next, when a
//  blank counts as filled, and how Edit, Delete and Recover moves from one task to the next. Foundation only, so a test
//  compiles it alone (Tests/LessonRules); the screens that use it are in Lessons.swift.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

/// The lessons of How to Use Cutling, in the order they are taught.
nonisolated enum Lesson: Int, CaseIterable, Identifiable, Sendable {
    case use, fill, make, edit

    var id: Int { rawValue }

    /// The `Bool` in `UserDefaults.standard`, written once when the lesson is done and never set back.
    var key: String {
        switch self {
        case .use: "lessonDone.use"
        case .fill: "lessonDone.fill"
        case .make: "lessonDone.make"
        case .edit: "lessonDone.edit"
        }
    }

    /// Whether the lesson is taught on the keyboard, which must be added for it to run.
    var needsKeyboard: Bool { self == .use || self == .fill }
}

/// Where lesson 4's cutling is, read from the store.
nonisolated enum SampleSpot: Sendable { case library, deleted, gone }

/// The three tasks of Edit, Delete and Recover; `done` once the cutling is back.
nonisolated enum EditTask: Sendable { case edit, delete, recover, done }

nonisolated enum LessonRules {
    /// The lessons shown: Fill a Blank is left out while fill-ins are off.
    static func visible(fillInsOn: Bool) -> [Lesson] {
        Lesson.allCases.filter { $0 != .fill || fillInsOn }
    }

    /// How many shown lessons are not done.
    static func remaining(done: Set<Lesson>, fillInsOn: Bool) -> Int {
        visible(fillInsOn: fillInsOn).filter { !done.contains($0) }.count
    }

    /// The first lesson not done that can run here: the keyboard's lessons wait until the keyboard is added.
    static func next(done: Set<Lesson>, fillInsOn: Bool, keyboardAdded: Bool) -> Lesson? {
        visible(fillInsOn: fillInsOn).first { !done.contains($0) && (keyboardAdded || !$0.needsKeyboard) }
    }

    /// Whether `text` holds the sentence of the cutling whose text is `cutlingValue`, every blank filled with something.
    /// An empty blank or a cutling with no blank is not filled.
    static func isFilled(text: String, cutlingValue: String) -> Bool {
        guard !text.isEmpty, cutlingValue.contains(Placeholders.marker) else { return false }
        let template = Placeholders(cutlingValue, marked: true)
        guard template.hasTokens else { return false }
        var pattern = ""
        var blanks = 0
        for piece in template.pieces {
            switch piece {
            case .text(let run): pattern += NSRegularExpression.escapedPattern(for: run)
            case .field: pattern += ".+?"; blanks += 1
            default: pattern += ".*?"
            }
        }
        guard blanks > 0, let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return false }
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// The task the strip starts at, from where lesson 4's cutling is now. A cutling that is gone is added again, and starts at edit.
    static func startTask(spot: SampleSpot, textChanged: Bool) -> EditTask {
        switch spot {
        case .library: textChanged ? .delete : .edit
        case .deleted: .recover
        case .gone: .edit
        }
    }

    /// The task after the store changed; nil when the cutling was deleted for good, which ends the practice.
    static func advance(_ task: EditTask, spot: SampleSpot, textChanged: Bool) -> EditTask? {
        switch (task, spot) {
        case (.done, _): .done
        case (_, .gone): nil
        case (.edit, .library): textChanged ? .delete : .edit
        case (.edit, .deleted), (.delete, .deleted): .recover
        case (.delete, .library): .delete
        case (.recover, .library): .done
        case (.recover, .deleted): .recover
        }
    }
}
