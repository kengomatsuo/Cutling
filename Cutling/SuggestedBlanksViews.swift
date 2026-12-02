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

/// Chips in lines, wrapping at the width offered.
struct WrapLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let placed = place(subviews, in: proposal.width ?? .infinity)
        return CGSize(width: placed.size.width, height: placed.size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, origin) in place(subviews, in: bounds.width).origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), anchor: .topLeading, proposal: .unspecified)
        }
    }

    private func place(_ subviews: Subviews, in width: CGFloat) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width + 0.5 { x = 0; y += lineHeight + spacing; lineHeight = 0 }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (origins, CGSize(width: widest, height: y + lineHeight))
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

/// Keywords Apple's model wrote, offered under its mark: a tap keeps one (it becomes the cutling's), × dismisses it.
/// While the model is still reading the cutling, grey placeholder chips pulse in the system's pending state
/// (`invalidatableContent` under the `invalidated` redaction).
struct SuggestedWordChips: View {
    let words: [String]
    let pending: Bool
    var compact = false
    let keep: (String) -> Void
    let dismiss: (String) -> Void

    var body: some View {
        if pending || !words.isEmpty {
            suggestions
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                // "Finding keywords…" gives way to the words, and kept or dismissed words leave, in place.
                .animation(.snappy(duration: 0.25), value: words)
                .animation(.snappy(duration: 0.25), value: pending)
        }
    }

    private var suggestions: some View {
            VStack(alignment: .leading, spacing: 6) {
                // Says where the words come from, as Apple's guidance asks of generated content.
                HStack(spacing: 4) {
                    Image(systemName: "apple.intelligence")
                    Text("Suggested")
                }
                .font(.system(size: compact ? 12 : 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text("Suggested") + Text(verbatim: ", Apple Intelligence"))
                WrapLayout {
                    if pending && words.isEmpty {
                        // The chips Apple's model is still writing: grey shapes with a band of light sweeping over them.
                        // What the model is doing, in words, with a band of light crossing them, as Apple Intelligence
                        // shows while it works.
                        Text("Finding keywords…")
                            .font(.system(size: compact ? 12 : 15))
                            .foregroundStyle(.secondary)
                            .loadingShine()
                    } else {
                        ForEach(words, id: \.self) { word in
                            HStack(spacing: 4) {
                                Button { keep(word) } label: {
                                    HStack(spacing: 3) {
                                        Image(systemName: "plus").font(.system(size: compact ? 9 : 11, weight: .bold))
                                        Text(verbatim: word)
                                    }
                                }
                                .buttonStyle(.plain)
                                Button { dismiss(word) } label: {
                                    Image(systemName: "xmark").font(.system(size: compact ? 8 : 10, weight: .bold)).foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(Text("Remove \(word)"))
                            }
                            .font(.system(size: compact ? 12 : 15))
                            .padding(.horizontal, compact ? 8 : 10).frame(height: compact ? 22 : 30)
                            .overlay(Capsule().strokeBorder(.tertiary, lineWidth: 1))
                        }
                    }
                }
            }
        }
    }


/// The cutling's words as removable chips and an "Add Keyword" field.
struct WordChips: View {
    /// In a list, a row of 30 pt chips takes 8 pt above and below and the list's 20 pt sides, so it stands as tall as a
    /// text field row beside it (46 pt, measured in an inset grouped list on iOS 27.2).
    static let rowInsets = EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20)

    let words: [String]
    var compact = false
    let add: (String) -> Void
    let remove: (String) -> Void
    @State private var draft = ""

    var body: some View {
        WrapLayout {
            ForEach(words, id: \.self) { word in
                HStack(spacing: 4) {
                    Text(verbatim: word).font(.system(size: compact ? 12 : 15)).lineLimit(1)
                    Button { remove(word) } label: {
                        Image(systemName: "xmark").font(.system(size: compact ? 8 : 10, weight: .bold)).foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove \(word)"))
                }
                .padding(.horizontal, compact ? 8 : 10).frame(height: compact ? 22 : 30)
                .background(compact ? AnyShapeStyle(Color.accentColor.opacity(0.18)) : AnyShapeStyle(.quaternary), in: Capsule())
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
            TextField("Add Keyword", text: $draft)
                .accessibilityIdentifier("addKeywordField")
                .textFieldStyle(.plain)
                .font(.system(size: compact ? 12 : 15))
                .frame(width: compact ? 90 : 120, height: compact ? 22 : 30)
                .onSubmit { commit() }
                // A comma ends a word as Return does.
                .onChange(of: draft) { _, now in
                    guard let last = now.lastIndex(where: { ",;、，；".contains($0) }) else { return }
                    CutlingWords.keywords(in: String(now[...last])).forEach(add)
                    draft = String(now[now.index(after: last)...])
                }
                #if os(iOS)
                .submitLabel(.done)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                #endif
        }
        // A token comes and goes in place, and the row grows or shrinks with it, as Mail's To field does.
        .animation(.snappy(duration: 0.25), value: words)
        // The list's separator starts at the row's edge, where the tokens start, not at the first token's word.
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }

    private func commit() {
        CutlingWords.keywords(in: draft).forEach(add)
        draft = ""
    }
}

#if os(iOS) && DEBUG
#Preview("Suggested keywords") {
    List {
        Section {
            WordChips(words: ["iban", "rekening", "bca", "transfer", "account", "bank account", "norek", "salary", "invoice", "payment", "bill", "kontrak", "gaji", "sewa"], add: { _ in }, remove: { _ in }).listRowInsets(WordChips.rowInsets)
            SuggestedWordChips(words: [], pending: true, keep: { _ in }, dismiss: { _ in }).listRowInsets(WordChips.rowInsets)
        } header: { Text("Keywords") } footer: { Text("Type one of these and this cutling comes first.") }
        Section {
            WordChips(words: ["iban", "rekening"], add: { _ in }, remove: { _ in }).listRowInsets(WordChips.rowInsets)
            SuggestedWordChips(words: ["bank", "transfer", "account number"], pending: false, keep: { _ in }, dismiss: { _ in }).listRowInsets(WordChips.rowInsets)
        } header: { Text("Keywords") } footer: { Text("Type one of these and this cutling comes first.") }
    }
}
#endif
