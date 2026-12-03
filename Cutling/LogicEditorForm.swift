//
//  LogicEditorForm.swift
//  Cutling
//
//  The editor's form for the three programmable parts: a Shortcut result (its name, the blank it takes as input, how
//  long its latest value counts as fresh, Run Now), an If (what it tests), and a lookup table (what picks the row, the
//  rows, Anything Else). One SwiftUI form on iPhone, iPad and Mac. iOS can't list a person's shortcuts, so the name is
//  typed there; the Mac lists them through Shortcuts Events.
//  Full account: docs/plans/programmable-cutlings/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Opens the right form for a fill-in: the blank and date form, or this one for the programmable parts.
struct FillInEditorView: View {
    let initial: FillInEdit
    let showsCancel: Bool
    let onSave: (FillInEdit) -> Void

    var body: some View {
        switch initial {
        case .blank, .stamp: FillInEditorForm(initial: initial, showsCancel: showsCancel, onSave: onSave)
        default: LogicEditorForm(initial: initial, showsCancel: showsCancel, onSave: onSave)
        }
    }
}

struct LogicEditorForm: View {
    let initial: FillInEdit
    let showsCancel: Bool
    let onSave: (FillInEdit) -> Void
    @Environment(\.dismiss) private var dismiss

    // Shortcut result
    @State private var name = ""
    @State private var input = ""
    @State private var fresh: TimeInterval = Placeholders.ShortcutRef.defaultFresh
    @State private var running = false
    /// Run Now's last outcome, with the name and input it ran with: it speaks only while those are still in the fields.
    @State private var lastRun: (outcome: ShortcutRun, name: String, input: String)?
    #if os(macOS)
    @State private var names: [String]?
    @State private var search = ""
    #endif

    // If
    private enum Subject: Hashable { case blank, day, time }
    private enum Test: Hashable { case equals, notEquals, contains, empty, notEmpty, before, after }
    @State private var subject: Subject = .blank
    @State private var subjectLabel = ""
    @State private var test: Test = .equals
    @State private var value = ""
    /// What each subject had in `value` while another was picked.
    @State private var blankValue = ""
    @State private var dayValue = ""
    private static let dayValues = ["weekend", "weekday", "sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    @State private var clock = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()) ?? Date()

    // Lookup table
    private struct Row: Identifiable { let id = UUID(); var key: String; var value: String }
    @State private var pickBy = ""
    @State private var rows: [Row] = []
    @State private var fallback = ""

    init(initial: FillInEdit, showsCancel: Bool, onSave: @escaping (FillInEdit) -> Void) {
        self.initial = initial
        self.showsCancel = showsCancel
        self.onSave = onSave
        switch initial {
        case .shortcut(let ref):
            _name = State(initialValue: ref.name)
            _input = State(initialValue: ref.input ?? "")
            _fresh = State(initialValue: ref.freshFor)
        case .condition(let condition):
            let lower = condition.subject.lowercased()
            _subject = State(initialValue: lower == "day" ? .day : lower == "time" ? .time : .blank)
            _subjectLabel = State(initialValue: condition.isClock ? "" : condition.subject)
            switch condition.test {
            case .equals(let v): _test = State(initialValue: .equals); _value = State(initialValue: v)
            case .notEquals(let v): _test = State(initialValue: .notEquals); _value = State(initialValue: v)
            case .contains(let v): _test = State(initialValue: .contains); _value = State(initialValue: v)
            case .empty: _test = State(initialValue: .empty)
            case .notEmpty: _test = State(initialValue: .notEmpty)
            case .before(let m), .after(let m):
                if case .before = condition.test { _test = State(initialValue: .before) } else { _test = State(initialValue: .after) }
                _clock = State(initialValue: Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date())
            }
        case .lookup(let lookup):
            _pickBy = State(initialValue: lookup.subject)
            _rows = State(initialValue: lookup.rows.map { Row(key: $0.key, value: $0.value) })
            _fallback = State(initialValue: lookup.fallback ?? "")
        default: break
        }
    }

    private var draft: FillInEdit {
        switch initial {
        case .shortcut:
            let trimmed = input.trimmingCharacters(in: .whitespaces)
            return .shortcut(.init(name: name.trimmingCharacters(in: .whitespaces), input: trimmed.isEmpty ? nil : trimmed,
                                   fresh: fresh == Placeholders.ShortcutRef.defaultFresh ? nil : fresh))
        case .condition:
            let minutes = Calendar.current.component(.hour, from: clock) * 60 + Calendar.current.component(.minute, from: clock)
            let who = subject == .day ? "day" : subject == .time ? "time" : subjectLabel.trimmingCharacters(in: .whitespaces)
            let what: Placeholders.Condition.Test = switch subject == .time ? (test == .after ? .after : .before) : test {
            case .equals: .equals(value)
            case .notEquals: .notEquals(value)
            case .contains: .contains(value)
            case .empty: .empty
            case .notEmpty: .notEmpty
            case .before: .before(minutes)
            case .after: .after(minutes)
            }
            return .condition(.init(subject: who, test: what))
        default:
            let kept = rows.filter { !$0.key.trimmingCharacters(in: .whitespaces).isEmpty }
            return .lookup(.init(subject: pickBy.trimmingCharacters(in: .whitespaces),
                                 rows: kept.map { .init(key: $0.key.trimmingCharacters(in: .whitespaces), value: $0.value) },
                                 fallback: fallback.isEmpty ? nil : fallback))
        }
    }

    private var title: LocalizedStringKey {
        switch initial {
        case .shortcut: "Shortcut Result"
        case .condition: "If"
        default: "Lookup Table"
        }
    }

    var body: some View {
        Form {
            switch initial {
            case .shortcut: shortcutSections
            case .condition: ifSections
            default: lookupSections
            }
        }
        .formStyle(.grouped)
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if showsCancel {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { onSave(draft); dismiss() }
                    .disabled(!draft.isValid)
                    .accessibilityIdentifier("logicDone")
            }
        }
    }

