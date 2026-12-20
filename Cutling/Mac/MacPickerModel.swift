//
//  MacPickerModel.swift
//  Cutling: what the Mac picker shows and does, apart from how it draws it.
//
//  One model per surface (the menu bar popover, the shortcut's panel). The views read it; the keyboard goes through
//  `handle(_:)`, which a local key monitor feeds while the picker is on screen.
//

#if os(macOS)
import SwiftUI
import AppKit

enum MacPickerTab: Hashable {
    case saved
    case history
}

/// A cutling whose blanks are being filled before it is copied or pasted.
struct FillSession {
    let cutling: Cutling
    let plainOnly: Bool
    /// The blanks asked for: with Ifs, only those of the arms the values choose (MacPickerShortcuts.swift).
    var fields: [Placeholders.Field]
    var values: [String: String]
    var step = 0
    /// The Shortcut result running now, by field key.
    var running: String?
    /// Shortcut runs already made, by field and input, so each runs once unless the person asks again.
    var tried: Set<String> = []
    /// Return was given while a shortcut ran: paste when it answers.
    var finishWhenRun = false
    /// What each blank lists above its recent values, by `Field.key` (smart fill-ins).
    var suggestions: [String: [FillInSuggestion]] = [:]
    /// Blanks whose value came from a suggestion and has not been typed over: never remembered as a recent value.
    var suggested: Set<String> = []
    /// What was read, under the text; nil draws nothing.
    var line: FillInLine?
    /// Everything found so far, from every route: the rows are made from it.
    var found: [FillInCandidate] = []
    /// The on-device model is looking for a name: the Name blank lists "Finding the name…" first.
    var findingName = false
    /// The card standing in the list's place, if one is due.
    var card: FillInCard?

    var field: Placeholders.Field { fields[step] }
    var isLast: Bool { step == fields.count - 1 }
    var text: String { values[field.key] ?? "" }
    /// Some blank has a kind of value Cutling looks for: Return then finishes when no blank is empty.
    var isSmart: Bool { fields.contains { $0.valueKind != nil } }
    /// Return would paste: no other blank is empty.
    var returnFinishes: Bool { !isSmart ? isLast : FillInSuggestions.nextEmptyBlank(fields: fields, values: values, after: step) == nil }
    /// The rows of the current blank: suggestions first, then its options and recent values.
    var listed: [String] {
        var out = (suggestions[field.key] ?? []).map(\.value)
        for value in FillInMemory.choices(for: field) where !out.contains(value) { out.append(value) }
        return out
    }
}

/// One line of the list: a group header or a row.
enum PickerEntry: Identifiable {
    case header(PickerHeader)
    case row(PickerRow)
    /// A folder of Saved, which opens in place.
    case folder(PickerFolder)

    var id: String {
        switch self {
        case .header(let header): "header-\(header.id)"
        case .row(let row): row.cutling.id.uuidString
        case .folder(let folder): folder.folder.id.uuidString
        }
    }

    /// What the arrow keys walk: a cutling's row or a folder's.
    var selectableID: UUID? {
        switch self {
        case .header: nil
        case .row(let row): row.cutling.id
        case .folder(let folder): folder.folder.id
        }
    }
}

/// A folder's row: the folder and how many cutlings it holds.
struct PickerFolder: Equatable {
    let folder: CutlingFolder
    let count: Int
}

struct PickerHeader {
    enum Title { case key(LocalizedStringKey), text(String) }
    let id: String
    let title: Title
    var count: Int?
    /// Where a group came from, on the header's trailing side: Suggestions says "From copied text".
    var source: LocalizedStringKey?
    /// Clear History sits in the first day's header.
    var hasClear = false
}

struct PickerRow: Equatable {
    let cutling: Cutling
    let isHistory: Bool
    /// A pin after the name, in search results.
    var showsPin = false
}

/// The surfaces' doors into the rest of the app, handed in by the view because they come from its environment.
struct PickerDoors {
    var openWindow: (String) -> Void = { _ in }
    var openEditor: (UUID) -> Void = { _ in }
    var openSettings: () -> Void = {}
}

@Observable
final class MacPickerModel {
    let surface: MacWindowSurface
    var doors = PickerDoors()

    var searchText = ""
    var tab: MacPickerTab = .saved
    /// The row the person chose with the keys; `selectedID(in:)` falls back to the first row when it is not on screen.
    var chosen: UUID?
    var previewing: UUID?
    var clearArmed = false
    /// The row that says Copied for a moment (menu bar popover only).
    var copied: UUID?
    var fill: FillSession?
    /// The folder open in Saved, as the library opens one in place: its cutlings fill the list under its name, and the
    /// toolbar's Back leaves it. nil is the top of Saved.
    var openFolder: UUID?
    /// The app that was in front at the shortcut; nothing of its window was read.
    var frontTarget: FrontTarget?
    var accessTrusted = PasteService.shared.isTrusted
    /// Why a debug capture shows the access bar: `-SNAPSHOT_ACCESS_BAR`.
    var forcesAccessBar = false
    weak var hostWindow: NSWindow?
    /// A tour tip is on screen: no preview opens meanwhile (one popover at a time).
    var tourActive = false

    @ObservationIgnored private var keyMonitor: Any?
    @ObservationIgnored private var trustTimer: Timer?
    @ObservationIgnored private var store: CutlingStore { CutlingStore.shared }

