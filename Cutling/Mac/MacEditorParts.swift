//
//  MacEditorParts.swift
//  Cutling: the parts of the Mac cutling editor that are not the iPhone's: the tile that opens one popover for colour and icon.
//

#if os(macOS)
import SwiftUI
import AppKit

/// The cutling's tile as the button that changes its icon and colour: one popover holds both, so a visit sets both.
struct MacIconTileButton: View {
    @Binding var icon: String
    @Binding var color: Color
    let onPickedIcon: () -> Void
    @State private var shown = false

    private var tileDark: Bool {
        Cutling.paletteKeys.contains { key in Cutling.palette[key] == color && MacPickerStyle.darkGlyphColors.contains(key) }
    }

    var body: some View {
        Button { shown = true } label: {
            MacTile(symbol: icon, tint: color, size: .editor, darkGlyph: tileDark)
                .shadow(color: .black.opacity(0.16), radius: 1, y: 1)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(MacPickerStyle.Palette.label)
                        .frame(width: 16, height: 16)
                        .background(MacPickerStyle.Palette.thumb, in: Circle())
                        .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
                        .offset(x: 4, y: 4)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Change Icon")
        .popover(isPresented: $shown, arrowEdge: .bottom) {
            MacIconColourPopover(icon: $icon, color: $color, onPickedIcon: onPickedIcon)
        }
    }
}

/// Colours on top (the default and the twelve named, and a wheel for any colour), then search, eight categories and the grid.
private struct MacIconColourPopover: View {
    @Binding var icon: String
    @Binding var color: Color
    let onPickedIcon: () -> Void
    @State private var search = ""
    @State private var category: SFSymbolCatalog.Category = .objects

    private let columns = Array(repeating: GridItem(.fixed(36), spacing: 4.6), count: 7)

    private var entries: [SFSymbolEntry] { search.isEmpty ? category.entries : SFSymbolCatalog.search(search) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Color").font(.system(size: 12, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.secondary)
            // The default, the twelve named and the wheel, 20 pt each and 8 pt apart, wrapping at ten to a row.
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(20), spacing: 8), count: 10), alignment: .leading, spacing: 8) {
                swatch(Cutling.defaultTint, isOn: color == Cutling.defaultTint) { color = Cutling.defaultTint }
                ForEach(Cutling.paletteKeys, id: \.self) { key in
                    if let tint = Cutling.palette[key] { swatch(tint, isOn: color == tint) { color = tint } }
                }
                ZStack {
                    Circle().fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .indigo, .pink, .red], center: .center))
                    ColorPicker("", selection: $color, supportsOpacity: false).labelsHidden().opacity(0.02)
                }
                .frame(width: 20, height: 20)
            }
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(MacPickerStyle.Palette.secondary)
                TextField("Search icons", text: $search).textFieldStyle(.plain).font(.system(size: 13))
            }
            .padding(.horizontal, 10).frame(height: 28)
            .background(MacPickerStyle.Palette.control, in: Capsule())
            if search.isEmpty {
                HStack(spacing: 2) {
                    ForEach(SFSymbolCatalog.Category.allCases) { item in
                        Button { category = item } label: {
                            Image(systemName: item.icon).symbolRenderingMode(.hierarchical).font(.system(size: 13))
                                .frame(maxWidth: .infinity).frame(height: 24)
                                .background(category == item ? MacPickerStyle.Palette.thumb : .clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.rawValue)
                    }
                }
            }
            ScrollView {
                if entries.isEmpty {
                    ContentUnavailableView.search(text: search)
                } else {
                    LazyVGrid(columns: columns, spacing: 4.6) {
                        ForEach(entries) { entry in
                            let on = icon == entry.name
                            Button { icon = entry.name; onPickedIcon() } label: {
                                Image(systemName: entry.name).font(.system(size: 17))
                                    .frame(width: 36, height: 36)
                                    .foregroundStyle(on ? MacPickerStyle.Palette.onAccent : MacPickerStyle.Palette.label)
                                    .background(on ? MacPickerStyle.Palette.accent : .clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(entry.name)
                        }
                    }
                }
            }
            .frame(height: 220)
        }
        .padding(12)
        .frame(width: 316)
    }

    private func swatch(_ tint: Color, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle().fill(tint).frame(width: 20, height: 20)
                .overlay { if isOn { Circle().strokeBorder(MacPickerStyle.Palette.label, lineWidth: 2).padding(-4) } }
        }
        .buttonStyle(.plain)
    }
}
#endif

// MARK: - Variables

#if os(macOS)
/// All Variables: a search field, then the kinds in groups, each a 22 pt tinted glyph, the name and a sample read now.
struct MacVariablesPopover: View {
    let onInsert: (String) -> Void
    /// A blank or choice opens its editor next.
    let onEdit: (PillEditRequest) -> Void
    let close: () -> Void

    @State private var query = ""
    @State private var highlight = 0
    /// Read once when the popover opens, so samples hold still while it is up.
    @State private var kinds = FillInKind.all().filter { !$0.isSoon }

