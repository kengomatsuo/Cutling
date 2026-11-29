//
//  MacPickerView.swift
//  Cutling: menu-bar popover content
//

#if os(macOS)
import SwiftUI
import AppKit
import TipKit
import UniformTypeIdentifiers

enum MacPickerTab: Hashable {
    case saved
    case history
}

struct MacPickerView: View {
    @EnvironmentObject var store: CutlingStore
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    /// Which surface is hosting this picker (menu-bar popover vs. floating
    /// hotkey panel). Forwarded to `AppActivationManager.showWindow(source:_:)`
    /// so a save in the add/edit window re-presents the same surface.
    @Environment(\.macWindowSurface) private var surface
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @State private var searchText = ""
    @State private var tab: MacPickerTab = {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "SNAPSHOT_PICKER_TAB") == "history" { return .history }
        #endif
        return .saved
    }()
    @State private var isAccessibilityTrusted: Bool = PasteService.shared.isTrusted
    @State private var trustCheckTimer: Timer?
    @FocusState private var searchFieldFocused: Bool
    /// A cutling whose blanks are being filled before it is copied or pasted.
    @State private var filling: (cutling: Cutling, plainOnly: Bool)?
    /// Values a screenshot run shows typed into the fill-in form.
    @State private var snapshotFillValues: [String: String] = [:]
    @AppStorage("captureClipboardHistory") private var captureClipboardHistory = true

    /// Ordered, single-track tour through every control in the popover.
    /// TipKit's `TipGroup(.ordered)` returns the next eligible tip via
    /// `currentTip` and only advances after the current one invalidates
    /// (the user closes it). ClearHistoryTip is parameter-gated and is
    /// transparently skipped until the user is on the History tab with
    /// at least one row (the Clear button only mounts then).
    private let tipGroup = TipGroup(.ordered) {
        SavedTabTip()
        HistoryTabTip()
        ClearHistoryTip()
        AddButtonTip()
        SettingsButtonTip()
    }

    /// Standalone tip that fires the first time a saved cutling lands in
    /// Recently Deleted. Lives outside the ordered tour because pointing
    /// at an empty list on day-one onboarding made it feel like padding.
    private let recentlyDeletedTip = RecentlyDeletedButtonTip()

    private var filteredSaved: [Cutling] {
        filter(Cutling.pinnedOrdered(store.cutlings))
    }

    private var filteredHistory: [Cutling] {
        filter(store.historyCutlings)
    }

    /// True while any tour tip is currently displayed. Row hover popovers
    /// are suppressed during this window because SwiftUI gives a window
    /// only one popover slot and the hover preview was racing the
    /// `.popoverTip` anchored to footer/tab controls.
    private var tourActive: Bool { tipGroup.currentTip != nil }

    private func filter(_ list: [Cutling]) -> [Cutling] {
        guard !searchText.isEmpty else { return list }
        let q = searchText.lowercased()
        return list.filter {
            $0.name.lowercased().contains(q) || $0.plainValue.lowercased().contains(q)
        }
    }

    /// When the search field has text, the picker switches to a unified
    /// "find anywhere" layout: tabs are hidden and matches from both
    /// Saved and History are shown together in two labelled sections.
    private var searchActive: Bool { !searchText.isEmpty }

    /// Fixed content-area height. The popover is always sized to hold a
    /// full list so the host NSWindow never resizes as rows come and go.
    private let contentHeight: CGFloat = 420

    /// Rendered height of `tabBar`: text(12) + vertical padding 4*2 = 22pt
    /// for the pill, plus the HStack's `.padding(.bottom, 4)` = 26pt total.
    /// Used to donate that space to the content area while searching so
    /// the popover doesn't visibly change size.
    private let tabBarHeight: CGFloat = 26

    #if DEBUG
    /// Screenshot runs: open the window -SNAPSHOT_SCREEN names, then step aside.
    private func runSnapshotDriver() async {
        guard CutlingStore.isMacSnapshotMode else { return }
        try? await Task.sleep(for: .seconds(0.5))
        switch UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") {
        case "editor":
            if let first = store.cutlings.first { openWindow(id: "editCutling", value: first.id) }
        case "settings":
            openSettings()
        case "fillin":
            // The picker itself, on the first cutling with blanks, filled in the way a person would.
            guard let cutling = store.cutlings.first(where: { !$0.fillInFields.isEmpty }) else { return }
            snapshotFillValues = Dictionary(uniqueKeysWithValues: cutling.fillInFields.map { field in
                (field.key, field.options.last ?? "Sarah")
            })
            filling = (cutling, false)
            await parkWindowsForCapture()
            // -SNAPSHOT_FILL_COPY: after the capture, finish the form as Return does, so a walk can paste the result.
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_FILL_COPY") {
                try? await Task.sleep(for: .seconds(4))
                filling = nil
                copyText(cutling, values: snapshotFillValues, plainOnly: false)
            }
            return
        default:
            return
        }
        CutlingPickerController.shared.hide()
        await parkWindowsForCapture()
    }

    /// Never holds keyboard focus (the owner may be typing elsewhere), and sits below the desktop
    /// picture: the window still draws, and screencapture -l still reads it, but it never covers
    /// the owner's work.
    private func parkWindowsForCapture() async {
        try? await Task.sleep(for: .seconds(1))
        NSApp.deactivate()
        let belowDesktop = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        for window in NSApp.windows where window.isVisible {
            window.level = belowDesktop
            window.orderFrontRegardless()
        }
    }
    #endif

    var body: some View {
        VStack(spacing: 0) {
            header
            if !searchActive && filling == nil {
                tabBar
            }
            Divider()
            // During search the tab bar is gone; donate its vertical space
            // to the content so the total popover height stays constant
            // (no NSWindow resize when search activates or deactivates).
            Group {
                if let filling {
                    FillInForm(
                        cutling: filling.cutling,
                        actionTitle: surface == .pickerPanel && pasteDirectly ? "Paste Filled Text" : "Copy",
                        initialValues: snapshotFillValues
                    ) { values in
                        self.filling = nil
                        copyText(filling.cutling, values: values, plainOnly: filling.plainOnly)
                    } onCancel: {
                        self.filling = nil
                    }
                } else {
                    content
                }
            }
            .frame(height: contentHeight + (searchActive || filling != nil ? tabBarHeight : 0))
            // Banner only matters in the floating picker panel: direct-paste
            // fires from there, not from the menu-bar popover (see
            // PickerPanel.handleDidPick where `cameFromPanel` gates the post).
            // And only when the user has opted in to direct-paste and the
            // permission is still missing.
            if surface == .pickerPanel && pasteDirectly && !isAccessibilityTrusted && !Self.isPromoTake {
                accessibilityBanner
            }
            Divider()
            footer
        }
        .background(.background)
        .background(MenuBarPopoverWindowAccessor())
        .onAppear(perform: handleAppear)
        .onDisappear(perform: handleDisappear)
        #if DEBUG
        .task { await runSnapshotDriver() }
        .onReceive(PromoTakeDirector.shared.$requestedTab) { requested in
            if let requested { tab = requested }
        }
        #endif
        .onChange(of: tab) { _, newTab in
            syncClearHistoryGate(forTab: newTab)
        }
        .onChange(of: store.historyCutlings.count) { _, _ in
            syncClearHistoryGate(forTab: tab)
        }
        // When the carousel reaches the History tip, programmatically
        // switch to the History tab so the user can actually see what
        // the tip is describing.
        .onChange(of: tipGroup.currentTip is HistoryTabTip) { _, isHistory in
            if isHistory { tab = .history }
        }
    }

    private func handleAppear() {
        isAccessibilityTrusted = PasteService.shared.isTrusted
        // Poll while the picker is visible so the banner disappears
        // the moment the user grants access in System Settings.
        trustCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { _ in
            Task { @MainActor in
                isAccessibilityTrusted = PasteService.shared.isTrusted
            }
        }
        syncClearHistoryGate(forTab: tab)
    }

    private func handleDisappear() {
        trustCheckTimer?.invalidate()
        trustCheckTimer = nil
    }

    /// Sync the @Parameter gate so the ordered carousel skips Clear
    /// History when the button isn't mounted (i.e. not on history tab,
    /// or history is empty).
    private func syncClearHistoryGate(forTab tab: MacPickerTab) {
        ClearHistoryTip.canShow = tab == .history && !store.historyCutlings.isEmpty
    }

    /// Promo takes run a debug build macOS hasn't trusted; the footer would mislead.
    private static var isPromoTake: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-PROMO_MODE")
        #else
        false
        #endif
    }

    private var accessibilityBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 11))
            Text("Direct paste needs Accessibility access.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Button("Grant…") {
                PasteService.shared.requestTrustIfNeeded()
                PasteService.shared.openAccessibilitySettings()
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.tint)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(.background.tertiary)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            TextField("Search cutlings", text: $searchText)
                .textFieldStyle(.plain)
                .focused($searchFieldFocused)
                .onAppear {
                    // Defer to the next runloop tick so the host NSWindow
                    // (menu-bar popover or floating panel) is key by the
                    // time we assign @FocusState. Otherwise focus is
                    // dropped on the floor for the panel surface.
                    DispatchQueue.main.async {
                        searchFieldFocused = true
                    }
                }
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton(.saved, title: "Saved", count: filteredSaved.count)
            tabButton(.history, title: "History", count: nil)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private func tabButton(_ value: MacPickerTab, title: LocalizedStringKey, count: Int?) -> some View {
        let button = Button {
            tab = value
        } label: {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                if let count {
                    Text("\(count)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tab == value ? Color.brandGreen.opacity(0.2) : Color.clear)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)

        // Each tab gets its own tip anchored to the corresponding pill.
        // The ordered carousel guarantees Saved comes before History.
        if value == .saved, tipGroup.currentTip is SavedTabTip {
            button.popoverTip(tipGroup.currentTip, arrowEdge: .top)
        } else if value == .history, tipGroup.currentTip is HistoryTabTip {
            button.popoverTip(tipGroup.currentTip, arrowEdge: .top)
        } else {
            button
        }
    }

    @ViewBuilder
    private var content: some View {
        if searchActive {
            searchResultsContent
        } else {
            singleSectionContent
        }
    }

    @ViewBuilder
    private var singleSectionContent: some View {
        let items = tab == .saved ? filteredSaved : filteredHistory
        if items.isEmpty {
            emptyState
        } else {
            let groups = Cutling.pinnedFirst(items)
            ScrollView {
                LazyVStack(spacing: 0) {
                    if tab == .saved && !groups.pinned.isEmpty {
                        sectionHeader("Pinned", count: groups.pinned.count)
                        ForEach(groups.pinned) { cutlingRow($0, isHistory: false, isLast: $0.id == groups.pinned.last?.id) }
                        sectionHeader("Cutlings", count: groups.rest.count)
                        ForEach(groups.rest) { cutlingRow($0, isHistory: false, isLast: $0.id == groups.rest.last?.id) }
                    } else {
                        ForEach(items) { cutling in
                            cutlingRow(cutling, isHistory: tab == .history, isLast: cutling.id == items.last?.id)
                        }
                    }
                }
            }
        }
    }

    /// "Find anywhere" layout used while the search field has text. Shows
    /// matching Saved and History rows together with section headers, so
    /// the user doesn't have to think about which tab their hit lives on.
    @ViewBuilder
    private var searchResultsContent: some View {
        let saved = filteredSaved
        let history = filteredHistory
        if saved.isEmpty && history.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    if !saved.isEmpty {
                        Section(header: sectionHeader("Saved", count: saved.count)) {
                            ForEach(saved) { cutling in
                                cutlingRow(cutling, isHistory: false, isLast: cutling.id == saved.last?.id)
                            }
                        }
                    }
                    if !history.isEmpty {
                        Section(header: sectionHeader("History", count: history.count)) {
                            ForEach(history) { cutling in
                                cutlingRow(cutling, isHistory: true, isLast: cutling.id == history.last?.id)
                            }
                        }
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: LocalizedStringKey, count: Int) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("\(count)")
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.tertiary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary)
    }

    @ViewBuilder
    /// `isLast`: the list's last row draws no separator under it, as macOS lists do.
    private func cutlingRow(_ cutling: Cutling, isHistory: Bool, isLast: Bool) -> some View {
        VStack(spacing: 0) {
            MacPickerRow(cutling: cutling, compact: isHistory, tourActive: tourActive) {
                copy(cutling)
            } onPromote: {
                saveFromHistory(cutling)
            } onDelete: {
                if isHistory {
                    store.deleteHistory(cutling.id)
                } else {
                    store.delete(cutling)
                    RecentlyDeletedButtonTip.hasDeletedCutlings = true
                }
            } onSaveImageToDisk: {
                saveImageToDisk(cutling)
            }
            .contextMenu {
                Button("Copy") { copy(cutling) }
                if cutling.textFormat == .rich {
                    Button("Copy as Plain Text") { copy(cutling, plainOnly: true) }
                }
                if !isHistory {
                    if cutling.isPinned {
                        Button("Unpin") { store.setPinned(false, for: [cutling.id]) }
                    } else {
                        Button("Pin") { store.setPinned(true, for: [cutling.id]) }
                    }
                }
                if cutling.kind == .image {
                    Button("Save as File\u{2026}") {
                        saveImageToDisk(cutling)
                    }
                }
                if !isHistory {
                    Button("Edit\u{2026}") {
                        AppActivationManager.shared.showWindow(source: surface) {
                            openWindow(id: "editCutling", value: cutling.id)
                        }
                    }
                    Button("Duplicate") {
                        duplicate(cutling)
                    }
                }
                if isHistory {
                    Button("Save as Cutling") {
                        saveFromHistory(cutling)
                    }
                }
                Divider()
                Button(role: .destructive) {
                    if isHistory {
                        store.deleteHistory(cutling.id)
                    } else {
                        store.delete(cutling)
                        RecentlyDeletedButtonTip.hasDeletedCutlings = true
                    }
                } label: {
                    Text(isHistory ? "Remove from History" : "Delete")
                        .foregroundStyle(.red)
                }
            }
            if !isLast {
                Divider().padding(.leading, 42)
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        Group {
            if searchActive {
                ContentUnavailableView.search(text: searchText)
            } else {
                switch tab {
                case .saved:
                    ContentUnavailableView(
                        "No saved cutlings yet",
                        systemImage: "tray"
                    )
                case .history:
                    ContentUnavailableView(
                        captureClipboardHistory
                            ? "Copy something to see it here"
                            : "Clipboard history is off. Enable it in Settings.",
                        systemImage: "clock"
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Menu {
                Button {
                    openAddWindow("addText")
                } label: {
                    Label("New Text Cutling", systemImage: "doc.text")
                }
                Button {
                    openAddWindow("addImage")
                } label: {
                    Label("New Image Cutling", systemImage: "photo")
                }
            } label: {
                Image(systemName: "plus")
            }
            // .buttonStyle(.plain) on the Menu strips the borderless-button
            // chrome's extra horizontal padding so the + matches the other
            // icon buttons in the footer instead of dominating them.
            .menuStyle(.borderlessButton)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("New Cutling")
            .popoverTip(tipGroup.currentTip is AddButtonTip ? tipGroup.currentTip : nil, arrowEdge: .bottom)

            Button {
                AppActivationManager.shared.showWindow {
                    openSettings()
                }
            } label: {
                Image(systemName: "gear")
            }
            .buttonStyle(.plain)
            .help("Settings")
            .popoverTip(tipGroup.currentTip is SettingsButtonTip ? tipGroup.currentTip : nil, arrowEdge: .bottom)

            Button {
                NotificationCenter.default.post(name: .cutlingShowRecentlyDeleted, object: nil)
                AppActivationManager.shared.showWindow {
                    openSettings()
                }
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.plain)
            .help("Recently Deleted")
            .popoverTip(recentlyDeletedTip, arrowEdge: .bottom)

            Button {
                if let url = URL(string: "https://cutling.matsuokengo.com") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Image(systemName: "questionmark.circle")
            }
            .buttonStyle(.plain)
            .help("Help")
            
            #if DEBUG
            if !CutlingStore.isMacSnapshotMode {
                Text("DEBUG")
            }
            #endif

            Spacer()

            if tab == .history && !store.historyCutlings.isEmpty {
                Button {
                    store.clearHistory()
                } label: {
                    Text("Clear History")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .popoverTip(tipGroup.currentTip is ClearHistoryTip ? tipGroup.currentTip : nil, arrowEdge: .bottom)
            }

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.plain)
            .help("Quit Cutling")
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.background.secondary)
    }

    // MARK: Free limit

    /// At the free limit (Mac App Store build) the unlock window opens in place of a dead end, and `then` runs once the
    /// person has unlocked; below it, `then` runs now.
    private func unlockFirst(icon: String? = nil, then: @escaping () -> Void) {
        if store.needsUnlock {
            MacUnlockWindow.shared.show(MacUnlockWaiting(icon: icon, onUnlocked: then), surface: surface)
        } else {
            then()
        }
    }

    /// The + menu: the add window opens after Continue when the unlock came first, so nothing typed is lost.
    private func openAddWindow(_ id: String) {
        let open = {
            AppActivationManager.shared.showWindow(source: surface) { openWindow(id: id) }
        }
        if store.needsUnlock {
            MacUnlockWindow.shared.show(MacUnlockWaiting(onContinue: open), surface: surface)
        } else {
            open()
        }
    }

    private func duplicate(_ cutling: Cutling) {
        unlockFirst(icon: cutling.icon) { store.duplicate(cutling) }
    }

    private func saveFromHistory(_ cutling: Cutling) {
        unlockFirst(icon: cutling.icon) { _ = store.promoteHistoryToSaved(cutling.id) }
    }

    private func copy(_ cutling: Cutling, plainOnly: Bool = false) {
        switch cutling.kind {
        case .text:
            // ⌥-click pastes without formatting.
            let plain = plainOnly || NSEvent.modifierFlags.contains(.option)
            // History pastes back exactly what was copied.
            if store.historyCutlings.contains(where: { $0.id == cutling.id }) {
                CutlingPasteboard.copy(cutling, plainOnly: plain)
                didPick(cutling)
            } else if cutling.fillInFields.isEmpty {
                copyText(cutling, values: [:], plainOnly: plain)
            } else {
                filling = (cutling, plain)
            }
            return
        case .image:
            let pb = NSPasteboard.general
            pb.clearContents()
            if let filename = cutling.imageFilename {
                let path = store.imagesDirectory.appendingPathComponent(filename)
                if let image = NSImage(contentsOf: path) {
                    pb.writeObjects([image])
                }
            }
        }
        didPick(cutling)
    }

    /// Copies a text cutling with its stamps dated and its blanks filled.
    private func copyText(_ cutling: Cutling, values: [String: String], plainOnly: Bool) {
        var clipboard: String?
        if cutling.placeholders?.usesClipboard == true {
            clipboard = NSPasteboard.general.string(forType: .string)
        }
        let filled = cutling.filled(.now(values: values, clipboard: clipboard ?? ""))
        FillInCounters.advance(after: cutling)
        CutlingPasteboard.copy(filled.cutling, plainOnly: plainOnly)
        didPick(cutling, cursorBack: filled.charactersAfterCursor ?? 0)
    }

    private func didPick(_ cutling: Cutling, cursorBack: Int = 0) {
        // Tell the monitor we caused this changeCount bump so it does not
        // echo the just-picked item back into history.
        CutlingAppDelegate.pasteboardMonitor?.acknowledgeCurrentPasteboardChange()
        NotificationCenter.default.post(
            name: .cutlingDidPickFromPicker,
            object: nil,
            userInfo: ["cutlingID": cutling.id.uuidString, "cursorBack": cursorBack]
        )
    }

    fileprivate func saveImageToDisk(_ cutling: Cutling) {
        guard cutling.kind == .image,
              let filename = cutling.imageFilename,
              let data = store.loadImageData(named: filename)
        else { return }
        let suggested = cutling.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = suggested.isEmpty ? "Cutling" : suggested
        // Defer to the next runloop tick so the context menu (or popover
        // button) finishes dismissing before the save logic runs and
        // potentially presents a modal panel.
        DispatchQueue.main.async {
            _ = ImageSaveService.shared.save(data: data, suggestedName: base)
        }
    }
}

private struct MacPickerRow: View {
    @EnvironmentObject private var store: CutlingStore
    let cutling: Cutling
    /// When true, render a single-line content row (used by the History tab,
    /// where the auto-generated "name" is a redundant prefix of the value).
    var compact: Bool = false
    /// When true, the guided tour is showing a tip somewhere in the
    /// popover. Suppress row preview controls for the duration so they
    /// don't fight the `.popoverTip` for the single popover slot.
    var tourActive: Bool = false
    let onTap: () -> Void
    let onPromote: () -> Void
    let onDelete: () -> Void
    let onSaveImageToDisk: () -> Void
    @State private var hovered = false
    @State private var showPreview = false
    #if DEBUG
    @ObservedObject private var promoDirector = PromoTakeDirector.shared
    /// A directed promo take shows hover and press without the owner's pointer.
    private var shownHovered: Bool { hovered || promoDirector.hoveredRow == cutling.id }
    private var shownPressed: Bool { promoDirector.pressedRow == cutling.id }
    #else
    private var shownHovered: Bool { hovered }
    private var shownPressed: Bool { false }
    #endif

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                leadingIcon
                if compact {
                    previewText(pillSize: 12)
                        .font(.system(size: 12))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                } else {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(cutling.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        previewText(pillSize: 11)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                // Reserve trailing space so the row text never slides under
                // the edge button when it appears on hover.
                if previewQualifies {
                    Color.clear.frame(width: 22, height: 22)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, compact ? 6 : 8)
            .background(shownHovered ? Color.brandGreen.opacity(0.18) : Color.clear)
            .contentShape(Rectangle())
            .opacity(shownPressed ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .trailing) { previewButton }
        .onHover { hovered = $0 }
        .onChange(of: tourActive) { _, active in
            if active { showPreview = false }
        }
    }

    /// Trailing toggle for the preview popover. Anchors the popover so the
    /// preview never overlaps the row itself (the previous hover popover
    /// blocked click-throughs back to the row).
    @ViewBuilder
    private var previewButton: some View {
        if previewQualifies, !tourActive, shownHovered || showPreview {
            Button {
                showPreview.toggle()
            } label: {
                Image(systemName: "eye")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 8)
            .help("Preview")
            .popover(isPresented: $showPreview, arrowEdge: .trailing) {
                if cutling.kind == .image, let filename = cutling.imageFilename {
                    ImagePreviewPopover(
                        filename: filename,
                        cutling: cutling,
                        store: store,
                        onSaveToDisk: onSaveImageToDisk
                    )
                } else if cutling.kind == .text {
                    TextPreviewPopover(cutling: cutling)
                }
            }
        }
    }

    /// True when the row has more content than the single-line preview can
    /// show, so the edge button is worth surfacing. Images always qualify
    /// (the preview shows pixels and dimensions); text only qualifies when
    /// it's multiline or longer than the row can render.
    private var previewQualifies: Bool {
        switch cutling.kind {
        case .image:
            return cutling.imageFilename != nil
        case .text:
            let value = cutling.plainValue
            if value.contains("\n") || value.contains("\r") { return true }
            return value.count > 45
        }
    }

    @ViewBuilder
    private var leadingIcon: some View {
        if cutling.kind == .image, let filename = cutling.imageFilename {
            ImageThumbnail(filename: filename, store: store, tint: cutling.tintColor)
                .frame(width: 22, height: 22)
        } else {
            Image(systemName: cutling.icon)
                .font(.system(size: 14))
                .foregroundStyle(cutling.tintColor)
                .frame(width: 22, height: 22)
        }
    }

    /// The preview with each fill-in drawn as the editor's pill, as cards and the keyboard show it, never its braces.
    private func previewText(pillSize: CGFloat) -> Text {
        guard cutling.kind == .text, cutling.textFormat != .code else { return Text(verbatim: preview) }
        let pieces = FillInPills.split(Cutling.previewSource(preview))
        if pieces.count <= 1, case .text? = pieces.first { return Text(verbatim: preview) }
        return pieces.reduce(Text(verbatim: "")) { text, piece in
            switch piece {
            case .text(let run): text + Text(verbatim: run)
            case .token(let token): text + FillInPills.inline(token, size: pillSize)
            }
        }
    }

    private var preview: String {
        switch cutling.kind {
        case .text:
            let trimmed = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? String(localized: "Empty") : trimmed
        case .image:
            // In the History tab the row is single-line, so prefer the
            // source filename / synthesised screenshot name over the
            // relative date that the Saved tab uses as a subtitle.
            return compact ? cutling.name : imagePreview
        }
    }

    private var imagePreview: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: cutling.createdDate, relativeTo: Date())
    }
}

/// Popover shown after a brief hover delay over an image row. Loads a
/// preview-sized version (max 640px on the long edge) via ImageIO so we
/// don't slurp a full 4K screenshot into RAM, and reads pixel dimensions
/// from the file's metadata without decoding the bitmap.
private struct ImagePreviewPopover: View {
    let filename: String
    let cutling: Cutling
    let store: CutlingStore
    let onSaveToDisk: () -> Void
    @State private var image: NSImage?
    @State private var pixelSize: CGSize?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 320, maxHeight: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                } else {
                    ProgressView()
                        .frame(width: 200, height: 140)
                }
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    if let size = pixelSize {
                        Text("\(Int(size.width)) × \(Int(size.height)) px")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Text(cutling.createdDate.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                Spacer(minLength: 8)
                Button {
                    onSaveToDisk()
                } label: {
                    Label("Save as File\u{2026}", systemImage: "square.and.arrow.down")
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 11))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(minWidth: 220, idealWidth: 320, maxWidth: 360)
        .task(id: filename) {
            let url = store.imagesDirectory.appendingPathComponent(filename)
            let result = await Task.detached { () -> (NSImage?, CGSize?) in
                let preview = Self.loadPreview(url: url, maxDimension: 640)
                let size = Self.pixelDimensions(url: url)
                return (preview, size)
            }.value
            image = result.0
            pixelSize = result.1
        }
    }

    nonisolated static func loadPreview(url: URL, maxDimension: CGFloat) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension * 2,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    nonisolated static func pixelDimensions(url: URL) -> CGSize? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Int,
              let height = props[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return CGSize(width: width, height: height)
    }
}

/// Hover popover for text cutlings that don't fit in the single-line row.
/// Shows the full content in a scrollable area with a char count and date.
private struct TextPreviewPopover: View {
    let cutling: Cutling

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView {
                TextPreviewView(text: cutling.value, format: cutling.textFormat, size: 12, maxLines: 0, selectable: true, hidesCursor: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 2)
            }
            .frame(maxHeight: 280)

            HStack {
                Text("\(cutling.plainValue.count) chars")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                Text(cutling.createdDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(12)
        .frame(minWidth: 280, idealWidth: 360, maxWidth: 420)
    }
}

/// Loads the on-disk image thumbnail via CutlingStore (which caches and
/// downsamples). Falls back to the SF Symbol if the file is missing.
private struct ImageThumbnail: View {
    let filename: String
    let store: CutlingStore
    let tint: Color
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 14))
                    .foregroundStyle(tint)
            }
        }
        .task(id: filename) {
            image = store.loadThumbnail(named: filename)
        }
    }
}

/// Captures the NSWindow that hosts MacPickerView once it's mounted, and
/// hands it to AppActivationManager so we can dismiss the MenuBarExtra
/// popover programmatically. SwiftUI has no first-party API for this
/// (FB11984872, still open as of Xcode 26).
private struct MenuBarPopoverWindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            register(unsafe view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            register(unsafe nsView.window)
        }
    }

    private func register(_ window: NSWindow?) {
        // The picker view is also hosted inside CutlingPickerPanel (the
        // hotkey-summoned floating panel). Don't let that overwrite the
        // menu bar popover reference, otherwise the gear button would
        // try to dismiss the wrong window.
        guard let window, !(window is CutlingPickerPanel) else { return }
        AppActivationManager.shared.menuBarPopoverWindow = window
    }
}
#endif
