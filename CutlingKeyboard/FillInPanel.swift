//
//  FillInPanel.swift
//  CutlingKeyboard
//
//  A cutling with blanks asks for them before anything is typed. The top bar shows the cutling's
//  sentence with the waiting blank in green; the grid offers Type with Your Keyboard, the blank's
//  choices, values used before and Paste; the return key moves to the next blank, then inserts.
//  Cutling draws no letter keys, so a value is typed on the person's own keyboard: either before
//  the cutling is tapped (the word before the cursor fills the first blank), or after Type with
//  Your Keyboard, coming back with the globe key. What the person typed into the app is removed
//  when the finished text goes in. Screens change at once and keys press with the keyboard's flat
//  highlight, as Apple's keyboard does (docs/research/fill-ins-press-feedback.md).
//  The rules (session, sentence trims, values offered) are FillInRules.swift, which the Messages app shares.
//  Full account: docs/fill-ins.md, flow: docs/fill-ins-flow.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
import UIKit

/// The top row during a fill-in: the sentence with its blanks, and a close button at its right end. The row opens for the fill-in and keeps its place until the keyboard hides.
struct FillInBar: View {
    let session: FillSession
    let keyHeight: CGFloat
    /// The keyboard's strings bundle (another language in store screenshots).
    let bundle: Bundle?
    let onCancel: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let green = Color(hex: 0x00be86)

    var body: some View {
        HStack(spacing: 6) {
            // The waiting blank always shows whole. When the sentence is too long, whole words drop
            // from the start (before the blank) and the end (after it) and an ellipsis marks each cut,
            // so nothing is cut mid-word or mid-blank.
            ViewThatFits(in: .horizontal) {
                ForEach(Array(trims.enumerated()), id: \.offset) { _, trim in
                    HStack(spacing: 0) {
                        sentence(trim.before)
                        if let field = session.field { blank(field) }
                        sentence(trim.after)
                    }
                    .lineLimit(1)
                    .fixedSize()
                }
            }
            .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass)))
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: keyHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(spokenSentence))

            // Lights, clicks and buzzes on touch-down like every other key, where a plain button gave nothing.
            Image(systemName: "xmark")
                .font(.system(size: KeyStyle.buttonIconSize(for: horizontalSizeClass), weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: keyHeight, height: keyHeight)
                .contentShape(Circle())
                .instantPress(cornerRadius: keyHeight / 2, sound: .modifier, action: onCancel)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Text("Cancel", bundle: bundle))
        }
    }

    /// Every way to show the sentence, from whole to shortest (FillInRules.swift).
    private var trims: [FillInSentence.Trim] { FillInSentence.trims(session) }

    /// Part of the sentence as one line of text: filled blanks read as their value, others as their name, underlined.
    private func sentence(_ parts: [FillInSentence.Piece]) -> Text {
        parts.reduce(Text(verbatim: "")) { text, part in
            switch part {
            case .word(let word): return text + Text(verbatim: word)
            case .ellipsis: return text + Text(verbatim: "…")
            case .field(let field):
                if let value = session.values[field.key] { return text + Text(verbatim: value) }
                return text + Text(verbatim: field.label).foregroundStyle(.secondary).underline()
            }
        }
    }

    private func blank(_ field: Placeholders.Field) -> some View {
        let active = field.key == session.field?.key
        let value = session.values[field.key]
        return Text(verbatim: value ?? field.label)
            .foregroundStyle(active ? green : (value != nil ? Color.primary : Color.secondary))
            .overlay(alignment: .bottom) {
                if active {
                    Capsule().fill(green).frame(height: 2).offset(y: 3)
                } else if value == nil {
                    Rectangle().fill(Color.secondary.opacity(0.5)).frame(height: 1).offset(y: 3)
                }
            }
    }

    private var spokenSentence: String { FillInSentence.spoken(session) }
}

/// The Look in Copied Text key's state for one fill-in.
enum LookKeyState { case hidden, available, nothing }

