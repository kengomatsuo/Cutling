//
//  RecentlyDeletedWindow.swift
//  Cutling: Recently Deleted as its own 400 pt window, driven like the picker's list.
//
//  Return recovers the selected row, ⌘⌫ asks to delete it forever, ↑ ↓ move, Esc closes; hovering a row shows
//  Recover and Delete; More holds Delete All.
//

#if os(macOS)
import SwiftUI
import AppKit

enum RecentlyDeletedWindow {
    static let id = "recentlyDeleted"
    static let width: CGFloat = 400
    static let height: CGFloat = 520
    static let barH: CGFloat = 52
    static let titleBar: CGFloat = 32
    /// A row with this many days or fewer left is drawn as a warning.
    static let soonDays = 3
}

struct RecentlyDeletedView: View {
    @EnvironmentObject private var store: CutlingStore
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var selected: UUID?
    @State private var hovered: UUID?
    @State private var confirmDeleteAll = false
    @State private var itemToHardDelete: DeletedCutling?
    /// Why a recover was refused, shown as Limit Reached.
    @State private var blockedReason: String?

    private typealias Style = MacPickerStyle

    /// The selection when it is still listed, else the first row.
    private var selection: UUID? {
        if let selected, store.recentlyDeleted.contains(where: { $0.id == selected }) { return selected }
        return store.recentlyDeleted.first?.id
    }

    /// A recovered cutling takes a slot like any other: at the free limit the unlock window opens first, and the
    /// recovery runs when it unlocks (the cutling stays here until then).
    private func recover(_ deleted: DeletedCutling) {
        guard store.needsUnlock else {
            // A count or character cap keeps the row here and says which.
            if let reason = store.restoreBlockReason(deleted) { blockedReason = reason; return }
            advance(from: deleted.id)
            store.restore(deleted)
            return
        }
        MacUnlockWindow.shared.show(MacUnlockWaiting(icon: deleted.cutling.icon, onUnlocked: {
            if let reason = store.restoreBlockReason(deleted) { blockedReason = reason } else { store.restore(deleted) }
        }))
    }

    /// After a row leaves, the selection moves to the next one, or the one before it.
    private func advance(from id: UUID) {
        let list = store.recentlyDeleted
        guard let at = list.firstIndex(where: { $0.id == id }) else { return }
        selected = list.indices.contains(at + 1) ? list[at + 1].id : (at > 0 ? list[at - 1].id : nil)
    }

    private func move(_ step: Int) {
        let list = store.recentlyDeleted
        guard let current = selection, let at = list.firstIndex(where: { $0.id == current }) else { return }
        selected = list[min(max(at + step, 0), list.count - 1)].id
    }

