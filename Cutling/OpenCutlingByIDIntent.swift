//
//  OpenCutlingByIDIntent.swift
//  Cutling
//
//  Primary action when the user taps a Cutling result in Spotlight
//  (or via the entity in Shortcuts). Copies the cutling's contents
//  to the system pasteboard so the user can paste immediately into
//  whichever app they're heading to next. The app still foregrounds
//  (OpenIntent semantics force that), and surfaces a brief "Copied"
//  banner via the shared app group flag.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import AppIntents
import Foundation

struct OpenCutlingByIDIntent: OpenIntent {
    /// Its own name in Shortcuts: it copies and then opens Cutling, where CopyCutlingIntent copies silently.
    static var title: LocalizedStringResource = "Copy and Open Cutling"
    static var description = IntentDescription("Copy a cutling's contents to the clipboard.")

    @Parameter(title: "Cutling")
    var target: CutlingAppEntity

    init() {}

    init(target: CutlingAppEntity) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try CutlingIntentCopy.copy(id: target.id)
        ShortcutTeaching.recordCopyCutlingRun()

        // Flag for the main app to render a "Copied" banner on scene-active: only once something was copied.
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?
            .set(target.id.uuidString, forKey: "pendingCopiedCutlingID")

        return .result()
    }
}
