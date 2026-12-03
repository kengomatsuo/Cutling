//
//  SuggestedBlanksViews.swift
//  Cutling
//
//  The editor's chips: Suggested Blanks under the text, and the words a cutling is about (Suggest for Words).
//  Full account: docs/research/ondevice-ml/README.md, card ASG121
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI

/// Chips in lines, wrapping at the width offered. With `stretchLast`, the last subview (a token field's text field, as in
/// Mail's To line) takes the rest of its line, so the whole line past the tokens is the field.
struct WrapLayout: Layout {
    var spacing: CGFloat = 6
    var stretchLast = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        place(subviews, in: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let placed = place(subviews, in: bounds.width)
        for (index, frame) in placed.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), anchor: .topLeading,
                                  proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }

    private func place(_ subviews: Subviews, in width: CGFloat) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for (index, subview) in subviews.enumerated() {
            var size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width + 0.5 { x = 0; y += lineHeight + spacing; lineHeight = 0 }
            if stretchLast, index == subviews.count - 1, width.isFinite { size.width = max(size.width, width - x) }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (frames, CGSize(width: widest, height: y + lineHeight))
    }
}

/// "Suggested Blanks": the values found in the text, each a chip that makes the blank; the ✕ hides the strip for this cutling.
/// `inline` is the Mac's single line under the text; the iPhone's has its title above.
struct SuggestedBlanksStrip: View {
    let chips: [BlankChip]
    var inline = false
    let pick: (BlankChip) -> Void
    let hide: () -> Void

    private var fontSize: CGFloat { inline ? 12 : 15 }

    var body: some View {
        if inline {
            HStack(alignment: .top, spacing: 8) {
                title
                chipFlow
                Spacer(minLength: 0)
                hideButton
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack { title; Spacer(minLength: 0); hideButton }
                chipFlow
            }
        }
    }

    private var title: some View {
        Text("Suggested Blanks").font(inline ? .system(size: 12) : .caption).foregroundStyle(.secondary)
            .frame(height: inline ? 22 : nil)
    }

