//
//  Folders.swift
//  Cutling
//
//  The library's folders on iPhone and iPad, as Shortcuts keeps them: folder cards, sidebar, Move to Folder, dialogs.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

// MARK: - Folder card

/// A folder's card in the library grid: a cutling card's surface, icon, name and size, with how many cutlings it holds where
/// a card shows its text, and a chevron in the copy button's circle, since a tap opens it.
struct FolderCardView: View {
    let folder: CutlingFolder
    let count: Int
    /// Select mode picks cutlings only: a folder stands back meanwhile.
    let isSelecting: Bool
    /// The copy button's circle, which the chevron takes: 29 pt at the default text size, growing with it.
    @ScaledMetric(relativeTo: .subheadline) private var circleSize: CGFloat = 29

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                CutlingIconImage(folder.icon).symbolRenderingMode(.hierarchical)
                    .font(.title2)
                    .foregroundStyle(folder.tintColor)
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: circleSize, height: circleSize)
                    .background(Circle().fill(.fill.tertiary))
            }
            Text(verbatim: folder.name)
                .font(.headline)
                .lineLimit(1)
                .containingGlyphs()
            Text("\(count) Cutlings")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .contentShape(cardShape)
        .clipShape(cardShape)
        .opacity(isSelecting ? 0.4 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: folder.name))
        .accessibilityValue(Text("\(count) Cutlings"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("folderCard")
    }
}

// MARK: - Sidebar

/// A place the library's sidebar lists: the library's top, Recently Deleted, or a folder.
enum LibraryPlace: Hashable {
    case cutlings
    case recentlyDeleted
    case folder(UUID)
}

/// The library's sidebar where the width is regular, as Shortcuts lists its own beside its shortcuts: the library's places,
/// then its folders in their order. The split view folds it away where the width is compact.
struct LibrarySidebar: View {
    @ObservedObject var store: CutlingStore
    @Binding var place: LibraryPlace?
    /// Select mode picks cutlings on the page that shows: the sidebar stands back meanwhile, as a folder card does.
    let isSelecting: Bool

    var body: some View {
        List(selection: $place) {
            Label("Cutlings", systemImage: "square.grid.2x2")
                .tag(LibraryPlace.cutlings)
                .accessibilityIdentifier("sidebarCutlings")
            Label("Recently Deleted", systemImage: "trash")
                .tag(LibraryPlace.recentlyDeleted)
                .accessibilityIdentifier("sidebarRecentlyDeleted")
            if !store.folders.isEmpty {
                Section("Folders") {
                    ForEach(store.folders) { folder in
                        Label {
                            Text(verbatim: folder.name)
                        } icon: {
                            CutlingIconImage(folder.icon).symbolRenderingMode(.hierarchical).foregroundStyle(folder.tintColor)
                        }
                        .tag(LibraryPlace.folder(folder.id))
                        .accessibilityIdentifier("sidebarFolder")
                    }
                }
            }
        }
        .disabled(isSelecting)
        // The app's own name, as Shortcuts heads its sidebar with its own.
        .navigationTitle(Text(verbatim: Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String ?? "Cutling"))
    }
}

// MARK: - What the library asks about folders

/// The one folder question the library has open: a name to type (a new folder, from + or from Move to Folder with cutlings
/// waiting to go in it, or a rename), or whether to delete one.
enum FolderPrompt: Equatable {
    case new(moving: Set<UUID>)
    case rename(CutlingFolder)
    case delete(CutlingFolder)

    var asksName: Bool { if case .delete = self { false } else { true } }
}

/// A sheet the library shows for folders: the Move to Folder list for these cutlings, or Choose Icon for a folder.
enum FolderSheet: Identifiable {
    case move(Set<UUID>)
    case icon(CutlingFolder)

    var id: String {
        switch self {
        case .move(let ids): "move-" + ids.map(\.uuidString).sorted().joined()
        case .icon(let folder): "icon-" + folder.id.uuidString
        }
    }
}

/// The folder sheets and questions of the library, on one modifier so the screen's chain stays small for the type checker.
struct FolderPresenters: ViewModifier {
    @ObservedObject var store: CutlingStore
    @Binding var sheet: FolderSheet?
    @Binding var prompt: FolderPrompt?
    @Binding var nameDraft: String
    /// Cutlings went into a folder: Select mode ends.
    let moved: () -> Void
    /// New Folder was pressed in Move to Folder: the cutlings waiting for its name, asked once that sheet has gone, since an
    /// alert asked for under a sheet does not show.
    @State private var awaitingFolder: Set<UUID>?

