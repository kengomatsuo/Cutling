//
//  MacPickerFillIn.swift
//  Cutling: the picker's fill-in, typed where the search was.
//
//  Replaces FillInForm's Mac branch (this picker was its only caller). The rules stay in the model: start, advance,
//  finish, FillInMemory. Identifiers `fillInField`, `fillInPreview` and `fillInDone` stay on the field, the text and the button.
//

#if os(macOS)
import SwiftUI
import AppKit

private typealias Style = MacPickerStyle

/// The top bar of a fill-in: Back, and the field holding the blank's name, what is typed, and "1 of 2".
struct MacPickerFillInBar: View {
    @Bindable var model: MacPickerModel
    let session: FillSession
    @FocusState private var focused: Bool

    @ViewBuilder
    private var back: some View {
        if #available(macOS 26.0, *) {
            Button { model.fillCancel() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: Style.Circle.icon, weight: .semibold))
                    .frame(width: Style.Circle.size, height: Style.Circle.size)
                    .glassEffect(.regular.interactive(), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")
        } else {
            Button { model.fillCancel() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: Style.Circle.icon, weight: .semibold))
                    .foregroundStyle(Style.Palette.label)
                    .frame(width: Style.Circle.size, height: Style.Circle.size)
                    .background(Style.Palette.control, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")
        }
    }

    private var field: some View {
        HStack(spacing: Style.Search.gap) {
            Text(verbatim: session.field.label)
                .font(.system(size: Style.Scope.font, weight: .semibold))
                .foregroundStyle(Style.Palette.accentText)
                .padding(.horizontal, Style.Fill.pillPadX)
                .padding(.vertical, 2)
                .background(Style.Palette.pill, in: RoundedRectangle(cornerRadius: Style.Fill.pillRadius, style: .continuous))
            TextField("", text: Binding(get: { session.text }, set: { model.setFillText($0) }))
                .textFieldStyle(.plain)
                .font(.system(size: Style.Search.font))
                .tint(Style.Palette.accent)
                .focused($focused)
                .accessibilityIdentifier("fillInField")
                .accessibilityLabel(session.field.label)
            Text("\(session.step + 1) of \(session.fields.count)")
                .font(.system(size: Style.Trailing.font).monospacedDigit())
                .foregroundStyle(Style.Palette.secondary)
                .fixedSize()
        }
        .padding(.horizontal, Style.Search.padX)
        .frame(height: Style.Search.h)
    }

    /// A value Cutling filled sits in the field selected, so typing replaces it.
    private func selectSuggested() {
        guard session.suggested.contains(session.field.key) else { return }
        (NSApp.keyWindow?.firstResponder as? NSTextView)?.selectAll(nil)
    }

    @Namespace private var glassNamespace

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                // The same glass as the list's top bar, so Back and the field morph out of New and the search field.
                GlassEffectContainer(spacing: Style.Circle.gap) {
                    HStack(spacing: Style.Circle.gap) {
                        back.glassEffectID("plus", in: glassNamespace)
                        field.glassEffect(.regular, in: .capsule).glassEffectID("field", in: glassNamespace)
                    }
                }
            } else {
                HStack(spacing: Style.Circle.gap) {
                    back
                    field.background(Style.Palette.control, in: Capsule())
                }
            }
        }
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Panel.pad)
        // The field keeps focus for the whole form, and again on each blank.
        .onAppear { DispatchQueue.main.async { focused = true; selectSuggested() } }
        .onChange(of: session.step) { _, _ in focused = true; DispatchQueue.main.async { selectSuggested() } }
    }
}

/// Everything under the bar: the cutling's name, its text with the blanks drawn in place, the blank's choices, and the buttons.
struct MacPickerFillInBody: View {
    let model: MacPickerModel
    let session: FillSession
    let pastes: Bool

    var body: some View {
        VStack(spacing: 0) {
            title
            card
            if let line = session.line { MacPickerFillInLine(line: line) { model.openLine($0) } }
            if let card = session.card {
                MacPickerFillInCard(card: card, onNotNow: { model.cardNotNow(card) }, onPrimary: { model.cardPrimary(card) },
                                    onSettings: { model.showSettings() })
                Spacer(minLength: 0)
            } else { choices }
            Spacer(minLength: 0)
            foot
        }
    }