    var body: some View {
        VStack(spacing: 0) {
            bar
            if store.recentlyDeleted.isEmpty {
                empty
            } else {
                Text("Cutlings stay here for 30 days before permanent removal. iCloud syncs deletions across devices.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Style.Palette.secondary)
                    .lineSpacing(0)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
                list
            }
        }
        .frame(width: RecentlyDeletedWindow.width)
        #if DEBUG
        // `-SNAPSHOT_CONFIRM one|all`: the confirm for the selected row, or for Delete All, open for a capture.
        .task {
            guard CutlingStore.isMacSnapshotMode, let at = ProcessInfo.processInfo.arguments.firstIndex(of: "-SNAPSHOT_CONFIRM"),
                  ProcessInfo.processInfo.arguments.indices.contains(at + 1) else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if ProcessInfo.processInfo.arguments[at + 1] == "all" { confirmDeleteAll = true } else { itemToHardDelete = store.recentlyDeleted.first }
        }
        #endif
        .frame(minHeight: 320 - RecentlyDeletedWindow.titleBar, idealHeight: RecentlyDeletedWindow.height - RecentlyDeletedWindow.titleBar)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.upArrow) { move(-1); return .handled }
        .onKeyPress(.downArrow) { move(1); return .handled }
        .onKeyPress(.return) {
            if let id = selection, let item = store.recentlyDeleted.first(where: { $0.id == id }) { recover(item) }
            return .handled
        }
        .onKeyPress(.escape) { dismissWindow(id: RecentlyDeletedWindow.id); return .handled }
        #if DEBUG
        .task {
            // `-SNAPSHOT_STEPS "down return"`: a film take moves and recovers as the arrow keys and Return do.
            await SnapshotSteps.run { token in
                switch token {
                case "down": move(1)
                case "up": move(-1)
                case "return":
                    if let id = selection, let item = store.recentlyDeleted.first(where: { $0.id == id }) { recover(item) }
                default: break
                }
            }
        }
        #endif
        .background {
            Button("") {
                if let id = selection { itemToHardDelete = store.recentlyDeleted.first { $0.id == id } }
            }
            .keyboardShortcut(.delete, modifiers: .command)
            .opacity(0).frame(width: 0, height: 0)
        }
        .limitAlert($blockedReason)
        .confirmationDialog("Permanently delete all recently deleted cutlings?", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
            Button(role: .destructive) { store.emptyRecentlyDeleted() } label: { Text("Empty All") }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
        .confirmationDialog(
            "Delete this cutling forever?",
            isPresented: Binding(get: { itemToHardDelete != nil }, set: { if !$0 { itemToHardDelete = nil } }),
            titleVisibility: .visible,
            presenting: itemToHardDelete
        ) { item in
            Button(role: .destructive) {
                advance(from: item.id)
                store.permanentlyDelete(item)
                itemToHardDelete = nil
            } label: { Text("Delete Forever") }
            Button("Cancel", role: .cancel) { itemToHardDelete = nil }
        } message: { item in
            Text("\(item.cutling.name) will be permanently removed.")
        }
    }

    // MARK: Bar

    private var bar: some View {
        HStack(spacing: 6) {
            Text("Recently Deleted").font(.system(size: 14, weight: .semibold))
            if !store.recentlyDeleted.isEmpty {
                Text("\(store.recentlyDeleted.count)")
                    .font(.system(size: 14).monospacedDigit())
                    .foregroundStyle(Style.Palette.tertiary)
            }
            Spacer(minLength: 0)
            if !store.recentlyDeleted.isEmpty {
                Menu {
                    Button("Delete All", role: .destructive) { confirmDeleteAll = true }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: Style.Circle.icon, weight: .semibold))
                        .foregroundStyle(Style.Palette.label)
                        .frame(width: Style.Circle.size, height: Style.Circle.size)
                        .background(Style.Palette.thumb, in: Circle())
                        .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                }
                .menuStyle(.button).menuIndicator(.hidden).buttonStyle(.plain).fixedSize()
                .help("More")
            }
        }
        .padding(.leading, 86)
        .padding(.trailing, 10)
        .frame(height: RecentlyDeletedWindow.barH)
        // The window is 520 tall with its hidden title bar's 32 pt, which the layout treats as a safe area: the bar starts at
        // the window's top edge, so its 52 pt hold the traffic lights.
        .padding(.top, -RecentlyDeletedWindow.titleBar)
    }

    // MARK: List

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(store.recentlyDeleted) { deleted in
                    DeletedRow(
                        deleted: deleted,
                        isSelected: deleted.id == selection,
                        isHovered: hovered == deleted.id,
                        onRecover: { recover(deleted) },
                        onDelete: { itemToHardDelete = deleted }
                    )
                    .onHover { inside in
                        if inside { hovered = deleted.id } else if hovered == deleted.id { hovered = nil }
                    }
                    .onTapGesture { selected = deleted.id }
                }
            }
            .padding(.horizontal, Style.List.insetX)
            .padding(.bottom, Style.List.bottom)
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("No recently deleted cutlings", systemImage: "trash")
        } description: {
            Text("Cutlings stay here for 30 days before permanent removal. iCloud syncs deletions across devices.")
        }
        .frame(maxHeight: .infinity)
    }
}