/// The grid during a fill-in. Its first key sends the person to their own keyboard to type the blank;
/// below it, the blank's choices, values used before and Paste. Same surface, radius and press as
/// Cutling's cards (`KeyStyle`, `KeyboardButtonStyle`).
struct FillInKeys: View {
    let session: FillSession
    let canPaste: Bool
    let bundle: Bundle?
    let keyHeight: CGFloat
    let keySpacing: CGFloat
    /// The room the keys have between the bar and the bottom row.
    var height: CGFloat = .infinity
    var look: LookKeyState = .hidden
    var looked: [FillInCandidate] = []
    var shared: [FillInSharedValues.Entry] = []
    let onYourKeyboard: () -> Void
    let onPick: (String) -> Void
    let onPaste: () -> Void
    var onLook: () -> Void = {}
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let green = Color(hex: 0x00be86)

    /// Full-width keys stacked above the values: Type with Your Keyboard, then Look in Copied Text or a Shortcut's latest value.
    /// The iPad lays them in one row.
    private var wideRows: Int {
        horizontalSizeClass == .regular ? 1 : 1 + (look != .hidden ? 1 : 0) + (isShortcut ? 1 : 0)
    }
    /// Value keys to a row: the iPad's keyboard is wide enough for four, where its one row of three held only two names and Paste.
    private var columns: Int { horizontalSizeClass == .regular ? 4 : 3 }

    /// A lone wide key stands 8 taller than a value key; two stacked take a value key's height, so a row of values still fits.
    private var wideKeyHeight: CGFloat { wideRows > 1 ? keyHeight : keyHeight + 8 }

    /// As many value keys as whole rows fit under the wide keys, three or four to a row, with Paste last: a fixed count of three
    /// with Look in Copied Text shown laid four rows into three rows' room, the bar over the first key and Paste over Delete.
    /// A row may run 5 pt into the gap above the bottom row, which is 11 tall.
    private var values: [FillInValueChoice] {
        let wide = CGFloat(wideRows) * (wideKeyHeight + keySpacing)
        // At least the one row Paste stands in, which is drawn whatever the count: with the keyboard at Apple's height the
        // count came to none, and the remembered names vanished from beside Paste.
        let rows = height.isFinite ? max(1, Int((height - wide + keySpacing + 5) / (keyHeight + keySpacing))) : 2
        let paste = canPaste && (session.field?.options.count ?? 0) <= 1
        let room = max(0, min(6, rows * columns) - (paste ? 1 : 0))
        return FillInValues.choices(for: session, room: room, looked: looked, shared: shared)
            .filter { !isShortcut || $0.text != latest?.value }
    }

    /// The waiting blank is a Shortcut result, which the keyboard cannot run: its latest value is offered on one key with its age.
    private var isShortcut: Bool { session.field?.shortcut != nil }
    private var latest: ShortcutResults.Entry? {
        session.field.flatMap { ShortcutResults.latest(for: $0, values: session.values) }
    }

    var body: some View {
        VStack(spacing: keySpacing) {
            // On the iPad the wide keys share one row: stacked, Type with Your Keyboard and Look in Copied Text took
            // about 213 pt of the 188 left under the prompt, and the Paste row ran under the bottom keys.
            if horizontalSizeClass == .regular {
                HStack(spacing: keySpacing) { wideKeys }
            } else {
                wideKeys
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: keySpacing), count: columns), spacing: keySpacing) {
                ForEach(values) { value in
                    key(value.text, mark: value.mark, chosen: value.chosen) { onPick(value.text) }
                }
                if canPaste, (session.field?.options.count ?? 0) <= 1 {
                    key("Paste", icon: "doc.on.clipboard", action: onPaste)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, KeyStyle.horizontalPadding(for: horizontalSizeClass))
    }

    @ViewBuilder private var wideKeys: some View {
        yourKeyboardKey
        if look != .hidden { lookKey }
        if isShortcut { latestKey }
    }

