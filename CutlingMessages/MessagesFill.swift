//
//  MessagesFill.swift
//  CutlingMessages
//
//  A cutling with blanks asks for them in the panel, with the keyboard's fill-in screen on this surface: Cancel, the
//  sentence with the waiting blank in green, and Next or Insert in row A; under it a field for a new value and the values
//  used before as keys. Picking a value needs no keyboard, so it happens at compact height; typing needs the keyboard,
//  so a tap on the field expands the panel first, as Apple asks Messages apps to edit text only when expanded.
//  The rules are the keyboard's own (CutlingKeyboard/FillInRules.swift).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Messages
import SwiftUI
import UIKit

struct FillRow: View {
    let model: MessagesModel
    let session: FillSession

    var body: some View {
        HStack(spacing: MessagesStyle.gap) {
            CircleButton(symbol: "xmark", label: Text("Cancel")) { model.cancelFill() }
            FillSentence(session: session)
                .frame(maxWidth: .infinity)
            CircleButton(symbol: session.isLast ? "checkmark" : "arrow.forward",
                         label: session.isLast ? Text("Insert") : Text("Next"), prominent: true) { model.next() }
        }
    }
}

/// The sentence on one line, the waiting blank always whole (FillInSentence.trims).
private struct FillSentence: View {
    let session: FillSession

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Array(FillInSentence.trims(session).enumerated()), id: \.offset) { _, trim in
                HStack(spacing: 0) {
                    sentence(trim.before)
                    if let field = session.field { blank(field) }
                    sentence(trim.after)
                }
                .lineLimit(1)
                .fixedSize()
            }
        }
        .font(.system(size: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: FillInSentence.spoken(session)))
    }

    private func sentence(_ parts: [FillInSentence.Piece]) -> Text {
        parts.reduce(Text(verbatim: "")) { text, part in
            switch part {
            case .word(let word): return text + Text(verbatim: word)
            case .ellipsis: return text + Text(verbatim: "…")
            case .field(let field):
                if let value = session.values[field.key] { return text + Text(verbatim: value) }
                return text + Text(verbatim: field.label).foregroundStyle(MessagesStyle.previewInk).underline()
            }
        }
    }

    private func blank(_ field: Placeholders.Field) -> some View {
        let active = field.key == session.field?.key
        let value = session.values[field.key]
        return Text(verbatim: value ?? field.label)
            .foregroundStyle(active ? MessagesStyle.greenText : (value != nil ? Color.primary : MessagesStyle.previewInk))
            .overlay(alignment: .bottom) {
                if active {
                    Capsule().fill(MessagesStyle.green).frame(height: 2).offset(y: 3)
                } else if value == nil {
                    Rectangle().fill(MessagesStyle.previewInk).frame(height: 1).offset(y: 3)
                }
            }
    }
}

struct MessagesFillPage: View {
    @Bindable var model: MessagesModel
    let session: FillSession
    @FocusState private var focused: Bool
    @State private var canPaste = UIPasteboard.general.hasStrings

    private var field: Placeholders.Field? { session.field }
    private var isChoice: Bool { (field?.options.count ?? 0) > 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: MessagesStyle.gap) {
                if !isChoice { valueField }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MessagesStyle.gap), count: 3), spacing: MessagesStyle.gap) {
                    ForEach(FillInValues.choices(for: session, room: isChoice ? .max : (canPaste ? 5 : 6))) { value in
                        ValueKey(value: value) { model.pick(value.text) }
                    }
                    if canPaste, !isChoice {
                        PasteButton(payloadType: String.self) { strings in
                            guard let text = strings.first, !text.isEmpty else { return }
                            Task { @MainActor in model.pick(String(text.prefix(FillInMemory.maxValueLength))) }
                        }
                        .labelStyle(.titleAndIcon)
                        .buttonBorderShape(.roundedRectangle(radius: MessagesStyle.radius))
                        .tint(MessagesStyle.tile)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(.horizontal, MessagesStyle.side)
            .padding(.vertical, MessagesStyle.gap)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: model.wantsFieldFocus, initial: true) { _, wants in
            guard wants, model.style == .expanded else { return }
            focused = true
            model.fieldFocused()
        }
        .onChange(of: model.style) { _, style in
            if style == .expanded, model.wantsFieldFocus { focused = true; model.fieldFocused() }
            if style == .compact { focused = false }
        }
        .onChange(of: session.index) { _, _ in canPaste = UIPasteboard.general.hasStrings }
    }

    /// A field for a new value. At compact height it is a button that expands the panel; once expanded it takes focus.
    private var valueField: some View {
        let shape = RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous)
        return ZStack {
            HStack(spacing: 8) {
                TextField(text: $model.draft, prompt: Text(verbatim: field?.label ?? "").foregroundStyle(MessagesStyle.previewInk)) {
                    Text(verbatim: field?.label ?? "")
                }
                .font(.system(size: 17))
                .focused($focused)
                .submitLabel(session.isLast ? .done : .next)
                .onSubmit { model.next() }
                .disabled(model.style != .expanded)
                if model.style != .expanded {
                    Image(systemName: "keyboard")
                        .font(.system(size: 18))
                        .foregroundStyle(MessagesStyle.previewInk)
                }
            }
            .padding(.horizontal, 14)
            if model.style != .expanded {
                Button { model.typeBlank() } label: { Color.clear.contentShape(shape) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: field?.label ?? ""))
            }
        }
        .frame(height: 52)
        .modifierTile(shape)
    }
}

private struct ValueKey: View {
    let value: FillInValueChoice
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let mark = value.mark {
                    Image(systemName: mark)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MessagesStyle.greenText)
                }
                Text(verbatim: value.text)
                    .font(.system(size: 16))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if value.chosen {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MessagesStyle.greenText)
                }
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .modifierTile(RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
        }
        .buttonStyle(MessagesPressStyle())
        .accessibilityAddTraits(value.chosen ? .isSelected : [])
    }
}

private extension View {
    func modifierTile(_ shape: RoundedRectangle) -> some View {
        background(MessagesStyle.tile, in: shape).clipShape(shape).contentShape(shape)
    }
}