    private var title: some View {
        HStack(spacing: Style.Search.gap) {
            Image(systemName: session.cutling.icon)
                .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                .foregroundStyle(Style.Palette.onTile)
                .frame(width: Style.Fill.titleTile, height: Style.Fill.titleTile)
                .background(session.cutling.tintColor, in: RoundedRectangle(cornerRadius: Style.Fill.pillRadius, style: .continuous))
            Text(verbatim: session.cutling.name)
                .font(.system(size: Style.Fill.titleFont, weight: .semibold))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Style.Fill.titlePadX)
        .frame(height: Style.Fill.titleH)
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Scope.top)
        .padding(.bottom, Style.Scope.bottom)
    }

    // MARK: The text, with its blanks drawn in place

    private enum Chunk: Identifiable {
        case word(Int, String)
        case blank(Int, label: String, shown: String, state: BlankState)
        var id: Int {
            switch self {
            case .word(let id, _): id
            case .blank(let id, _, _, _): id
            }
        }
    }
    private enum BlankState { case now, done, idle }

    private var chunks: [Chunk] {
        let template = Placeholders(session.cutling.plainValue, marked: true)
        let context = Placeholders.Context.now(values: nil, clipboard: NSPasteboard.general.string(forType: .string) ?? "")
        var out: [Chunk] = []
        func words(_ text: String) {
            // Each word keeps the space after it, so lines break where text would.
            var current = ""
            for character in text {
                current.append(character)
                if character == " " || character == "\n" { out.append(.word(out.count, current)); current = "" }
            }
            if !current.isEmpty { out.append(.word(out.count, current)) }
        }
        for piece in template.pieces {
            switch piece {
            case .text(let run): words(run)
            case .field(let field, _):
                let value = session.values[field.key] ?? ""
                let state: BlankState = field.key == session.field.key ? .now : (value.isEmpty ? .idle : .done)
                let shown = value.isEmpty ? field.label : value
                out.append(.blank(out.count, label: field.label, shown: shown, state: state))
            case .stamp(let stamp): words(Placeholders.format(stamp, context))
            case .info(let info): words(Placeholders.value(info, context))
            case .clipboard: words(context.clipboard ?? "")
            case .cursor: break
            }
        }
        return out
    }

    private var card: some View {
        FlowLayout(lineHeight: Style.Fill.cardLine) {
            ForEach(chunks) { chunk in
                switch chunk {
                case .word(_, let text):
                    Text(verbatim: text).font(.system(size: Style.Fill.cardFont))
                case .blank(_, _, let shown, let state):
                    blank(shown, state: state)
                }
            }
        }
        .padding(Style.Fill.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Style.Palette.card, in: RoundedRectangle(cornerRadius: Style.Fill.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Style.Fill.cardRadius, style: .continuous)
            .strokeBorder(Style.Palette.separator, lineWidth: Style.hairline))
        .padding(.horizontal, Style.Panel.pad)
        .accessibilityIdentifier("fillInPreview")
    }

    private func blank(_ shown: String, state: BlankState) -> some View {
        let shape = RoundedRectangle(cornerRadius: Style.Fill.pillRadius, style: .continuous)
        return Text(verbatim: shown)
            .font(.system(size: Style.Fill.cardFont, weight: state == .now ? .medium : .regular))
            .foregroundStyle(state == .now ? Style.Palette.accentText : state == .idle ? Style.Palette.secondary : Style.Palette.label)
            .padding(.horizontal, Style.Fill.pillPadX)
            .background(state == .idle ? Style.Palette.pillIdle : Style.Palette.pill, in: shape)
            .overlay { if state == .now { shape.strokeBorder(Style.Palette.accent, lineWidth: Style.focusRing) } }
            .padding(.trailing, 2)
    }

    // MARK: Choices

    private var choices: some View {
        let rows = session.suggestions[session.field.key] ?? []
        let suggested = Set(rows.map(\.value))
        let list = FillInMemory.choices(for: session.field).filter { !suggested.contains($0) }
        let options = session.field.options
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    if session.findingName, session.field.valueKind == .name {
                        HStack(spacing: Style.Sug.gap) {
                            ProgressView().controlSize(.small).scaleEffect(0.6).frame(width: Style.Sug.glyph, height: Style.Sug.glyph)
                            Text("Finding the name…").font(.system(size: Style.Sug.title)).foregroundStyle(Style.Palette.secondary)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, Style.Sug.padX)
                        .frame(height: Style.Sug.h)
                        .accessibilityIdentifier("fillInFindingName")
                    }
                    ForEach(rows) { row in
                        MacPickerSuggestionRow(suggestion: row, selected: row.value == session.text) {
                            model.setFillSuggestion(row.value)
                            model.fillAdvance()
                        }
                        .id(row.value)
                    }
                    ForEach(Array(list.enumerated()), id: \.offset) { _, value in
                        let chosen = value == session.text
                        Button { model.setFillText(value); model.fillAdvance() } label: {
                            HStack(spacing: Style.Row.gap) {
                                Image(systemName: chosen ? "checkmark" : (options.contains(value) ? "circle" : "clock.arrow.circlepath"))
                                    .font(.system(size: Style.Choice.glyph, weight: chosen ? .semibold : .regular))
                                    .foregroundStyle(chosen ? Style.Selection.secondaryInk : Style.Palette.tertiary)
                                Text(verbatim: value).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: Style.Choice.font, weight: chosen ? .medium : .regular))
                            .foregroundStyle(chosen ? Color.white : Style.Palette.label)
                            .padding(.horizontal, Style.Choice.padX)
                            .frame(height: Style.Choice.h)
                            .background(chosen ? Style.Selection.fill : .clear, in: RoundedRectangle(cornerRadius: Style.Choice.radius, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(value)
                    }
                }
                .padding(.horizontal, Style.List.insetX)
                .padding(.top, Style.Scope.top)
            }
            // The selected row stays in view as the arrows walk a long list.
            .onChange(of: session.text) { _, text in withAnimation(nil) { proxy.scrollTo(text) } }
        }
    }

    // MARK: Buttons

    private var foot: some View {
        HStack(spacing: Style.Search.gap) {
            Button { model.fillCancel() } label: {
                HStack(spacing: Style.Trailing.gap) {
                    Image(systemName: "escape")
                        .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                        .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                        .background(Style.Palette.control, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
                    Text("Cancel")
                }
                .font(.system(size: Style.Trailing.font))
                .foregroundStyle(Style.Palette.secondary)
            }
            .buttonStyle(.plain)
            .padding(.leading, Style.Fill.titlePadX)
            Spacer(minLength: 0)
            if session.isSmart, session.returnFinishes {
                HStack(spacing: Style.Trailing.gap) {
                    Image(systemName: "arrow.right.to.line")
                        .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                        .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                        .background(Style.Palette.control, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
                    Text("Next Blank")
                }
                .font(.system(size: Style.Trailing.font))
                .foregroundStyle(Style.Palette.secondary)
                .padding(.trailing, Style.Hint.gap)
            }
            Button { model.fillAdvance() } label: {
                HStack(spacing: Style.Trailing.gap) {
                    Text(session.returnFinishes ? (pastes ? (session.isSmart ? "Paste" : "Paste Filled Text") : "Copy") : "Next")
                    Image(systemName: "return")
                        .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                        .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                        .background(Style.Palette.keycapOnAccent, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
                }
                .font(.system(size: Style.Fill.actionFont, weight: .semibold))
                .foregroundStyle(Style.Palette.onAccent)
                .padding(.horizontal, Style.Fill.actionPadX)
                .frame(height: Style.Fill.actionH)
                .background(Style.Palette.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("fillInDone")
        }
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Scope.top)
        .padding(.bottom, Style.Panel.pad)
    }
}

/// Words and blanks laid out in lines of a fixed height, wrapping at the width offered.
private struct FlowLayout: Layout {
    let lineHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let placed = place(subviews, in: width)
        return CGSize(width: placed.width, height: placed.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, origin) in place(subviews, in: bounds.width).origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), anchor: .topLeading, proposal: .unspecified)
        }
    }

    private func place(_ subviews: Subviews, in width: CGFloat) -> (origins: [CGPoint], width: CGFloat, height: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width + 0.5 { x = 0; y += lineHeight }
            origins.append(CGPoint(x: x, y: y + (lineHeight - size.height) / 2))
            x += size.width
            widest = max(widest, x)
        }
        return (origins, widest, y + lineHeight)
    }
}
#endif