    private var chipFlow: some View {
        WrapLayout {
            ForEach(chips) { chip in
                Button { pick(chip) } label: {
                    HStack(spacing: 4) {
                        Image(systemName: chip.kind.icon).font(.system(size: fontSize - 3))
                        Text(verbatim: chip.text).font(.system(size: fontSize)).lineLimit(1)
                    }
                    .padding(.horizontal, inline ? 8 : 10).frame(height: inline ? 22 : 30)
                    .background(.quaternary, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("\(chip.kind.title): \(chip.text)"))
            }
        }
    }

    private var hideButton: some View {
        Button(action: hide) {
            Image(systemName: "xmark").font(.system(size: inline ? 9 : 11, weight: .bold)).foregroundStyle(.secondary)
                .frame(width: inline ? 18 : 22, height: inline ? 18 : 22)
                .background(.quaternary, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Hide Suggested Blanks"))
    }
}

/// Keywords Apple's model wrote, in a row under the cutling's own: Apple Intelligence's mark in its colours at the left,
/// as Reminders marks its suggestions, then "Finding keywords…" with a band of its colours crossing it while the model
/// works (the mark breathes meanwhile), then the suggestions, each added with its ⊕ as Reminders adds one.
extension EnvironmentValues {
    /// How the keyword rows animate their changes; previews slow it down to show the motion in stills.
    @Entry var keywordsAnimation: Animation = .snappy(duration: 0.25)
}

/// Apple Intelligence's row above its suggestions, as Reminders heads its own: the mark in its colours, which stays, and
/// beside it "Finding keywords…" with a band of its colours crossing it while the model works (the mark breathes), which
/// blurs into "Suggested" once the words have come.
struct SuggestionsHeader: View {
    @Environment(\.keywordsAnimation) private var motion
    let pending: Bool
    var compact = false

    var body: some View {
        HStack(spacing: 10) {
            mark(size: compact ? 16 : 20)
                .modifier(Working(active: pending))
            ZStack(alignment: .leading) {
                if pending {
                    Text("Finding keywords…")
                        .loadingShine(colors: Color.appleIntelligence)
                        .foregroundStyle(.tertiary)
                        .transition(.blurReplace)
                } else {
                    Text("Suggested")
                        .foregroundStyle(.secondary)
                        .transition(.blurReplace)
                }
            }
            .font(.system(size: compact ? 12 : 15))
        }
        .animation(motion, value: pending)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(pending ? "Finding keywords…" : "Suggested") + Text(verbatim: ", Apple Intelligence"))
        .alignmentGuide(.listRowSeparatorLeading) { d in d[.leading] }
    }

    /// The mark breathes while the model works (SF Symbols' breathe, iOS 18; a pulse on iOS 17).
    private struct Working: ViewModifier {
        let active: Bool
        func body(content: Content) -> some View {
            if #available(iOS 18, macOS 15, *) { content.symbolEffect(.breathe, isActive: active) }
            else { content.symbolEffect(.pulse, isActive: active) }
        }
    }

    /// Apple Intelligence's mark filled with its colours: SF Symbols draws `apple.intelligence` in one colour only.
    private func mark(size: CGFloat) -> some View {
        Image(systemName: "apple.intelligence")
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(AngularGradient(colors: Color.appleIntelligence + [Color.appleIntelligence[0]], center: .center))
    }
}

/// The keywords Apple's model suggests, each added with its ⊕ as Reminders adds a suggestion, removed from its menu.
/// Each pill is filled with the card's own colour, so a pill sliding to its new place covers what it passes.
struct SuggestionPills: View {
    @Environment(\.keywordsAnimation) private var motion
    let words: [String]
    var compact = false
    let keep: (String) -> Void
    let dismiss: (String) -> Void

    var body: some View {
        WrapLayout {
            // What leaves fades out first (`leave`); only then do the rest slide to their new places, so a pill never
            // moves into one still fading.
            ForEach(words, id: \.self) { word in
                Button { keep(word) } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle").foregroundStyle(.tint)
                        Text(verbatim: word)
                    }
                    .font(.system(size: compact ? 12 : 15))
                    .padding(.horizontal, compact ? 8 : 10).frame(height: compact ? 22 : 28)
                    .background(Capsule().fill(Self.cardFill))
                    .overlay(Capsule().strokeBorder(.tertiary, lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAction(named: Text("Remove \(word)")) { dismiss(word) }
                .contextMenu { Button(role: .destructive) { dismiss(word) } label: { Text("Remove \(word)") } }
                .transition(.asymmetric(insertion: .opacity.animation(motion.delay(Self.leave)),
                                        removal: .opacity.animation(.easeOut(duration: Self.leave))))
            }
        }
        .animation(motion.delay(Self.leave), value: words)
    }

    /// How long a leaving pill takes to fade out, and so how long the rest wait.
    static let leave: Double = 0.1
    #if os(iOS)
    private static let cardFill = Color(.secondarySystemGroupedBackground)
    #else
    private static let cardFill = Color(nsColor: .controlBackgroundColor)
    #endif
}

/// A height a list row takes on frame by frame. A list sizes its row once for the new content and snaps to it, so
/// fewer or more wrapped lines would jump the card; through `animatableData` each frame of the animation lays the row out
/// again at the height in between, and the card grows or shrinks with the pills.
private struct SteppedHeight: ViewModifier, Animatable {
    var height: CGFloat?
    var animatableData: CGFloat {
        get { height ?? 0 }
        set { height = newValue }
    }
    func body(content: Content) -> some View {
        content.frame(height: height, alignment: .top)
    }
}

/// Apple Intelligence's header and its suggestions as one row: the header stays where it is while the pills fade in
/// beneath it, and the row's height follows its content frame by frame (`SteppedHeight`), in a list or a card.
struct SuggestedWordChips: View {
    @Environment(\.keywordsAnimation) private var motion
    @Environment(\.defaultMinListRowHeight) private var rowMinimum
    @State private var height: CGFloat?
    let words: [String]
    let pending: Bool
    var compact = false
    /// In a list (`WordChips.suggestionsInsets`): the list's 52 pt minimum row is taller than the waiting header, which
    /// sits centred in it, and rises to the row's top edge as the card grows for the pills.
    var inList = false
    let keep: (String) -> Void
    let dismiss: (String) -> Void

    var body: some View {
        if pending || !words.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SuggestionsHeader(pending: pending && words.isEmpty, compact: compact)
                if !words.isEmpty {
                    SuggestionPills(words: words, compact: compact, keep: keep, dismiss: dismiss)
                        // They fade in once the row has grown most of the way, so no line shows past the card's edge.
                        .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.2).delay(0.15)), removal: .opacity))
                }
            }
            .animation(motion, value: words)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { new in
                // Fewer lines: the card closes once the leaving pills have faded, so none is cut off on its way out.
                if let old = height { withAnimation(new < old ? motion.delay(SuggestionPills.leave) : motion) { height = new } }
                else { height = new }
            }
            .modifier(SteppedHeight(height: height))
            .frame(maxWidth: .infinity, minHeight: inList ? rowMinimum - 15.5 : nil, alignment: words.isEmpty ? .leading : .topLeading)
            .alignmentGuide(.listRowSeparatorLeading) { d in d[.leading] }
        }
    }
}