    // MARK: Shortcut result

    @ViewBuilder private var shortcutSections: some View {
        Section {
            TextField("Name in Shortcuts", text: $name)
                .accessibilityIdentifier("shortcutName")
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
            #if os(macOS)
            if let names {
                let shown = names.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }
                TextField("Search Shortcuts", text: $search)
                ForEach(shown.prefix(12), id: \.self) { candidate in
                    Button { name = candidate } label: {
                        HStack {
                            Label(candidate, systemImage: "square.stack.3d.up")
                            Spacer()
                            if candidate == name { Image(systemName: "checkmark").foregroundStyle(.tint) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 6) { ProgressView().controlSize(.small); Text("Loading your shortcuts…").foregroundStyle(.secondary) }
            }
            #endif
        } footer: {
            #if os(iOS)
            Text("iOS doesn’t let an app list your shortcuts, so type the name as it is in Shortcuts.")
            #endif
        }
        #if os(macOS)
        .task { names = await ShortcutRunner.names() ?? [] }
        #endif
        Section("Input") {
            TextField("None", text: $input)
                .accessibilityIdentifier("shortcutInput")
        }
        Section {
            Picker("Use Latest Value For", selection: $fresh) {
                Text("15 Minutes").tag(TimeInterval(15 * 60))
                Text("1 Hour").tag(TimeInterval(3600))
                Text("1 Day").tag(TimeInterval(86400))
                Text("1 Week").tag(TimeInterval(7 * 86400))
            }
        } footer: {
            Text("The keyboard and the share sheet can’t run a shortcut. They type its latest value while it is newer than this.")
        }
        Section {
            Button {
                running = true
                Task { @MainActor in
                    let trimmed = input.trimmingCharacters(in: .whitespaces)
                    let ran = name.trimmingCharacters(in: .whitespaces)
                    lastRun = (await ShortcutRunner.shared.run(ran, input: trimmed.isEmpty ? nil : trimmed), ran, trimmed)
                    running = false
                }
            } label: {
                HStack {
                    Text("Run Now")
                    Spacer()
                    if running { ProgressView().controlSize(.small) }
                }
            }
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || running)
            .accessibilityIdentifier("shortcutRunNow")
            // A failed run says so even when an older value is kept; the kept value still shows under it.
            if let failure = runFailure {
                Text(verbatim: failure).foregroundStyle(.secondary)
            }
            if let latest = ShortcutResults.latest(name: name, input: input.isEmpty ? nil : input) {
                LabeledContent("Latest Value") {
                    VStack(alignment: .trailing) {
                        Text(verbatim: latest.value).lineLimit(2)
                        Text(verbatim: ShortcutResults.age(of: latest)).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        #if os(iOS)
        Section {
            Text("In Shortcuts, open “\(name.isEmpty ? String(localized: "your shortcut") : name)” and add Update Cutling Value as its last action.")
            Text("Give it the shortcut’s result.")
            Text("Run the shortcut from an automation: when an app opens, or every morning.")
            Button("Open Shortcuts") {
                if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
            }
        } header: {
            Text("Keep It Fresh with an Automation")
        }
        #endif
    }

    /// What went wrong on the last Run Now, named as it ran; nil after a value, or once the name or input was edited.
    private var runFailure: String? {
        guard let lastRun, lastRun.name == name.trimmingCharacters(in: .whitespaces),
              lastRun.input == input.trimmingCharacters(in: .whitespaces) else { return nil }
        if case .value = lastRun.outcome { return nil }
        return Self.problem(lastRun.outcome, lastRun.name)
    }

    private static func problem(_ outcome: ShortcutRun, _ name: String) -> String {
        switch outcome {
        case .value: ""
        case .timedOut: String(localized: "\(name) took too long")
        case .nothing: String(localized: "\(name) returned nothing")
        case .cancelled: String(localized: "Stopped in Shortcuts")
        case .notAllowed: String(localized: "Needs permission to run shortcuts")
        case .missing: ShortcutRun.missingText(name)
        case .failed: String(localized: "\(name) didn’t finish")
        }
    }

    // MARK: If

    @ViewBuilder private var ifSections: some View {
        Section {
            Picker("If", selection: $subject) {
                Text("A Blank or Shortcut Result").tag(Subject.blank)
                Text("The Day").tag(Subject.day)
                Text("The Time").tag(Subject.time)
            }
            switch subject {
            case .blank:
                TextField("Name", text: $subjectLabel).accessibilityIdentifier("ifSubject")
                Picker("Test", selection: $test) {
                    Text("is").tag(Test.equals)
                    Text("is not").tag(Test.notEquals)
                    Text("contains").tag(Test.contains)
                    Text("is empty").tag(Test.empty)
                    Text("is not empty").tag(Test.notEmpty)
                }
                if test != .empty && test != .notEmpty {
                    TextField("Value", text: $value).accessibilityIdentifier("ifValue")
                }
            case .day:
                Picker("Test", selection: $test) {
                    Text("is").tag(Test.equals)
                    Text("is not").tag(Test.notEquals)
                }
                Picker("Which Day", selection: $value) {
                    Text("Weekend").tag("weekend")
                    Text("Weekdays").tag("weekday")
                    ForEach(Array(Calendar(identifier: .gregorian).weekdaySymbols.enumerated()), id: \.offset) { index, _ in
                        Text(Calendar.current.weekdaySymbols[index]).tag(["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"][index])
                    }
                }
            case .time:
                Picker("Test", selection: $test) {
                    Text("is before").tag(Test.before)
                    Text("is after").tag(Test.after)
                }
                DatePicker("Time of Day", selection: $clock, displayedComponents: .hourAndMinute)
            }
        } footer: {
            Text("The text between If and Otherwise is typed only when this is true.")
        }
        .onChange(of: subject) { old, new in
            // The blank's Value and The Day's choice share one field: each keeps its own, so neither leaks into the other.
            if old == .blank { blankValue = value }
            if old == .day { dayValue = value }
            if new == .time, test != .before, test != .after { test = .before }
            if new == .day {
                if test != .notEquals { test = .equals }
                value = Self.dayValues.contains(dayValue) ? dayValue : "weekend"
            }
            if new == .blank {
                if test == .before || test == .after { test = .equals }
                value = blankValue
            }
        }
    }

    // MARK: Lookup table

    @ViewBuilder private var lookupSections: some View {
        Section("Pick By") {
            TextField("Name", text: $pickBy).accessibilityIdentifier("lookupSubject")
        }
        Section {
            ForEach($rows) { $row in
                HStack {
                    TextField("When \(pickBy.isEmpty ? String(localized: "Name") : pickBy) Is", text: $row.key)
                    Image(systemName: "arrow.right").foregroundStyle(.secondary)
                    TextField("Value", text: $row.value)
                }
            }
            .onDelete { rows.remove(atOffsets: $0) }
            Button("Add Row") { rows.append(Row(key: "", value: "")) }
                .accessibilityIdentifier("lookupAddRow")
            HStack {
                Text("Anything Else").foregroundStyle(.secondary)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                TextField("Value", text: $fallback)
            }
        } footer: {
            if !pickBy.isEmpty { Text("\(pickBy) offers these as its choices.") }
        }
        .onAppear { if rows.isEmpty { rows = [Row(key: "", value: "")] } }
    }
}
