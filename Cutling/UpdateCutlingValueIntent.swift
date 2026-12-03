//
//  UpdateCutlingValueIntent.swift
//  Cutling
//
//  Update Cutling Value: a person's shortcut hands Cutling its result, which becomes that Shortcut result's latest
//  value. Put at the end of the shortcut and run from an automation (when WhatsApp opens, every morning), it keeps the
//  keyboard's value fresh without Cutling or Shortcuts ever showing: the keyboard cannot run a shortcut itself.
//  Runs in the background. Full account: docs/plans/programmable-cutlings/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import AppIntents

struct UpdateCutlingValueIntent: AppIntent {
    static var title: LocalizedStringResource = "Update Cutling Value"
    static var description = IntentDescription("Keep a shortcut's result in Cutling, so the keyboard types it without running the shortcut.")

    /// The shortcut's name as the cutling writes it.
    @Parameter(title: "Shortcut Name")
    var name: String

    @Parameter(title: "Value", inputOptions: String.IntentInputOptions(multiline: true))
    var value: String

    /// Only for a result that takes an input: the value of the blank it was run with.
    @Parameter(title: "For Input")
    var input: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Update \(\.$name) to \(\.$value)") {
            \.$input
        }
    }

    static var openAppWhenRun: Bool { false }

    @available(iOS 26.0, macOS 26.0, *)
    static var supportedModes: IntentModes { [.background] }

    init() {}

    init(name: String, value: String, input: String? = nil) {
        self.name = name
        self.value = value
        self.input = input
    }

    /// An empty run returns "" as it always has, so a shortcut that ends here goes on; the dialog says nothing was kept.
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else {
            return .result(value: "", dialog: IntentDialog(stringLiteral: String(localized: "Nothing to save.")))
        }
        // A shortcut that handed back nothing keeps the last value.
        guard let clean = ShortcutResults.clean(value) else {
            return .result(value: "", dialog: IntentDialog(CutlingIntentError.emptyValue.localizedStringResource))
        }
        guard ShortcutResults.save(clean, name: trimmedName, input: input) else {
            // The App Group could not be written: the action itself failed.
            throw CutlingIntentError.notKept
        }
        return .result(value: clean, dialog: IntentDialog(stringLiteral: String(localized: "Saved!")))
    }
}