/// The cutling's words as removable chips and an "Add Keyword" field.
struct WordChips: View {
    /// In a list, a row of 28 pt pills takes 9 pt above and below (`listRowPadding`, inside the row's tap area) and the
    /// list's 20 pt sides: 46 pt, which the list raises to its 52 pt row minimum like the text field rows beside it
    /// (measured in an inset grouped list on iOS 27.2).
    static let listRowPadding: CGFloat = 9
    static let rowInsets = EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
    /// Apple Intelligence's row: the mark's box holds about 4.6 pt above its ink, so 6.5 pt here shows the same 9 pt edge
    /// above the mark as below the last line of pills (measured 9.0 and 8.9 pt).
    static let suggestionsInsets = EdgeInsets(top: 6.5, leading: 20, bottom: 9, trailing: 20)

    let words: [String]
    var compact = false
    /// The row's own space above and below, inside its tap area: a list row's insets lie outside the view and take no tap.
    var rowPadding: CGFloat = 0
    /// The cutling holds as many keywords as it may: what is typed stays in the field instead of vanishing, and the
    /// screen says why.
    var isFull = false
    let add: (String) -> Void
    let remove: (String) -> Void
    @State private var draft = ""
    /// The pill a tap selected: Delete removes it, as in Mail's To field.
    @State private var selected: String?
    /// Bumped by a pill tap: the field takes the keyboard, so its Delete key is there to remove the pill, as in Mail.
    @State private var focusRequest = 0