/// One row, the picker's: a tile, the name, a line; the days at the right (under the name on the selected row).
private struct DeletedRow: View {
    let deleted: DeletedCutling
    let isSelected: Bool
    let isHovered: Bool
    let onRecover: () -> Void
    let onDelete: () -> Void

    private typealias Style = MacPickerStyle
    private var soon: Bool { deleted.daysLeft <= RecentlyDeletedWindow.soonDays }

    var body: some View {
        HStack(spacing: Style.HoverCircle.gap) {
            HStack(spacing: Style.Row.gap) {
                PickerTile(cutling: deleted.cutling, isHistory: false, isSelected: isSelected)
                texts
                Spacer(minLength: 0)
                if isSelected { recoverHint } else if !isHovered { days }
            }
            if isHovered && !isSelected {
                circle("arrow.uturn.backward", help: "Recover", color: Style.Palette.label, action: onRecover)
                circle("trash", help: "Delete", color: MacDesign.Palette.dangerText, action: onDelete)
            }
        }
        .padding(.horizontal, Style.Row.padX)
        .frame(height: Style.Row.h)
        .background(isSelected ? Style.Selection.fill : (isHovered ? Style.Palette.hover : .clear),
                    in: RoundedRectangle(cornerRadius: Style.Row.radius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Style.Row.radius, style: .continuous))
        .contextMenu {
            Button("Recover", action: onRecover)
            Divider()
            Button("Delete", role: .destructive, action: onDelete)
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Style.Row.lineGap) {
            Text(verbatim: deleted.cutling.shownName)
                .font(.system(size: Style.Row.title, weight: .medium)).lineLimit(1).frame(height: 16, alignment: .leading).containingGlyphs()
            HStack(spacing: 4) {
                if isSelected { daysText.fixedSize() }
                if isSelected { Text(verbatim: "·") }
                line.lineLimit(1)
            }
            .font(.system(size: Style.Row.sub))
            .foregroundStyle(isSelected ? Style.Selection.secondaryInk : Style.Palette.secondary)
            .frame(height: 14, alignment: .leading)
            .containingGlyphs()
        }
        .foregroundStyle(isSelected ? Style.Palette.onAccent : Style.Palette.label)
    }

    /// The cutling's second line: its value with each blank drawn as the picker draws it, "Empty", or "Image".
    private var line: Text {
        switch deleted.cutling.kind {
        case .text: MacPickerRow.valueLine(deleted.cutling, pillSize: 11, selected: isSelected)
        case .image: Text("Image")
        }
    }

    private var daysText: Text {
        Text("\(deleted.daysLeft) days left")
    }

    private var days: some View {
        HStack(spacing: 4) {
            if soon { Image(systemName: "clock").font(.system(size: 10, weight: .semibold)) }
            daysText.font(.system(size: Style.Trailing.font, weight: soon ? .semibold : .regular))
        }
        .foregroundStyle(soon ? MacDesign.Palette.warnText : Style.Palette.secondary)
        .fixedSize()
        .padding(.leading, 6)
    }

    private var recoverHint: some View {
        HStack(spacing: Style.Trailing.gap) {
            Text("Recover")
            Image(systemName: "return")
                .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                .background(Style.Palette.keycapOnAccent, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
        }
        .font(.system(size: Style.Trailing.font, weight: .medium))
        .foregroundStyle(Style.Selection.secondaryInk)
        .fixedSize()
        .padding(.leading, 6)
    }

    private func circle(_ symbol: String, help: LocalizedStringKey, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: Style.HoverCircle.icon, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: Style.HoverCircle.size, height: Style.HoverCircle.size)
                .background(Style.Palette.thumb, in: Circle())
                .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
#endif