    static let copiedHold: Duration = .milliseconds(600)
    /// Window ids of the add windows (MacApp.swift).
    static let addTextWindow = "addText"
    static let addImageWindow = "addImage"

    init(surface: MacWindowSurface) {
        self.surface = surface
        #if DEBUG
        applyDebugSwitches()
        #endif
    }

    // MARK: Opening and closing

    /// The picker came on screen: the list, nothing searched, the first row selected.
    func opened() {
        resetToList()
        accessTrusted = PasteService.shared.isTrusted
        trustTimer?.invalidate()
        // Poll while the picker is visible so the bar goes the moment access is granted in System Settings.
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.accessTrusted = PasteService.shared.isTrusted }
        }
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window != nil, event.window === self.hostWindow else { return event }
            return self.handle(event) ? nil : event
        }
    }

    func closed() {
        trustTimer?.invalidate()
        trustTimer = nil
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        clearArmed = false
        previewing = nil
        copied = nil
        fill = nil
    }

    /// A debug capture keeps what its switches set; a person's open starts clean.
    private func resetToList() {
        #if DEBUG
        if CutlingStore.isMacSnapshotMode { return }
        #endif
        searchText = ""
        tab = .saved
        chosen = nil
        previewing = nil
        clearArmed = false
        copied = nil
        fill = nil
        openFolder = nil
    }

    // MARK: The list

    /// What the list shows depends only on these; the derivation (a sort, and a search through every cutling's text) runs
    /// again only when one changes, not on every arrow key or redraw.
    private struct ListKey: Equatable {
        var cutlings: [Cutling]
        var folders: [CutlingFolder]
        var openFolder: UUID?
        var history: [Cutling]
        var search: String
        var tab: MacPickerTab
        var words: Int
        var copied: UUID?
    }
    @ObservationIgnored private var cached: (key: ListKey, entries: [PickerEntry], savedCount: Int)?
    /// Lower-cased name and text by cutling, for search; rebuilt for a cutling when it is edited.
    @ObservationIgnored private var haystacks: [UUID: (modified: Date, text: String)] = [:]

    private func haystack(_ cutling: Cutling) -> String {
        if let known = haystacks[cutling.id], known.modified == cutling.lastModifiedDate { return known.text }
        let text = (cutling.name + "\n" + cutling.plainValue).lowercased()
        haystacks[cutling.id] = (cutling.lastModifiedDate, text)
        return text
    }

    private func filter(_ list: [Cutling]) -> [Cutling] {
        guard !searchText.isEmpty else { return list }
        let q = searchText.lowercased()
        let exact = list.filter { haystack($0).contains(q) }
        // A typo is forgiven only when the letters as typed find nothing in this list, so a keystroke that matches costs what it did.
        guard exact.isEmpty else { return exact }
        return list.filter { MacPickerLogic.fuzzyMatches(q, in: String(haystack($0).prefix(MacPickerLogic.fuzzyReach))) }
    }

    var isSearching: Bool { !searchText.isEmpty }

    private var derived: (entries: [PickerEntry], savedCount: Int) {
        let key = ListKey(cutlings: store.cutlings, folders: store.folders, openFolder: openFolder, history: store.historyCutlings, search: searchText, tab: tab,
                          words: CutlingWordsLive.shared.version, copied: copiedText?.id)
        if let cached, cached.key == key { return (cached.entries, cached.savedCount) }
        let made = derive()
        cached = (key, made.entries, made.savedCount)
        return made
    }

    /// Everything the list draws, in order. Search shows Saved and History together, the scope in use first.
    var entries: [PickerEntry] { derived.entries }
    /// Saved's count in the scope bar: what matches the search.
    var savedCount: Int { derived.savedCount }

    /// How long a copy counts as what the person is answering: the picker opens with the cutlings that fit it on top.
    static let copiedWindow: TimeInterval = 10 * 60

    /// The text copied in the last ten minutes, as History kept it; nil with History off, so nothing new is read.
    private var copiedText: Cutling? {
        guard let newest = store.historyCutlings.max(by: { $0.createdDate < $1.createdDate }),
              newest.kind == .text, Date().timeIntervalSince(newest.createdDate) < Self.copiedWindow else { return nil }
        return newest
    }

    /// Saved cutlings whose words fit the text, best first (CutlingWords.swift).
    private func about(_ text: String, limit: Int, excluding: Set<UUID>, minWords: Int = 1) -> [Cutling] {
        let byID = Dictionary(store.cutlings.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return CutlingWordsLive.shared.rank(text, limit: limit + excluding.count, minWords: minWords)
            .compactMap { byID[$0] }.filter { !excluding.contains($0.id) }.prefix(limit).map { $0 }
    }

    /// The open folder while it exists; one deleted meanwhile leaves Saved at its top.
    var shownFolder: CutlingFolder? { store.folder(openFolder) }

    /// The folders at the top of Saved, under their header, or nothing when there are none.
    private func folderEntries() -> [PickerEntry] {
        guard !store.folders.isEmpty else { return [] }
        let counts = store.folderCounts
        return [.header(PickerHeader(id: "folders", title: .key("Folders"), count: store.folders.count))]
            + store.folders.map { .folder(PickerFolder(folder: $0, count: counts[$0.id] ?? 0)) }
    }

    private func derive() -> (entries: [PickerEntry], savedCount: Int) {
        let open = shownFolder
        // Saved shows the open folder's cutlings, or those outside any folder; a search at the top looks through every one.
        let groups = Cutling.pinnedFirst(isSearching && open == nil ? store.cutlings : store.contents(of: open?.id))
        var pinned = filter(groups.pinned)
        var rest = filter(groups.rest)
        if isSearching, open == nil {
            // A cutling whose words answer the search follows those that hold it.
            rest += about(searchText, limit: 12, excluding: Set((pinned + rest).map(\.id)))
        }
        let saved = pinned + rest
        // Saved's count is every saved cutling's, wherever it sits, until a search narrows it.
        let savedCount = isSearching ? saved.count : store.cutlings.count
        let history = filter(store.historyCutlings)
        if !isSearching, tab == .saved, let open {
            return ([.header(PickerHeader(id: "folder", title: .text(open.name), count: saved.count))]
                + saved.map { .row(PickerRow(cutling: $0, isHistory: false, showsPin: $0.isPinned)) }, savedCount)
        }
        if !isSearching, tab == .saved, let copied = copiedText {
            let copiedValue = copied.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let suggested = about(String(copiedValue.prefix(2_000)), limit: 3, excluding: [], minWords: 2)
                .filter { $0.plainValue.trimmingCharacters(in: .whitespacesAndNewlines) != copiedValue }
            if !suggested.isEmpty {
                let ids = Set(suggested.map(\.id))
                pinned.removeAll { ids.contains($0.id) }
                rest.removeAll { ids.contains($0.id) }
                var entries: [PickerEntry] = [.header(PickerHeader(id: "suggestions", title: .key("Suggestions"), count: suggested.count,
                                                                    source: "From copied text"))]
                entries += suggested.map { .row(PickerRow(cutling: $0, isHistory: false)) }
                entries += folderEntries()
                if !pinned.isEmpty {
                    entries += [.header(PickerHeader(id: "pinned", title: .key("Pinned"), count: pinned.count))]
                        + pinned.map { .row(PickerRow(cutling: $0, isHistory: false)) }
                }
                entries += [.header(PickerHeader(id: "cutlings", title: .key("Cutlings"), count: rest.count))]
                    + rest.map { .row(PickerRow(cutling: $0, isHistory: false)) }
                return (entries, savedCount)
            }
        }
        if isSearching {
            var sections: [(PickerHeader, [PickerRow])] = []
            if !saved.isEmpty {
                sections.append((PickerHeader(id: "saved", title: .key("Saved"), count: saved.count),
                                 saved.map { PickerRow(cutling: $0, isHistory: false, showsPin: $0.isPinned) }))
            }
            if !history.isEmpty {
                sections.append((PickerHeader(id: "history", title: .key("History"), count: history.count),
                                 history.map { PickerRow(cutling: $0, isHistory: true) }))
            }
            if tab == .history { sections.reverse() }
            return (sections.flatMap { [PickerEntry.header($0.0)] + $0.1.map(PickerEntry.row) }, savedCount)
        }
        switch tab {
        case .saved:
            let folders = folderEntries()
            guard !pinned.isEmpty || !folders.isEmpty else { return (saved.map { .row(PickerRow(cutling: $0, isHistory: false)) }, savedCount) }
            let pinnedEntries: [PickerEntry] = pinned.isEmpty ? [] : [.header(PickerHeader(id: "pinned", title: .key("Pinned"), count: pinned.count))]
                + pinned.map { .row(PickerRow(cutling: $0, isHistory: false)) }
            let restEntries: [PickerEntry] = rest.isEmpty ? [] : [.header(PickerHeader(id: "cutlings", title: .key("Cutlings"), count: rest.count))]
                + rest.map { .row(PickerRow(cutling: $0, isHistory: false)) }
            return (folders + pinnedEntries + restEntries, savedCount)
        case .history:
            return (MacPickerLogic.groupedByDay(history, date: \.createdDate).enumerated().flatMap { index, group in
                [PickerEntry.header(PickerHeader(id: "day-\(group.day.timeIntervalSince1970)", title: .text(Self.dayName(group.day)),
                                                 hasClear: index == 0))]
                    + group.items.map { PickerEntry.row(PickerRow(cutling: $0, isHistory: true)) }
            }, savedCount)
        }
    }

    func rowIDs(in entries: [PickerEntry]) -> [UUID] {
        entries.compactMap(\.selectableID)
    }

    func selectedID(in entries: [PickerEntry]) -> UUID? {
        MacPickerLogic.effectiveSelection(chosen, in: rowIDs(in: entries))
    }

    private var rowsInOrder: [PickerRow] {
        entries.compactMap { if case .row(let row) = $0 { row } else { nil } }
    }

    private var selectedRow: PickerRow? {
        let entries = entries
        guard let id = selectedID(in: entries) else { return nil }
        for case .row(let row) in entries where row.cutling.id == id { return row }
        return nil
    }

    private var selectedFolder: CutlingFolder? {
        let entries = entries
        guard let id = selectedID(in: entries) else { return nil }
        for case .folder(let folder) in entries where folder.folder.id == id { return folder.folder }
        return nil
    }

    // MARK: Folders

    /// Opens a folder in place, its first row selected.
    func open(_ folder: CutlingFolder) {
        openFolder = folder.id
        chosen = nil
        previewing = nil
    }

    /// Leaves the open folder for the top of Saved, with the folder's row selected.
    func closeFolder() {
        chosen = openFolder
        openFolder = nil
        previewing = nil
    }

    /// The toolbar's Back: out of a form first, then out of a folder.
    func back() {
        if fill != nil { fillCancel() } else { closeFolder() }
    }

    /// A new folder, named in the system's alert; from a row's Move to Folder, that cutling goes in it.
    func newFolder(moving cutling: Cutling? = nil) {
        guard let name = askName(title: String(localized: "New Folder"), name: "") else { return }
        let folder = store.addFolder(named: name)
        if let cutling { store.move([cutling.id], to: folder.id) }
    }

    func rename(_ folder: CutlingFolder) {
        guard let name = askName(title: String(localized: "Rename"), name: folder.name), var current = store.folder(folder.id) else { return }
        current.name = name
        store.updateFolder(current)
    }

    func deleteFolder(_ folder: CutlingFolder) {
        let alert = NSAlert()
        alert.messageText = String(localized: "Delete “\(folder.name)”?")
        alert.informativeText = String(localized: "The cutlings in it stay in your library, outside any folder.")
        alert.addButton(withTitle: String(localized: "Delete Folder")).hasDestructiveAction = true
        alert.addButton(withTitle: String(localized: "Cancel"))
        guard run(alert) == .alertFirstButtonReturn else { return }
        if openFolder == folder.id { openFolder = nil }
        store.deleteFolder(folder.id)
    }

    func move(_ cutling: Cutling, to folder: UUID?) {
        store.move([cutling.id], to: folder)
    }

    /// Runs an alert from the picker, whose app is not the active one: without the panel's own style the alert would stand there
    /// while the keys still went to the app behind it.
    @discardableResult
    private func run(_ alert: NSAlert) -> NSApplication.ModalResponse {
        alert.window.styleMask.insert(.nonactivatingPanel)
        return alert.runModal()
    }

    /// A name typed in the system's own alert, trimmed; nil when cancelled or left empty.
    private func askName(title: String, name: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.stringValue = name
        field.placeholderString = String(localized: "Name")
        alert.accessoryView = field
        alert.addButton(withTitle: String(localized: "Done"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.window.initialFirstResponder = field
        guard run(alert) == .alertFirstButtonReturn else { return nil }
        let typed = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? nil : typed
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    static func dayName(_ day: Date) -> String { dayFormatter.string(from: day) }
    static func timeText(_ date: Date) -> String { timeFormatter.string(from: date) }

    /// True when the row has more content than its line shows, so Preview is worth offering: a picture, a line break,
    /// or more than `spec.rules.previewLongerThan` characters.
    static func previewQualifies(_ cutling: Cutling) -> Bool {
        switch cutling.kind {
        case .image: return cutling.imageFilename != nil
        case .text:
            let value = cutling.plainValue
            return value.contains("\n") || value.contains("\r") || value.count > 45
        }
    }

    // MARK: Copy and paste

    /// What Return does on a row, said on the selected row: Paste only where `handleDidPick` will paste.
    var pastes: Bool {
        surface == .pickerPanel && UserDefaults.standard.bool(forKey: "pasteDirectly") && accessTrusted
    }

    /// The access bar shows where direct paste fires from (the panel), when it is on and access is missing; never in a promo take.
    var showsAccessBar: Bool {
        if forcesAccessBar { return true }
        return surface == .pickerPanel && UserDefaults.standard.bool(forKey: "pasteDirectly") && !accessTrusted && !Self.isPromoTake
    }

    private static var isPromoTake: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-PROMO_MODE")
        #else
        false
        #endif
    }

    /// Return, a click, or ⌥Return: copies the row, or opens its blanks first.
    func activate(_ cutling: Cutling, plainOnly: Bool = false) {
        guard copied == nil else { return }
        clearArmed = false
        // What was searched for is what this cutling answers next time.
        if isSearching, cutling.kind == .text, store.cutlings.contains(where: { $0.id == cutling.id }) {
            CutlingWords.learn(searchText, for: cutling.id, in: store.listsDirectory)
        }
        switch cutling.kind {
        case .text:
            // ⌥ pastes without formatting.
            let plain = plainOnly || NSEvent.modifierFlags.contains(.option)
            // History pastes back exactly what was copied.
            if store.historyCutlings.contains(where: { $0.id == cutling.id }) {
                CutlingPasteboard.copy(cutling, plainOnly: plain)
                didPick(cutling)
            } else if cutling.fillInFields.isEmpty {
                copyText(cutling, values: [:], plainOnly: plain)
            } else {
                startFill(cutling, plainOnly: plain)
            }
        case .image:
            let pb = NSPasteboard.cutlingTarget
            pb.clearContents()
            if let filename = cutling.imageFilename,
               let image = NSImage(contentsOf: store.imagesDirectory.appendingPathComponent(filename)) {
                pb.writeObjects([image])
            }
            didPick(cutling)
        }
    }

    /// Copies a text cutling with its stamps dated and its blanks filled.
    func copyText(_ cutling: Cutling, values: [String: String], plainOnly: Bool, transient: Bool = false) {
        var clipboard: String?
        if cutling.placeholders?.usesClipboard == true {
            clipboard = NSPasteboard.general.string(forType: .string)
        }
        let filled = cutling.filled(.now(values: values, clipboard: clipboard ?? ""))
        FillInCounters.advance(after: cutling)
        CutlingPasteboard.copy(filled.cutling, plainOnly: plainOnly, transient: transient)
        didPick(cutling, cursorBack: filled.charactersAfterCursor ?? 0)
    }

    private func didPick(_ cutling: Cutling, cursorBack: Int = 0) {
        // Tell the monitor we caused this changeCount bump so it does not echo the just-picked item back into history.
        CutlingAppDelegate.pasteboardMonitor?.acknowledgeCurrentPasteboardChange()
        NotificationCenter.default.post(
            name: .cutlingDidPickFromPicker,
            object: nil,
            userInfo: ["cutlingID": cutling.id.uuidString, "cursorBack": cursorBack]
        )
        previewing = nil
        // The panel has hidden itself; the menu bar popover says Copied, then closes.
        guard surface == .popover else { return }
        copied = cutling.id
        Task { @MainActor in
            try? await Task.sleep(for: Self.copiedHold)
            copied = nil
            AppActivationManager.shared.dismissMenuBarPopover()
        }
    }

    // MARK: Row actions

    /// Free limit (Mac App Store build): the unlock window opens in place of a dead end, and `then` runs once unlocked.
    private func unlockFirst(icon: String? = nil, then: @escaping () -> Void) {
        if store.needsUnlock {
            MacUnlockWindow.shared.show(MacUnlockWaiting(icon: icon, onUnlocked: then), surface: surface)
        } else {
            then()
        }
    }

    /// The add window opens after Continue when the unlock came first, so nothing typed is lost.
    func openAddWindow(_ id: String) {
        let open = { [self] in
            AppActivationManager.shared.showWindow(source: surface) { doors.openWindow(id) }
        }
        if store.needsUnlock {
            MacUnlockWindow.shared.show(MacUnlockWaiting(onContinue: open), surface: surface)
        } else {
            open()
        }
    }

    func edit(_ cutling: Cutling) {
        AppActivationManager.shared.showWindow(source: surface) { [doors] in doors.openEditor(cutling.id) }
    }

    func duplicate(_ cutling: Cutling) {
        unlockFirst(icon: cutling.icon) { [self, store] in
            guard !store.duplicate(cutling) else { return }
            // Refused: a count or character cap, or a picture whose file is gone. The panel has no alert of its own.
            let alert = NSAlert()
            if let reason = store.canAdd(cutling).reason {
                alert.messageText = String(localized: "Limit Reached")
                alert.informativeText = reason
            } else {
                alert.messageText = String(localized: "Couldn't Read Image")
                alert.informativeText = String(localized: "The picture for this cutling is missing, so nothing was copied.")
            }
            run(alert)
        }
    }

    func saveFromHistory(_ cutling: Cutling) {
        unlockFirst(icon: cutling.icon) { [self, store] in
            switch store.promoteHistoryToSaved(cutling.id) {
            case .saved: break
            case .shortened:
                // A copy longer than a cutling holds was saved cut to fit: the panel has no toast, so an alert says so.
                let alert = NSAlert()
                alert.messageText = String(localized: "Added · shortened to fit")
                run(alert)
            case .refused:
                let alert = NSAlert()
                alert.messageText = String(localized: "Limit Reached")
                alert.informativeText = store.canAdd(cutling).reason ?? ""
                run(alert)
            }
        }
    }

    func togglePin(_ cutling: Cutling) {
        store.setPinned(!cutling.isPinned, for: [cutling.id])
    }

    /// Delete moves a saved cutling to Recently Deleted (and arms that tip); on History it removes the copy.
    /// The selection goes to the next row.
    func remove(_ cutling: Cutling, isHistory: Bool) {
        let ids = rowIDs(in: entries)
        let wasSelected = selectedID(in: entries) == cutling.id
        if wasSelected { chosen = MacPickerLogic.selection(afterRemoving: cutling.id, from: ids) }
        if previewing == cutling.id { previewing = nil }
        if isHistory {
            store.deleteHistory(cutling.id)
        } else {
            store.delete(cutling)
            RecentlyDeletedButtonTip.hasDeletedCutlings = true
        }
    }

    func saveImageToDisk(_ cutling: Cutling) {
        guard cutling.kind == .image,
              let filename = cutling.imageFilename,
              let data = store.loadImageData(named: filename)
        else { return }
        let suggested = cutling.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = suggested.isEmpty ? "Cutling" : suggested
        // Defer to the next runloop tick so the menu or popover finishes dismissing before a modal panel can open.
        DispatchQueue.main.async {
            _ = ImageSaveService.shared.save(data: data, suggestedName: base)
        }
    }

    // MARK: Commands (the More and + menus)

    func showSettings() {
        AppActivationManager.shared.showWindow(source: surface) { [doors] in doors.openSettings() }
    }

    func showRecentlyDeleted() {
        AppActivationManager.shared.showWindow(source: surface) { [doors] in doors.openWindow(RecentlyDeletedWindow.id) }
    }

    func showHelp() {
        if let url = URL(string: "https://cutling.matsuokengo.com") { NSWorkspace.shared.open(url) }
    }

    /// Clear History asks once: the first press arms it, the second clears.
    func pressClearHistory() {
        guard !store.historyCutlings.isEmpty else { return }
        if clearArmed {
            clearArmed = false
            store.clearHistory()
        } else {
            clearArmed = true
        }
    }

    func grantAccess() {
        PasteService.shared.requestTrustIfNeeded()
        PasteService.shared.openAccessibilitySettings()
    }

    func choose(_ tab: MacPickerTab) {
        guard self.tab != tab else { return }
        self.tab = tab
        chosen = nil
        clearArmed = false
        previewing = nil
    }

    // MARK: Fill-in

    func startFill(_ cutling: Cutling, plainOnly: Bool, values initial: [String: String] = [:]) {
        let template = cutling.placeholders
        var session = FillSession(cutling: cutling, plainOnly: plainOnly, fields: template?.liveFields(initial) ?? cutling.fillInFields, values: initial)
        // A cutling whose only blanks are Shortcut results pastes when they answer: the pick was its Return.
        session.finishWhenRun = session.fields.allSatisfy { $0.shortcut != nil }
        // A choice field starts on its first option, so Return alone takes it.
        for field in session.fields where session.values[field.key] == nil && field.options.count > 1 {
            session.values[field.key] = field.options[0]
        }
        // The clock's dates are listed at once; what the copied text holds is read in the same breath and fills untouched blanks.
        for field in session.fields {
            let rows = FillInSuggestions.rows(for: field, candidates: [])
            if !rows.isEmpty { session.suggestions[field.key] = rows }
        }
        fill = session
        previewing = nil
        beginReading(cutling)
        refreshLiveFields()
        runShortcuts()
    }

    /// The person typed (or picked a recent value): the blank's value is theirs now.
    func setFillText(_ text: String) {
        guard var session = fill else { return }
        session.values[session.field.key] = text
        session.suggested.remove(session.field.key)
        fill = session
        refreshLiveFields()
    }

    /// A suggestion row chosen or walked to: written into the field, and not remembered unless typed over.
    func setFillSuggestion(_ value: String) {
        guard var session = fill else { return }
        let isSuggestion = session.suggestions[session.field.key]?.contains { $0.value == value } == true
        session.values[session.field.key] = value
        if isSuggestion { session.suggested.insert(session.field.key) } else { session.suggested.remove(session.field.key) }
        fill = session
        refreshLiveFields()
    }

    func fillGo(_ step: Int) {
        guard var session = fill else { return }
        session.step = max(0, min(session.fields.count - 1, session.step + step))
        fill = session
    }

    func fillJump(to index: Int) {
        guard var session = fill, session.fields.indices.contains(index) else { return }
        session.step = index
        fill = session
    }

    /// Return: takes the blank and moves on; on the last, finishes.
    func fillAdvance() {
        // A Shortcut result reads the blank just left: it runs now.
        runShortcuts()
        guard let session = fill else { return }
        guard session.isSmart else {
            if session.isLast { fillFinish() } else { fillGo(1) }
            return
        }
        // With suggestions Return pastes when nothing is empty, and otherwise goes to the next empty blank.
        if let next = FillInSuggestions.nextEmptyBlank(fields: session.fields, values: session.values, after: session.step) {
            fillJump(to: next)
        } else {
            fillFinish()
        }
    }

    /// ↑ ↓ walk the options and saved values of the blank and write the one under them into the field.
    func fillWalk(_ step: Int) {
        guard let session = fill,
              let next = MacPickerLogic.choice(after: session.text, step: step, in: session.listed)
        else { return }
        setFillSuggestion(next)
    }

    func fillFinish() {
        guard !waitForShortcuts(), let session = fill else { return }
        // An empty blank takes its default.
        var out = session.values
        for field in session.fields where (out[field.key] ?? "").isEmpty {
            out[field.key] = field.options.first ?? ""
        }
        FillInMemory.remember(out.filter { !session.suggested.contains($0.key) })
        fill = nil
        copyText(session.cutling, values: out, plainOnly: session.plainOnly, transient: !session.suggested.isEmpty)
    }

    func fillCancel() {
        fill = nil
        SavedFillIn.clear()
    }

    // MARK: Keys

    /// The keyboard the picker answers to (spec `keys`). True when the key was used.
    @discardableResult
    func handle(_ event: NSEvent) -> Bool {
        // An input method composing in the field owns Return, arrows, Tab and Esc until it commits.
        if (hostWindow?.firstResponder as? NSTextView)?.hasMarkedText() == true { return false }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
        let command = flags.contains(.command)
        switch event.keyCode {
        case 53: return escape()
        case 36, 76:
            if fill != nil { command ? fillFinish() : fillAdvance(); return true }
            if let folder = selectedFolder { open(folder); return true }
            guard let row = selectedRow else { return true }
            activate(row.cutling, plainOnly: flags.contains(.option))
            return true
        case 48 where fill != nil:
            fillGo(flags.contains(.shift) ? -1 : 1)
            return true
        case 125, 126:
            guard flags.isDisjoint(with: [.command, .option, .control]) else { return false }
            let step = event.keyCode == 125 ? 1 : -1
            if fill != nil { fillWalk(step) } else { moveSelection(step) }
            return true
        case 51 where command && fill == nil:
            guard let row = selectedRow else { return true }
            remove(row.cutling, isHistory: row.isHistory)
            return true
        default: break
        }
        guard command, !flags.contains(.control) else { return false }
        let shift = flags.contains(.shift)
        switch key {
        case "q": NSApp.terminate(nil); return true
        case ",": showSettings(); return true
        case "n": openAddWindow(shift ? Self.addImageWindow : Self.addTextWindow); return true
        default: break
        }
        guard fill == nil else { return false }
        // ⌘[ leaves an open folder, as Back does in Finder.
        if key == "[", !shift, shownFolder != nil { closeFolder(); return true }
        // ⌘1 to ⌘9 act on the first nine rows, as in Raycast and Maccy; ⌥⌘1 and ⌥⌘2 change scope.
        if !shift, !flags.contains(.option), let at = MacPickerLogic.rowIndex(forDigit: key) {
            let rows = rowsInOrder
            if rows.indices.contains(at) { activate(rows[at].cutling) }
            return true
        }
        if flags.contains(.option), !shift, key == "1" || key == "2" {
            choose(key == "1" ? .saved : .history)
            return true
        }
        switch (key, shift) {
        case ("y", false): togglePreview(); return true
        case ("p", true):
            if let row = selectedRow, !row.isHistory { togglePin(row.cutling) }
            return true
        case ("s", false):
            if let row = selectedRow, row.isHistory { saveFromHistory(row.cutling) }
            return true
        case ("e", false):
            if let row = selectedRow, !row.isHistory { edit(row.cutling) }
            return true
        case ("d", false):
            if let row = selectedRow, !row.isHistory { duplicate(row.cutling) }
            return true
        default: return false
        }
    }

    private func escape() -> Bool {
        if fill != nil { fillCancel(); return true }
        if previewing != nil { previewing = nil; return true }
        if clearArmed { clearArmed = false; return true }
        if !searchText.isEmpty { searchText = ""; return true }
        if shownFolder != nil { closeFolder(); return true }
        return false
    }

    func moveSelection(_ step: Int) {
        let entries = entries
        let ids = rowIDs(in: entries)
        guard let current = selectedID(in: entries), let at = ids.firstIndex(of: current) else { return }
        let next = ids[MacPickerLogic.moved(at, by: step, count: ids.count)]
        chosen = next
        // The preview follows the selection while it qualifies, and closes when it does not.
        if previewing != nil {
            if let row = selectedRow, Self.previewQualifies(row.cutling) { previewing = next } else { previewing = nil }
        }
    }

    /// Preview from a row's button or menu: that row is selected and its preview opens, or closes if it was open.
    func preview(_ cutling: Cutling) {
        guard !tourActive else { return }
        chosen = cutling.id
        previewing = previewing == cutling.id ? nil : cutling.id
    }

    func togglePreview() {
        guard !tourActive else { return }
        if previewing != nil { previewing = nil; return }
        if let row = selectedRow, Self.previewQualifies(row.cutling) { previewing = row.cutling.id }
    }

    // MARK: Debug captures

    #if DEBUG
    /// `-SNAPSHOT_QUERY <text>`, `-SNAPSHOT_SELECT <n>`, `-SNAPSHOT_PREVIEW`, `-SNAPSHOT_ACCESS_BAR`, `-SNAPSHOT_CLEAR_ARMED`,
    /// `-SNAPSHOT_COPIED`, `-SNAPSHOT_PICKER_TAB history`, `-SNAPSHOT_OPEN_FOLDER YES` (with `-SNAPSHOT_FOLDERS`): the state a capture shows, with no pointer or key from the owner.
    private func applyDebugSwitches() {
        guard CutlingStore.isMacSnapshotMode else { return }
        let args = ProcessInfo.processInfo.arguments
        let defaults = UserDefaults.standard
        if defaults.string(forKey: "SNAPSHOT_PICKER_TAB") == "history" { tab = .history }
        if defaults.bool(forKey: "SNAPSHOT_OPEN_FOLDER"), let first = store.folders.first { open(first) }
        if let query = defaults.string(forKey: "SNAPSHOT_QUERY") { searchText = query }
        forcesAccessBar = args.contains("-SNAPSHOT_ACCESS_BAR")
        clearArmed = args.contains("-SNAPSHOT_CLEAR_ARMED")
    }

    /// Runs after the seed is in: the switches that need rows.
    func applyDebugSelection() {
        guard CutlingStore.isMacSnapshotMode else { return }
        let args = ProcessInfo.processInfo.arguments
        let entries = entries
        let ids = rowIDs(in: entries)
        if let n = UserDefaults.standard.string(forKey: "SNAPSHOT_SELECT").flatMap(Int.init), ids.indices.contains(n) { chosen = ids[n] }
        if args.contains("-SNAPSHOT_PREVIEW"), let id = selectedID(in: entries) { previewing = id }
        if args.contains("-SNAPSHOT_TIME_ENTRIES") {
            // The list's derivation runs on every state change (arrow key, hover-free): time it for the rows now in the store.
            for query in ["", "alex"] {
                searchText = query
                let clock = ContinuousClock()
                let runs = 20
                // Uncached: what a change to the list (a keystroke in the search, a new copy) costs; an arrow key costs the cached read.
                let took = clock.measure { for _ in 0..<runs { self.cached = nil; _ = self.entries } }
                let cachedTook = clock.measure { for _ in 0..<runs { _ = self.entries } }
                FileHandle.standardError.write(Data("PICKERKEYS cached read: \(Double(cachedTook.components.attoseconds) / 1e15 / Double(runs)) ms each\n".utf8))
                let ms = Double(took.components.attoseconds) / 1e15 / Double(runs) + Double(took.components.seconds) * 1000 / Double(runs)
                FileHandle.standardError.write(Data("PICKERKEYS entries for \(store.cutlings.count) cutlings, search \"\(query)\": \(String(format: "%.2f", ms)) ms each\n".utf8))
            }
            searchText = ""
        }
        if args.contains("-SNAPSHOT_COPIED"), let id = selectedID(in: entries) { copied = id }
    }


    /// `-SNAPSHOT_KEYS "down down return"` sends those keys through the app's own event path (so the key monitor sees them)
    /// to the picker window, and writes the picker's state after each one to stderr as `PICKERKEYS` lines. Tokens: down, up,
    /// return, tab, esc, delete, `wait` (3 s), `type:abc`, and modifiers as in `cmd+y`, `shift+cmd+p`, `opt+return`.
    /// A film take sets its own rhythm: `pace:180` types each letter of a `type:` 180 ms apart, as a person types,
    /// `gap:900` waits 900 ms after each token instead of 400, and `pause:1500` holds 1.5 s once.
    func runDebugKeys() async {
        guard CutlingStore.isMacSnapshotMode, let spec = UserDefaults.standard.string(forKey: "SNAPSHOT_KEYS") else { return }
        func log(_ line: String) { FileHandle.standardError.write(Data(("PICKERKEYS " + line + "\n").utf8)) }
        log("accessibility trusted=\(PasteService.shared.isTrusted) pasteDirectly=\(UserDefaults.standard.bool(forKey: "pasteDirectly")) surface=\(surface)")
        try? await Task.sleep(for: .seconds(2))
        let codes: [String: (UInt16, String)] = ["down": (125, "\u{F701}"), "up": (126, "\u{F700}"), "return": (36, "\r"), "tab": (48, "\t"),
                                               "esc": (53, "\u{1B}"), "delete": (51, "\u{7F}")]
        func send(_ code: UInt16, _ chars: String, _ flags: NSEvent.ModifierFlags) {
            guard let window = hostWindow,
                  let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                               windowNumber: window.windowNumber, context: nil, characters: chars, charactersIgnoringModifiers: chars,
                                               isARepeat: false, keyCode: code) else { return }
            NSApp.sendEvent(event)
        }
        let letters: [Character: UInt16] = ["1": 18, "2": 19, "y": 16, "p": 35, "s": 1, "d": 2, "e": 14, ",": 43, "n": 45]
        var pace = 0, gap = 400
        for token in spec.split(separator: " ").map(String.init) {
            if let ms = token.split(separator: ":").last.flatMap({ Int($0) }), token.hasPrefix("pace:") || token.hasPrefix("gap:") || token.hasPrefix("pause:") {
                if token.hasPrefix("pace:") { pace = ms } else if token.hasPrefix("gap:") { gap = ms } else { try? await Task.sleep(for: .milliseconds(ms)) }
                log(token)
                continue
            }
            if token == "wait" {
                // A pause for a capture of the state so far.
                try? await Task.sleep(for: .seconds(3))
                continue
            }
            if token.hasPrefix("type:") {
                // A snapshot run never makes the panel key (the owner's focus stays where it is), so a typed key event
                // reaches no field: each letter goes into the field the way typing puts it there, the blank's when a
                // fill-in is open (replacing a suggestion, as the first key does), else the search.
                for ch in token.dropFirst(5) {
                    if let session = fill {
                        let typed = session.suggested.contains(session.field.key) ? "" : (session.values[session.field.key] ?? "")
                        setFillText(typed + String(ch))
                    } else {
                        searchText.append(ch)
                    }
                    if pace > 0 { try? await Task.sleep(for: .milliseconds(pace)) }
                }
            } else {
                var flags: NSEvent.ModifierFlags = []
                var name = token
                while let plus = name.firstIndex(of: "+") {
                    switch name[..<plus] {
                    case "cmd": flags.insert(.command)
                    case "shift": flags.insert(.shift)
                    case "opt": flags.insert(.option)
                    default: break
                    }
                    name = String(name[name.index(after: plus)...])
                }
                if let (code, chars) = codes[name] { send(code, chars, flags) }
                else if let ch = name.first, let code = letters[ch] { send(code, name, flags) }
            }
            try? await Task.sleep(for: .milliseconds(gap))
            let entries = entries
            let selected = selectedID(in: entries).flatMap { id in entries.compactMap { e -> String? in if case .row(let r) = e, r.cutling.id == id { r.cutling.name } else { nil } }.first }
            log("\(token) | tab=\(tab) search=\"\(searchText)\" selected=\(selected ?? "-") preview=\(previewing != nil) armed=\(clearArmed) copied=\(copied != nil) fill=\(fill.map { "\($0.step + 1)/\($0.fields.count) text=\($0.text)" } ?? "-") clipboard=\(NSPasteboard.cutlingTarget.string(forType: .string) ?? "-") saved=\(store.cutlings.count) history=\(store.historyCutlings.count)")
        }
    }

    /// `-SNAPSHOT_SCREEN fillin`: the first cutling with blanks, filled the way a person would.
    func snapshotFill() -> Cutling? {
        guard let cutling = suggestSeedCutling() ?? store.cutlings.first(where: { !$0.fillInFields.isEmpty }) else { return nil }
        let seeded = ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_SUGGEST") || ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_FILL_CUTLING")
        if let id = UserDefaults.standard.string(forKey: "SNAPSHOT_FRONT") { noteFront(NSRunningApplication.runningApplications(withBundleIdentifier: id).first) }
        let values = seeded ? [:] : Dictionary(uniqueKeysWithValues: cutling.fillInFields.map { ($0.key, $0.options.last ?? "Sarah") })
        startFill(cutling, plainOnly: false, values: values)
        applyDebugSuggestions()
        return cutling
    }
    #endif
}
#endif
