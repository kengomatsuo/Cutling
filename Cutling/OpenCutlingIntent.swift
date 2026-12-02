//
//  OpenCutlingIntent.swift
//  Cutling
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import AppIntents

enum CutlingScreen: String, AppEnum {
    case newText
    case newImage
    case addFromClipboard

    static var typeDisplayRepresentation = TypeDisplayRepresentation("Screen")
    static var caseDisplayRepresentations: [CutlingScreen: DisplayRepresentation] = [
        .newText: "New Text Cutling",
        .newImage: "New Image Cutling",
        .addFromClipboard: "Add from Clipboard"
    ]
}

struct OpenCutlingIntent: OpenIntent {
    static var title: LocalizedStringResource = "Open Cutling"
    /// Only Control Center's buttons run it; Shortcuts offers New Text Cutling, New Image Cutling and Add from Clipboard
    /// for the same screens, where this one listed a second "Open Cutling" beside the app's own.
    static var isDiscoverable: Bool { false }

    @Parameter(title: "Screen")
    var target: CutlingScreen

    init() {
        self.target = .newText
    }

    init(target: CutlingScreen) {
        self.target = target
    }

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        defaults?.set(target.rawValue, forKey: "pendingControlAction")
        return .result()
    }
}