    var body: some View {
        WrapLayout(stretchLast: true) {
            ForEach(words, id: \.self) { word in pill(word) }
            field
        }
        .padding(.vertical, rowPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        // As in Mail's To line, a tap anywhere in the row that is not a pill puts the cursor in the field.
        .contentShape(Rectangle())
        .onTapGesture { selected = nil; focusRequest += 1 }
        // As Mail's To field (filmed on iOS 27.2.1 at 30 fps): a removed pill is gone and the rest have reflowed in the
        // next frame, with no fade or slide, whatever animation the change arrives in.
        .animation(nil, value: words)
        .animation(.snappy(duration: 0.15), value: selected)
        // The list's separator starts at the row's edge, where the pills start, not at the first pill's word.
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }

    /// Mail's recipient pill (iOS 27.2, measured): the app's tint on a light neutral fill, about 28 pt tall, no ×; a tap
    /// selects it (tint fill, white text) and Delete removes it.
    private func pill(_ word: String) -> some View {
        let isSelected = selected == word
        return Text(verbatim: word)
            .font(.system(size: compact ? 12 : 15))
            .lineLimit(1)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.tint))
            .padding(.horizontal, compact ? 8 : 10)
            .frame(height: compact ? 22 : 28)
            .background(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Self.pillFill), in: Capsule())
            .contentShape(Capsule())
            .onTapGesture {
                selected = isSelected ? nil : word
                if !isSelected { focusRequest += 1 }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: word))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(named: Text("Remove \(word)")) { remove(word) }
    }

    private static var pillFill: Color {
        #if os(iOS)
        Color(uiColor: .systemGray6)
        #else
        Color(nsColor: .quaternaryLabelColor)
        #endif
    }

    @ViewBuilder private var field: some View {
        #if os(iOS)
        KeywordTextField(text: $draft, placeholder: String(localized: "Add Keyword"), compact: compact,
                         focusRequest: focusRequest, onSubmit: commit, onDeleteWhenEmpty: deleteBackward)
            .frame(minWidth: compact ? 90 : 120, maxWidth: .infinity, minHeight: compact ? 22 : 28, maxHeight: compact ? 22 : 28)
            .onChange(of: draft) { _, now in
                if !now.isEmpty { selected = nil }
                // A comma ends a keyword as Return does.
                guard !isFull, let last = now.lastIndex(where: { ",;、，；".contains($0) }) else { return }
                CutlingWords.keywords(in: String(now[...last])).forEach(add)
                draft = String(now[now.index(after: last)...])
            }
        #else
        TextField("Add Keyword", text: $draft)
            .accessibilityIdentifier("addKeywordField")
            .textFieldStyle(.plain)
            .font(.system(size: compact ? 12 : 15))
            .frame(minWidth: compact ? 90 : 120, maxWidth: .infinity, minHeight: compact ? 22 : 28, maxHeight: compact ? 22 : 28)
            .onSubmit { commit() }
            .onKeyPress(.delete) { draft.isEmpty ? (deleteBackward(), KeyPress.Result.handled).1 : .ignored }
            .onChange(of: draft) { _, now in
                guard !isFull, let last = now.lastIndex(where: { ",;、，；".contains($0) }) else { return }
                CutlingWords.keywords(in: String(now[...last])).forEach(add)
                draft = String(now[now.index(after: last)...])
            }
        #endif
    }

    /// Delete in the empty field: removes the selected pill, else selects the last one first, as Mail does.
    private func deleteBackward() {
        if let word = selected { remove(word); selected = nil }
        else { selected = words.last }
    }

    private func commit() {
        guard !isFull else { return }
        CutlingWords.keywords(in: draft).forEach(add)
        draft = ""
    }
}