    private var matches: [FillInKind] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return kinds }
        return kinds.filter { $0.name.localizedCaseInsensitiveContains(text) || $0.group.title.localizedCaseInsensitiveContains(text) }
    }

    /// The groups in order with their rows, flattened for the keys.
    private var flat: [FillInKind] { FillInKind.Group.allCases.flatMap { group in matches.filter { $0.group == group } } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(MacPickerStyle.Palette.secondary)
                TextField("Search", text: $query).textFieldStyle(.plain).font(.system(size: 13))
                    .onSubmit { if flat.indices.contains(highlight) { choose(flat[highlight]) } }
                    .onKeyPress(.downArrow) { highlight = min(highlight + 1, max(flat.count - 1, 0)); return .handled }
                    .onKeyPress(.upArrow) { highlight = max(highlight - 1, 0); return .handled }
            }
            .padding(.horizontal, 9).frame(height: 28)
            .background(MacPickerStyle.Palette.control, in: Capsule())
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(FillInKind.Group.allCases, id: \.self) { group in
                        let rows = matches.filter { $0.group == group }
                        if !rows.isEmpty {
                            Text(group.title).font(.system(size: 11, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.secondary)
                                .padding(.horizontal, 4).padding(.top, 6).padding(.bottom, 4)
                            ForEach(rows) { kind in row(kind) }
                        }
                    }
                    if matches.isEmpty { ContentUnavailableView.search(text: query) }
                }
            }
            .frame(height: 300)
        }
        .padding(12)
        .frame(width: 300)
        .onChange(of: query) { _, _ in highlight = 0 }
    }

    private func row(_ kind: FillInKind) -> some View {
        let on = flat.indices.contains(highlight) && flat[highlight].id == kind.id
        return Button { choose(kind) } label: {
            HStack(spacing: 8) {
                Image(systemName: kind.icon).font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MacPickerStyle.Palette.accentText)
                    .frame(width: 22, height: 22)
                    .background(MacPickerStyle.Palette.pill, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(kind.name).font(.system(size: 13))
                Spacer(minLength: 8)
                Text(kind.sample).font(.system(size: 12)).foregroundStyle(MacPickerStyle.Palette.secondary).lineLimit(1)
            }
            .padding(.horizontal, 4).frame(height: 30)
            .background(on ? MacPickerStyle.Palette.hover : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func choose(_ kind: FillInKind) {
        switch kind.action {
        case .token(let token)?:
            onInsert(token)
            close()
        case .blank?:
            close()
            onEdit(.newBlank())
        case .choice?:
            close()
            onEdit(.newChoice())
        case let action? where PillEditRequest.new(action) != nil:
            close()
            onEdit(PillEditRequest.new(action)!)
        case nil, .some:
            break
        }
    }
}

/// Ask Each Time: a name and choices, the ticked one filled in first. A clicked pill opens the same form with its values.
struct MacAskEachTimePopover: View {
    let initial: FillInEdit
    let onSave: (FillInEdit) -> Void
    let close: () -> Void

    private struct Choice: Identifiable { let id = UUID(); var text: String }
    @State private var label: String
    @State private var choices: [Choice]

    init(initial: FillInEdit, onSave: @escaping (FillInEdit) -> Void, close: @escaping () -> Void) {
        self.initial = initial
        self.onSave = onSave
        self.close = close
        if case .blank(let label, let choices, _) = initial {
            _label = State(initialValue: label)
            _choices = State(initialValue: choices.map { Choice(text: $0) })
        } else {
            _label = State(initialValue: "")
            _choices = State(initialValue: [])
        }
    }

    /// The blank's suggestion kind (smart fill-ins) is kept as it was; this popover edits the label and choices only.
    private var draft: FillInEdit {
        var suggest: FillInValueKind?
        if case .blank(_, _, let kind) = initial { suggest = kind }
        return .blank(label: label, choices: choices.map(\.text), suggest: suggest)
    }
    private var title: LocalizedStringKey { choices.count > 1 ? "Choice" : "Ask Each Time" }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Button("Done") { onSave(draft); close() }
                    .macButton(prominent: true)
                    .controlSize(.small)
                    .disabled(!draft.isValid)
                    .keyboardShortcut(.defaultAction)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("Name").font(.system(size: 11, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.secondary)
                field("Name", text: $label)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("Choices").font(.system(size: 11, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.secondary)
                ForEach($choices) { $choice in
                    HStack(spacing: 6) {
                        field("Choice", text: $choice.text)
                        Button { makeDefault(choice) } label: {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(MacPickerStyle.Palette.accentText)
                                .opacity(choices.first?.id == choice.id ? 1 : 0.0)
                                .frame(width: 22, height: 28)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Fill In First")
                    }
                }
                Button { choices.append(Choice(text: "")) } label: {
                    Label("Add Choice", systemImage: "plus.circle.fill").font(.system(size: 13))
                        .foregroundStyle(MacPickerStyle.Palette.accentText)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
                Text("The ticked choice is filled in first.")
                    .font(.system(size: 11)).foregroundStyle(MacPickerStyle.Palette.secondary).lineSpacing(0)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(width: 264)
    }

    private func field(_ placeholder: LocalizedStringKey, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain).font(.system(size: 13))
            .padding(.horizontal, 9).frame(height: 28)
            .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func makeDefault(_ choice: Choice) {
        guard let index = choices.firstIndex(where: { $0.id == choice.id }), index > 0 else { return }
        choices.move(fromOffsets: IndexSet(integer: index), toOffset: 0)
    }
}
#endif