    func body(content: Content) -> some View {
        content
            .sheet(item: $sheet, onDismiss: {
                guard let ids = awaitingFolder else { return }
                awaitingFolder = nil
                nameDraft = ""
                prompt = .new(moving: ids)
            }) { sheet in
                switch sheet {
                case .move(let ids):
                    MoveToFolderSheet(store: store, ids: ids) { folder in
                        store.move(ids, to: folder)
                        self.sheet = nil
                        moved()
                    } newFolder: {
                        awaitingFolder = ids
                        self.sheet = nil
                    }
                case .icon(let folder):
                    IconPickerView(selectedIcon: Binding(get: { (store.folder(folder.id) ?? folder).icon },
                                                         set: { icon in change(folder) { $0.icon = icon } }), color: Binding(
                        get: { store.folder(folder.id)?.tintColor ?? folder.tintColor },
                        set: { color in change(folder) { $0.color = Cutling.hexString(from: color) } }))
                }
            }
            .alert(nameTitle, isPresented: Binding(get: { prompt?.asksName == true }, set: { if !$0 { prompt = nil } })) {
                TextField("Name", text: $nameDraft)
                Button("Cancel", role: .cancel) { prompt = nil }
                Button("Done") {
                    let name = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    switch prompt {
                    case .new(let moving) where !name.isEmpty:
                        let folder = store.addFolder(named: name)
                        if !moving.isEmpty {
                            store.move(moving, to: folder.id)
                            moved()
                        }
                    case .rename(let folder) where !name.isEmpty:
                        change(folder) { $0.name = name }
                    default:
                        break
                    }
                    prompt = nil
                }
            }
            .alert(deleteTitle, isPresented: Binding(get: { prompt?.asksName == false }, set: { if !$0 { prompt = nil } })) {
                Button("Delete Folder", role: .destructive) {
                    if case .delete(let folder) = prompt { store.deleteFolder(folder.id) }
                    prompt = nil
                }
                Button("Cancel", role: .cancel) { prompt = nil }
            } message: {
                Text("The cutlings in it stay in your library, outside any folder.")
            }
    }

    private var nameTitle: Text {
        if case .rename = prompt { Text("Rename") } else { Text("New Folder") }
    }

    private var deleteTitle: Text {
        if case .delete(let folder) = prompt { Text("Delete “\(folder.name)”?") } else { Text("Delete Folder") }
    }

    /// Changes a folder as the store holds it now, not as the menu saw it.
    private func change(_ folder: CutlingFolder, _ edit: (inout CutlingFolder) -> Void) {
        guard var current = store.folder(folder.id) else { return }
        edit(&current)
        store.updateFolder(current)
    }
}

// MARK: - Move to Folder

/// Shortcuts' Move sheet: New Folder, the top of the library when a cutling is in a folder, then each folder; a tap moves
/// the cutlings there and closes it. The place they are in now carries a check.
struct MoveToFolderSheet: View {
    @ObservedObject var store: CutlingStore
    let ids: Set<UUID>
    let choose: (UUID?) -> Void
    let newFolder: () -> Void
    @Environment(\.dismiss) private var dismiss

    /// Where the cutlings are now, when they are all in one place.
    private var current: UUID?? {
        let places = Set(store.cutlings.filter { ids.contains($0.id) }.map { store.folderID(of: $0) })
        return places.count == 1 ? places.first : nil
    }

    var body: some View {
        let counts = store.folderCounts
        NavigationStack {
            List {
                Section {
                    Button(action: newFolder) {
                        Label("New Folder", systemImage: "folder.badge.plus")
                    }
                }
                Section {
                    row(title: Text("Cutlings"), icon: "square.grid.2x2.fill", tint: .secondary, count: nil, place: nil)
                    ForEach(store.folders) { folder in
                        row(title: Text(verbatim: folder.name), icon: folder.icon, tint: folder.tintColor,
                            count: counts[folder.id] ?? 0, place: folder.id)
                    }
                }
            }
            .navigationTitle("Move to Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        if #available(iOS 26, *) { Image(systemName: "xmark") } else { Text("Cancel") }
                    }
                    .accessibilityLabel(Text("Cancel"))
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(title: Text, icon: String, tint: Color, count: Int?, place: UUID?) -> some View {
        Button { choose(place) } label: {
            HStack {
                Label {
                    title.foregroundStyle(Color.primary)
                } icon: {
                    CutlingIconImage(icon).symbolRenderingMode(.hierarchical).foregroundStyle(tint)
                }
                Spacer()
                if current == .some(place) {
                    Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Color.accentColor)
                } else if let count {
                    Text(count, format: .number).foregroundStyle(Color.secondary)
                }
            }
        }
        .accessibilityIdentifier("moveToFolderRow")
    }
}
#endif