#if os(iOS)
/// The keyword field: UIKit's text field, which tells Delete in an empty field (SwiftUI's does not), so the field can
/// select and remove pills as Mail's To field does.
private struct KeywordTextField: UIViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let compact: Bool
    let focusRequest: Int
    let onSubmit: () -> Void
    let onDeleteWhenEmpty: () -> Void

    final class Field: UITextField {
        var onDeleteWhenEmpty: () -> Void = {}
        override func deleteBackward() {
            if text?.isEmpty ?? true { onDeleteWhenEmpty() }
            super.deleteBackward()
        }
    }

    func makeUIView(context: Context) -> Field {
        let field = Field()
        field.placeholder = placeholder
        field.font = .systemFont(ofSize: compact ? 12 : 15)
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.returnKeyType = .done
        field.accessibilityIdentifier = "addKeywordField"
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateUIView(_ field: Field, context: Context) {
        if field.text != text { field.text = text }
        field.onDeleteWhenEmpty = onDeleteWhenEmpty
        context.coordinator.parent = self
        if context.coordinator.focusRequest != focusRequest {
            context.coordinator.focusRequest = focusRequest
            if !field.isFirstResponder { DispatchQueue.main.async { field.becomeFirstResponder() } }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: KeywordTextField
        var focusRequest: Int
        init(parent: KeywordTextField) { self.parent = parent; focusRequest = parent.focusRequest }
        @objc func changed(_ field: UITextField) { parent.text = field.text ?? "" }
        func textFieldShouldReturn(_ field: UITextField) -> Bool { parent.onSubmit(); return false }
    }
}
#endif

#if os(iOS) && DEBUG
/// Preview only: the suggestions arrive 1.85 s in, at real speed, so a still at 2 s catches the card mid-growth.
private struct SuggestionArrival: View {
    @State private var done = false
    var body: some View {
        List {
            Section {
                WordChips(words: ["iban", "rekening"], rowPadding: WordChips.listRowPadding, add: { _ in }, remove: { _ in }).listRowInsets(WordChips.rowInsets)
                SuggestedWordChips(words: done ? ["bank", "transfer", "account number", "iban code", "swift", "rekening bca", "salary", "payment details"] : [],
                                   pending: !done, inList: true, keep: { _ in }, dismiss: { _ in })
                    .listRowInsets(WordChips.suggestionsInsets)
            } header: { Text("Keywords") } footer: { Text("Type one of these and this cutling comes first.") }
        }
        .animation(.snappy(duration: 0.3), value: done)
        .task { try? await Task.sleep(for: .milliseconds(1800)); done = true }
    }
}

#Preview("Keywords and suggestions") { SuggestionArrival() }

/// The Keywords card playing its whole motion once: suggestions arrive at 2 s, three are taken at 4 s (three lines to
/// two), they come back at 6 s, and a kept keyword is removed at 8 s. The app shows it on launch with `-KEYWORDS_DEMO`,
/// to film every frame on a simulator.
struct KeywordsDemo: View {
    @State private var kept = ["iban", "rekening", "bank transfer", "account", "salary slip", "payment"]
    private static let all = ["bank", "transfer", "account number", "iban code", "swift", "rekening bca", "salary", "payment details"]
    @State private var pending = true
    @State private var words: [String] = []
    var body: some View {
        List {
            Section {
                WordChips(words: kept, rowPadding: WordChips.listRowPadding, add: { _ in }, remove: { _ in }).listRowInsets(WordChips.rowInsets)
                SuggestedWordChips(words: words, pending: pending, inList: true, keep: { _ in }, dismiss: { _ in })
                    .listRowInsets(WordChips.suggestionsInsets)
            } header: { Text("Keywords") } footer: { Text("Type one of these and this cutling comes first.") }
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy(duration: 0.3)) { pending = false; words = Self.all }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy(duration: 0.3)) { words.removeAll { ["account number", "iban code", "rekening bca"].contains($0) } }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy(duration: 0.3)) { words = Self.all }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy(duration: 0.3)) { kept.removeAll { $0 == "rekening" } }
        }
    }
}

private struct SuggestionShrink: View {
    @State private var words = ["bank", "transfer", "account number", "iban code", "swift", "rekening bca", "salary", "payment details"]
    var body: some View {
        List {
            Section {
                WordChips(words: ["iban", "rekening"], rowPadding: WordChips.listRowPadding, add: { _ in }, remove: { _ in }).listRowInsets(WordChips.rowInsets)
                SuggestedWordChips(words: words, pending: false, inList: true, keep: { _ in }, dismiss: { _ in })
                    .listRowInsets(WordChips.suggestionsInsets)
            } header: { Text("Keywords") } footer: { Text("Type one of these and this cutling comes first.") }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(1850))
            withAnimation(.snappy(duration: 0.3)) { words.removeAll { ["account number", "iban code", "rekening bca"].contains($0) } }
        }
    }
}

#Preview("Shrink") { SuggestionShrink() }
#endif
