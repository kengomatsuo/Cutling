//
//  FillInForm.swift
//  Cutling
//
//  The blanks of a cutling, asked before it is copied (iPhone and Mac app)
//  or pasted (Mac picker). One field per blank, saved values one tap away,
//  and the finished text shown as it will paste.
//  Full account: docs/fill-ins.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct FillInForm: View {
    let cutling: Cutling
    /// "Copy" in the app, "Paste" in the Mac picker when it pastes directly.
    let actionTitle: LocalizedStringKey
    /// Values already in the fields when the form opens, by `Field.key`.
    var initialValues: [String: String] = [:]
    /// Values found in what was shared, offered as chips first, filled or not: a screenshot's values are listed here, never filled.
    var offered: [FillInCandidate] = []
    /// Runs a shortcut and answers with its result: the app passes ShortcutRunner's; the Action sheet, which cannot run one,
    /// passes none and types a Shortcut result's fresh latest value instead.
    var runShortcut: (@MainActor (_ name: String, _ input: String?) async -> ShortcutRun)? = nil
    let onDone: (_ values: [String: String]) -> Void
    let onCancel: () -> Void

    @State private var values: [String: String] = [:]
    /// Blanks whose value came from a suggestion (the clock's dates, values Fill a Cutling shared): never remembered as recent values.
    @State private var suggested: Set<String> = []
    @FocusState private var focused: String?
    /// The Shortcut result running now, the runs made (by field and input), and how the ones that gave nothing ended.
    @State private var running: String?
    @State private var tried: Set<String> = []
    @State private var failed: [String: ShortcutRun] = [:]
    /// Copy was given while a shortcut ran: copy when it answers.
    @State private var finishWhenRun = false

    /// The blanks asked for: with Ifs, only those of the arms the values choose.
    private var fields: [Placeholders.Field] { cutling.placeholders?.liveFields(values) ?? [] }

    private var preview: String {
        cutling.filled(.now(values: values, clipboard: nil)).cutling.plainValue
    }

    var body: some View {
        #if os(iOS)
        NavigationStack {
            Form {
                ForEach(fields, id: \.key) { field in
                    Section(field.label) { fieldEditor(field) }
                }
                Section {
                    // Primary colour: grey preview text failed Apple's contrast audit on this sheet as on the Mac's.
                    Text(preview)
                        .foregroundStyle(.primary)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("fillInPreview")
                }
            }
            .navigationTitle(cutling.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(actionTitle, action: finish)
                        .accessibilityIdentifier("fillInDone")
                }
            }
        }
        .onAppear(perform: start)
        #else
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: cutling.icon).symbolRenderingMode(.hierarchical)
                    .foregroundStyle(cutling.tintColor)
                Text(cutling.name)
                    .font(.headline)
                    .lineLimit(1)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(fields, id: \.key) { field in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(field.label)
                                .font(.subheadline.weight(.medium))
                            fieldEditor(field)
                        }
                    }
                    // The text as it will be pasted, in the primary colour: grey on the grey box failed Apple's contrast audit.
                    Text(preview)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 6))
                        .accessibilityIdentifier("fillInPreview")
                }
            }
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button(actionTitle, action: finish)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("fillInDone")
            }
        }
        .padding(12)
        .onAppear(perform: start)
        #endif
    }

    /// Above and below a choice's capsule, inside its tap: (44 - 28) / 2 on iPhone and iPad.
    private static let choiceTapPadding: CGFloat = 8

    @ViewBuilder
    private func fieldEditor(_ field: Placeholders.Field) -> some View {
        let binding = Binding(get: { values[field.key] ?? "" }, set: { values[field.key] = $0; suggested.remove(field.key) })
        TextField(field.label, text: binding)
            .focused($focused, equals: field.key)
            .onSubmit { advance(from: field) }
            #if os(macOS)
            .textFieldStyle(.roundedBorder)
            #endif
            .accessibilityIdentifier("fillInField")
        if field.shortcut != nil { shortcutStatus(field) }
        let marks = suggestionMarks(for: field)
        let choices = Array(marks.keys.sorted { marks[$0]!.order < marks[$1]!.order }) + FillInMemory.choices(for: field).filter { marks[$0] == nil }
        if !choices.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(choices, id: \.self) { choice in
                        Button {
                            values[field.key] = choice
                            if marks[choice] != nil { suggested.insert(field.key) } else { suggested.remove(field.key) }
                            advance(from: field)
                        } label: {
                            let chosen = values[field.key] == choice
                            HStack(spacing: 4) {
                                if let mark = marks[choice]?.symbol { Image(systemName: mark).font(.footnote) }
                                Text(choice).lineLimit(1)
                            }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                // Black on Cutling's green reads at about 8:1; white on it fell short of 4.5:1 in Apple's audit.
                                .foregroundStyle(chosen ? AnyShapeStyle(Color.black) : AnyShapeStyle(.primary))
                                .background(chosen ? AnyShapeStyle(.brandGreen) : AnyShapeStyle(.quaternary), in: Capsule())
                                // The capsule is drawn about 28 pt tall; the tap takes the row's full 44 pt and the gaps
                                // between capsules, so a thumb that lands just off one still picks it.
                                .padding(.vertical, Self.choiceTapPadding)
                                .padding(.horizontal, 3)
                                .contentShape(Rectangle())
                                .accessibilityAddTraits(chosen ? .isSelected : [])
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            #if os(iOS)
            // The row's own insets now sit inside the taps, so the row keeps its height and the first capsule its place.
            .listRowInsets(EdgeInsets(top: 0, leading: 17, bottom: 0, trailing: 17))
            #else
            .padding(.vertical, -Self.choiceTapPadding)
            .padding(.horizontal, -3)
            #endif
        }
    }

    /// Suggestions in front of the recent values: the clock's dates for a Date blank, then what Fill a Cutling shared in the last 10 minutes.
    /// The value maps to its mark and its place in the row.
    private func suggestionMarks(for field: Placeholders.Field) -> [String: (symbol: String, order: Int)] {
        if field.shortcut != nil {
            // A Shortcut result's latest value, offered with the Shortcuts mark; never put in for the person once it is old.
            guard let entry = ShortcutResults.latest(for: field, values: values), entry.value != values[field.key] else { return [:] }
            return [entry.value: ("square.stack.3d.up", 0)]
        }
        guard field.options.count < 2, let kind = field.valueKind else { return [:] }
        var out: [String: (symbol: String, order: Int)] = [:]
        #if canImport(UIKit)
        for entry in FillInShared.read() ?? [] where entry.kind == kind { out[entry.value] = (entry.picture == true ? "viewfinder" : "square.and.arrow.up", out.count) }
        #endif
        for candidate in offered where candidate.kind == kind && out[candidate.value] == nil {
            out[candidate.value] = (candidate.route == .picture ? "viewfinder" : "text.alignleft", out.count)
        }
        if kind == .date, FillInShared.suggestDates {
            for row in FillInSuggestions.clockDates(now: FillInClock.now, locale: .autoupdatingCurrent, timeZone: .autoupdatingCurrent) where out[row.value] == nil {
                out[row.value] = ("calendar", out.count)
            }
        }
        return out
    }

    private func start() {
        values.merge(initialValues) { current, _ in current }
        // Values handed in by Fill a Cutling were found, not typed.
        suggested.formUnion(initialValues.keys)
        // A choice field starts on its first option, so Return alone takes it.
        for field in fields where values[field.key] == nil {
            if field.options.count > 1 { values[field.key] = field.options[0] }
        }
        if runShortcut == nil {
            // A sheet that cannot run a shortcut types its latest value while it is fresh.
            for (key, value) in ShortcutResults.fresh(fields, values: values) where values[key] == nil {
                values[key] = value
                suggested.insert(key)
            }
        } else {
            // A cutling whose only blanks are Shortcut results is copied as soon as they answer: the tap was its Copy.
            finishWhenRun = !fields.isEmpty && fields.allSatisfy { $0.shortcut != nil }
        }
        DispatchQueue.main.async { focused = fields.first { $0.shortcut == nil }?.key ?? fields.first?.key }
        runNextShortcut()
    }

    private func advance(from field: Placeholders.Field) {
        runNextShortcut()
        guard let index = fields.firstIndex(of: field) else { return }
        if index + 1 < fields.count {
            focused = fields[index + 1].key
        } else {
            finish()
        }
    }

    /// Runs the next Shortcut result that has its input and no value, one at a time; copies afterwards when Copy waits.
    private func runNextShortcut() {
        guard let runShortcut, running == nil else { return }
        // A result put in for one input goes when its input changes, and runs again for the new one.
        for field in fields where field.shortcut != nil && suggested.contains(field.key) && !(values[field.key] ?? "").isEmpty
            && !tried.contains(field.key + "\u{1F}" + (ShortcutResults.input(of: field, values: values) ?? "")) {
            values[field.key] = nil
            suggested.remove(field.key)
        }
        let ready = fields.first { field in
            guard let ref = field.shortcut, (values[field.key] ?? "").isEmpty else { return false }
            let input = ShortcutResults.input(of: field, values: values)
            if ref.input != nil, input?.isEmpty != false { return false }
            return !tried.contains(field.key + "\u{1F}" + (input ?? ""))
        }
        guard let field = ready, let ref = field.shortcut else {
            if finishWhenRun { finishWhenRun = false; if !fields.contains(where: { (values[$0.key] ?? "").isEmpty && $0.options.isEmpty }) { finish() } }
            return
        }
        let input = ShortcutResults.input(of: field, values: values)
        tried.insert(field.key + "\u{1F}" + (input ?? ""))
        running = field.key
        failed[field.key] = nil
        Task { @MainActor in
            let outcome = await runShortcut(ref.name, input)
            running = nil
            if case .value(let value) = outcome {
                if (values[field.key] ?? "").isEmpty { values[field.key] = value; suggested.insert(field.key) }
            } else {
                failed[field.key] = outcome
                finishWhenRun = false
            }
            runNextShortcut()
        }
    }

    /// Under a Shortcut result's field: running, or why it gave nothing, with Run Again.
    @ViewBuilder
    private func shortcutStatus(_ field: Placeholders.Field) -> some View {
        if running == field.key, let name = field.shortcut?.name {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Running \(name)…").font(.footnote).foregroundStyle(.secondary)
            }
        } else if let outcome = failed[field.key], let name = field.shortcut?.name {
            HStack(spacing: 6) {
                Text(Self.problem(outcome, name)).font(.footnote).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if runShortcut != nil, outcome != .missing {
                    Button("Run Again") {
                        tried = tried.filter { !$0.hasPrefix(field.key + "\u{1F}") }
                        runNextShortcut()
                    }
                    .font(.footnote)
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private static func problem(_ outcome: ShortcutRun, _ name: String) -> String {
        switch outcome {
        case .timedOut: String(localized: "No answer from Shortcuts")
        case .cancelled: String(localized: "Stopped in Shortcuts")
        case .nothing: String(localized: "\(name) returned nothing")
        case .missing: ShortcutRun.missingText(name)
        #if os(macOS)
        case .notAllowed: String(localized: "Needs permission to run shortcuts")
        #else
        case .notAllowed: String(localized: "No answer from Shortcuts")
        #endif
        case .failed, .value: String(localized: "\(name) didn’t finish")
        }
    }

    private func finish() {
        guard running == nil else { finishWhenRun = true; return }
        // An empty blank takes its default.
        var out = values
        for field in fields where (out[field.key] ?? "").isEmpty {
            out[field.key] = field.options.first ?? ""
        }
        FillInMemory.remember(out.filter { !suggested.contains($0.key) })
        onDone(out)
    }
}

extension CutlingPasteboard {
    /// Copies a cutling with its stamps dated, its blanks filled from `values`
    /// (nil leaves them as written) and the clipboard read in when it asks for it.
    @MainActor
    static func copyFilled(_ cutling: Cutling, values: [String: String]? = nil, plainOnly: Bool = false) {
        var clipboard: String?
        if cutling.placeholders?.usesClipboard == true {
            #if canImport(UIKit)
            clipboard = UIPasteboard.general.string
            #elseif canImport(AppKit)
            clipboard = NSPasteboard.general.string(forType: .string)
            #endif
        }
        copy(cutling.filled(.now(values: values, clipboard: clipboard ?? "")).cutling, plainOnly: plainOnly)
        FillInCounters.advance(after: cutling)
    }
}