    /// Same height, surface, radius, weight and colour as Type with Your Keyboard; after a tap that found nothing it is not tappable.
    private var lookKey: some View {
        Button(action: onLook) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: KeyStyle.buttonIconSize(for: horizontalSizeClass), weight: .medium))
                Text(look == .nothing ? "Nothing Found in Copied Text" : "Look in Copied Text", bundle: bundle)
                    .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass), weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(look == .nothing ? Color.secondary : green)
            .frame(maxWidth: .infinity, minHeight: wideKeyHeight)
            .background(KeyStyle.keyColor, in: RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
        }
        .buttonStyle(KeyboardButtonStyle(cornerRadius: KeyStyle.cornerRadius))
        .disabled(look == .nothing)
        .accessibilityIdentifier("fillInLook")
    }

    /// A Shortcut result's latest value and its age on one full-width key, built as the Look key is; with no value yet it says so and
    /// cannot be tapped.
    private var latestKey: some View {
        let entry = latest
        let chosen = entry != nil && session.values[session.field?.key ?? ""] == entry?.value
        let input = session.field.flatMap { ShortcutResults.input(of: $0, values: session.values) }
        return Button { if let entry { onPick(entry.value) } } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: KeyStyle.buttonIconSize(for: horizontalSizeClass), weight: .medium))
                    .foregroundStyle(entry == nil ? Color.secondary : green)
                Group {
                    if let entry {
                        Text(verbatim: "\(entry.value) · \(ShortcutResults.age(of: entry))")
                    } else if let input, !input.isEmpty {
                        Text("No Value for \(input)", bundle: bundle)
                    } else {
                        Text("No Value Yet", bundle: bundle)
                    }
                }
                .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass), weight: .regular))
                .foregroundStyle(entry == nil ? Color.secondary : Color.primary)
                .lineLimit(1)
                if chosen { Image(systemName: "checkmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(green) }
            }
            .frame(maxWidth: .infinity, minHeight: wideKeyHeight)
            .padding(.horizontal, 8)
            .background(KeyStyle.keyColor, in: RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
        }
        .buttonStyle(KeyboardButtonStyle(cornerRadius: KeyStyle.cornerRadius))
        .disabled(entry == nil)
        .accessibilityLabel(entry.map { Text(verbatim: "\($0.value) · \(ShortcutResults.age(of: $0))") } ?? Text("No Value Yet", bundle: bundle))
        .accessibilityIdentifier("fillInLatest")
    }

    private var yourKeyboardKey: some View {
        Button(action: onYourKeyboard) {
            HStack(spacing: 8) {
                Image(systemName: "keyboard")
                    .font(.system(size: KeyStyle.buttonIconSize(for: horizontalSizeClass), weight: .medium))
                Text("Type with Your Keyboard", bundle: bundle)
                    .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass), weight: .semibold))
            }
            .foregroundStyle(green)
            .frame(maxWidth: .infinity, minHeight: wideKeyHeight)
            .background(KeyStyle.keyColor, in: RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
        }
        .buttonStyle(KeyboardButtonStyle(cornerRadius: KeyStyle.cornerRadius))
        .accessibilityIdentifier("fillInYourKeyboard")
    }

    private func key(_ text: String, icon: String? = nil, mark: String? = nil, chosen: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let mark {
                    Image(systemName: mark)
                        .font(.system(size: KeyStyle.iconSize(for: horizontalSizeClass), weight: .semibold))
                        .foregroundStyle(green)
                }
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: KeyStyle.iconSize(for: horizontalSizeClass) + 2))
                        .foregroundStyle(.secondary)
                }
                Text(verbatim: icon == nil ? text : String(localized: "Paste", bundle: bundle ?? .main))
                    .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass)))
                    .lineLimit(1)
                if chosen {
                    Image(systemName: "checkmark")
                        .font(.system(size: KeyStyle.iconSize(for: horizontalSizeClass), weight: .semibold))
                        .foregroundStyle(green)
                }
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: keyHeight)
            .background(KeyStyle.keyColor, in: RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
        }
        .buttonStyle(KeyboardButtonStyle(cornerRadius: KeyStyle.cornerRadius))
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
