//
//  MainContentView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import SwiftUI
import StoreKit
import LinkPresentation
import TipKit

#if os(iOS)
import UIKit
#endif
#if os(macOS)
import AppKit
#endif
import UniformTypeIdentifiers

#if !os(macOS)

// MARK: - Menu Commands (macOS)

#if os(macOS)
@Observable
final class MainContentCommands {
    var enterSelectMode: (() -> Void)?
    var enterReorderMode: (() -> Void)?
    var deleteSelected: (() -> Void)?
    var selectedCount: Int = 0
    var cutlingsCount: Int = 0
}
#endif

// MARK: - Mode Enum

enum MainContentMode: Equatable {
    case browsing
    case selecting
    case ordering
}

#if os(iOS)
/// The More button shows the recover-where popover right after the walkthrough
/// finishes, otherwise the usual contextual More tip. Only one popover can
/// attach to a view, so this swaps between them.
private struct MoreButtonTipModifier: ViewModifier {
    let recoverActive: Bool
    let moreTip: MoreMenuTip
    let recoverTip: RecoverWhereTip
    func body(content: Content) -> some View {
        if recoverActive {
            content.popoverTip(recoverTip, arrowEdge: .top)
        } else {
            content.popoverTip(moreTip, arrowEdge: .top)
        }
    }
}
#endif

// MARK: - Main Content

struct MainContentView: View {
    // MARK: Environment
    @EnvironmentObject var store: CutlingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    // MARK: Parent Bindings
    @Binding var activeSheet: ActiveSheet?
    @Binding var pendingOpenCutlingID: UUID?
    @Binding var copiedCutlingName: String?

    // MARK: Navigation
    @State private var selectedItem: Cutling? = nil
    @State private var showRecentlyDeleted = false
    @State private var limitAlertMessage: String?
    /// The cutling the + menu was starting when the free limit stopped it; the unlock sheet's Continue opens it.
    @State private var unlockDraft: NewCutlingDraft?
    /// A duplicate or a restore waiting for the unlock sheet (iPhone and iPad).
    @State private var unlockWaiting: UnlockWaiting?
    @State private var dropNotice: DropNotice?

    // MARK: Search
    @State private var searchText = ""
    /// Whether the Pinned group is folded, kept per device.
    @AppStorage("pinnedGroupFolded") private var pinnedFolded = false
    /// The card being dragged to a new place, and its group's live order while it is held (nil when no drag is on).
    @State private var draggingID: UUID?
    @State private var dragOrder: [UUID]?
    /// The card the dragged card was last over, so a card the finger rests on is traded with once, not on every update.
    @State private var dragOver: UUID?
    /// When the last drag ended: the system asks for a drag's item again while its drop settles, which must not start a drag.
    @State private var dragEndedAt = Date.distantPast
    @State private var searchIsPresented = false

    // MARK: Mode & Selection
    @State private var mode: MainContentMode = .browsing
    @State private var showBottomBar = false
    @State private var showDeleteConfirmation = false
    @State private var disappearingIDs: Set<UUID> = []
    #if os(iOS)
    @State private var panGesture: UIPanGestureRecognizer?
    @State private var selectionProperties: SelectionProperties = .init()
    @State private var scrollProperties: ScrollProperties = .init()
    /// A scroll the grid owes on iOS 17, which has no ScrollPosition; a ScrollViewReader carries it out.
    @State private var legacyScroll: LegacyScroll?
    #endif
    #if os(macOS)
    @State private var selectedCutlingIDs: Set<UUID> = []
    @State private var menuCommands = MainContentCommands()
    #endif

    // MARK: Grid Tracking
    @State private var cutlingLocations: [UUID: CGRect] = [:]
    #if os(iOS)
    /// The window this grid sits in, for the share sheet it and its cards present.
    @State private var hostWindow = HostWindow()
    /// The grid's width, so a card's long-press preview never runs wider than the window it opens in.
    @State private var gridWidth: CGFloat = 0
    /// The window's width class, which keys the toolbar's items: an iPhone Duo unfolding moves the bar's items from the
    /// outer screen's side bar to the inner one's, and items that are zoom transition sources came back as an empty capsule
    /// until the app relaunched (iOS 27.2). Items rebuilt for the new width class keep their buttons and their zoom.
    @Environment(\.horizontalSizeClass) private var toolbarWidthClass
    #endif
    @State private var hasScrolledToNew = false

    // MARK: Transitions (iOS)
    #if os(iOS)
    @Namespace private var zoomNamespace
    private let addButtonZoomID = "addButton"
    private let keyboardButtonZoomID = "keyboardButton"

    // MARK: TipKit (iOS)
    private let moreMenuTip = MoreMenuTip()
    private let recoverWhereTip = RecoverWhereTip()
    private let dragToSelectTip = DragToSelectTip()

    // MARK: Interactive Tutorial (iOS)
    private var tutorial: TutorialCoordinator { .shared }
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false
    @AppStorage("hasSeenInteractiveTutorial") private var hasSeenInteractiveTutorial = false
    #endif

    init(
        activeSheet: Binding<ActiveSheet?> = .constant(nil),
        pendingOpenCutlingID: Binding<UUID?> = .constant(nil),
        copiedCutlingName: Binding<String?> = .constant(nil)
    ) {
        _activeSheet = activeSheet
        _pendingOpenCutlingID = pendingOpenCutlingID
        _copiedCutlingName = copiedCutlingName
    }
    
    // MARK: - Keyboard Status

    #if os(iOS)
    private var isKeyboardAdded: Bool {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let keyboards = UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? []
        return keyboards.contains(where: { $0.hasPrefix(bundleID) })
    }

    private var hasFullAccess: Bool {
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.bool(forKey: "hasFullAccess") ?? false
    }

    @State private var keyboardNeedsAttention: Bool = false

    private func refreshKeyboardStatus() {
        keyboardNeedsAttention = !isKeyboardAdded || !hasFullAccess
    }
    #endif

    /// The cards' columns and height, shared with every other grid of cards (CardGrid in CardView.swift).
    private var grid = CardGrid()
    private var columns: [GridItem] { grid.columns }
    private var cardHeight: CGFloat { grid.cardHeight }

    /// What the grid shows, in pinned-first order (`Cutling.pinnedFirst`, the rule every list shares).
    private var shown: (pinned: [Cutling], rest: [Cutling]) {
        let live = store.cutlings.filter { !$0.isExpired }
        let groups = searchText.isEmpty ? Cutling.pinnedFirst(live) : Cutling.pinnedFirst(live.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.plainValue.localizedCaseInsensitiveContains(searchText)
        })
        return (GridReorder.shown(groups.pinned, by: dragOrder), GridReorder.shown(groups.rest, by: dragOrder))
    }

    // MARK: - Drag to a new place

    /// A drag of one of the grid's own cards moves the others only on the full grid, not while searching or selecting.
    private var canReorder: Bool { draggingID != nil && mode == .browsing && searchText.isEmpty }

    /// SwiftUI asks for a drag's item again while it is held and while its drop settles, so only the first call
    /// for a card, not right after a drag ended, starts the drag.
    private func beginDrag(of id: UUID) {
        guard draggingID != id, Date().timeIntervalSince(dragEndedAt) > 0.6 else { return }
        draggingID = id
        dragOrder = nil
        dragOver = nil
    }

    /// The dragged card entered `id`'s cell: the two trade places in the dragged card's own group, and the grid's
    /// animation slides the cards between.
    private func dragEntered(_ id: UUID) {
        guard let dragging = draggingID, dragOver != id else { return }
        dragOver = id
        let groups = shown
        let group = (groups.pinned.contains { $0.id == dragging } ? groups.pinned : groups.rest).map(\.id)
        guard group.contains(id) else { return }
        dragOrder = GridReorder.moved(group, moving: dragging, over: id)
    }

    /// The card lands: the new order is written once, and only the cutlings that moved are saved and synced.
    private func dragLanded() -> Bool {
        defer { dragCancelled() }
        guard let order = dragOrder else { return true }
        store.setSortOrders(GridReorder.sortOrders(all: store.cutlings.map { ($0.id, $0.sortOrder) }, group: order))
        return true
    }

    /// A group's cards in the system's reorder from iOS and macOS 27 (`reorderable`), one collection per group so a card
    /// moves within its own group; before 27 the cards are plain and the drop delegates above move them.
    @ViewBuilder
    private func reorderableCards(_ items: [Cutling], pinned: Bool) -> some View {
        if #available(iOS 27, macOS 27, *) {
            ForEach(items) { gridCard($0) }.reorderable(collectionID: pinned)
        } else {
            ForEach(items) { gridCard($0) }
        }
    }

    /// The system's reorder landed: the card went before another card or to the end of a group. A move into the other
    /// group is refused (the card goes back); a move inside the group writes only the sortOrders that changed.
    private func applyReorder(sources: [UUID], pinned: Bool, before: UUID?) {
        // `isEnabled` of the container was seen not to stop a drop while a search was typed on iOS 27.2, so the move checks too.
        guard mode == .browsing, searchText.isEmpty else { return }
        let groups = shown
        let group = (pinned ? groups.pinned : groups.rest).map(\.id)
        guard let order = GridReorder.moved(group, sources: sources, before: before) else { return }
        store.setSortOrders(GridReorder.sortOrders(all: store.cutlings.map { ($0.id, $0.sortOrder) }, group: order))
    }

    private func dragCancelled() {
        draggingID = nil
        dragOrder = nil
        dragOver = nil
        dragEndedAt = Date()
    }

    var filtered: [Cutling] {
        let groups = shown
        // A folded group's cards are not on screen, so a drag-select must not reach them.
        return pinnedFolded && searchText.isEmpty ? groups.rest : groups.pinned + groups.rest
    }

    /// The card the walkthrough wants the user to act on: the cutling they just
    /// created (not the oldest/first card).
    private func isTutorialTargetCard(_ item: Cutling) -> Bool {
        #if os(iOS)
        return tutorial.isActive && item.id == store.lastAddedCutlingID
        #else
        return false
        #endif
    }

    /// Tutorial lock state for a given card (only the target card's ⋯ is live
    /// during the edit/delete steps; otherwise all cards are inert).
    private func cardTutorialMode(for item: Cutling) -> CardTutorialMode {
        #if os(iOS)
        return tutorial.cardMode(isTarget: item.id == store.lastAddedCutlingID)
        #else
        return .normal
        #endif
    }

    // MARK: - Selection & Scroll Types

    #if os(iOS)
    /// Mirrors SelectionProperties from the reference.
    private struct SelectionProperties {
        var start: Int?
        var end: Int?
        /// The live selected IDs (shown in the UI during and after a drag).
        var selectedIDs: Set<UUID> = []
        /// The committed selected IDs from before the current drag began.
        var previousIDs: Set<UUID> = []
        /// IDs that will be removed from selection when the drag ends (deselect-drag).
        var toBeDeletedIDs: Set<UUID> = []
        /// Whether the current drag is a deselect-drag.
        var isDeleteDrag: Bool = false
    }

    /// Mirrors ScrollProperties from the reference.
    private struct ScrollProperties {
        /// The grid's ScrollPosition, held untyped so this struct builds for iOS 17, which has no ScrollPosition.
        private var positionStorage: Any?
        @available(iOS 18, *)
        var position: ScrollPosition {
            get { positionStorage as? ScrollPosition ?? ScrollPosition() }
            set { positionStorage = newValue }
        }
        var currentScrollOffset: CGFloat = 0
        var manualScrollOffset: CGFloat = 0
        var timer: Timer?
        var direction: ScrollDirection = .none
        /// Pixels per tick — updated continuously as finger moves within edge zone.
        var speed: CGFloat = 0
    }

    /// A card to centre, or the end of the grid when `card` is nil; `token` makes each request a change.
    private struct LegacyScroll: Equatable {
        let card: UUID?
        let token = UUID()
    }

    nonisolated private enum ScrollDirection {
        case up
        case down
        case none
    }
    #endif

    /// Cross-platform accessor for the current selected IDs.
    private var selectedIDs: Set<UUID> {
        #if os(iOS)
        selectionProperties.selectedIDs
        #endif
        #if os(macOS)
        selectedCutlingIDs
        #endif
    }

    #if os(macOS)
    private func openAddWindow(for kind: CutlingKind) {
        switch kind {
        case .text: openWindow(id: "addText")
        case .image: openWindow(id: "addImage")
        }
    }
    #endif

    @ViewBuilder
    private func copiedBanner(name: String) -> some View {
        let content = Label {
            Text("Copied \"\(name)\"")
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Cutling.defaultTint)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)

        if #available(iOS 26.0, macOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(.regularMaterial, in: Capsule())
        }
    }

    /// Routes a Spotlight or App-Intent-driven open request to the right detail view.
    private func openPendingCutling(id: UUID?) {
        guard let id, let cutling = store.cutlings.first(where: { $0.id == id }) else { return }
        pendingOpenCutlingID = nil
        #if os(iOS)
        if activeSheet != nil { activeSheet = nil }
        selectedItem = cutling
        #endif
        #if os(macOS)
        openWindow(id: "editCutling", value: cutling.id)
        #endif
    }

    #if os(iOS)
    /// Mirrors the cutling count into the TipKit @Parameter gates so the
    /// More menu and long-press tips only become eligible once the user
    /// owns enough snippets that bulk / per-card actions are meaningful.
    private func syncTipParameters() {
        let count = store.cutlings.count
        MoreMenuTip.cutlingCount = count
        DragToSelectTip.isSelecting = mode == .selecting
    }
    #endif

    // MARK: - Body

    var body: some View {
        NavigationStack {
            mainContent
                .modifier(SheetsModifier(
                    selectedItem: $selectedItem
                ))
                .modifier(AlertsModifier(
                    limitAlertMessage: $limitAlertMessage,
                    dropNotice: $dropNotice,
                    unlockDraft: $unlockDraft,
                    openDraft: { activeSheet = .newCutling($0) }
                ))
                #if os(iOS)
                .environment(\.askToUnlock, { unlockWaiting = $0 })
                .unlockSheet($unlockWaiting)
                #endif
                .modifier(ChangeHandlersModifier(
                    mode: mode,
                    lastAddedCutlingID: store.lastAddedCutlingID,
                    selectedItem: $selectedItem,
                    activeSheet: $activeSheet,
                    hasScrolledToNew: $hasScrolledToNew,
                    onModeChange: handleModeChange,
                    onScrollToNew: scrollToBottom
                ))
                #if os(iOS)
                .modifier(PanGestureModifier(
                    isSelecting: mode == .selecting,
                    panGesture: $panGesture,
                    onPanChange: onGestureChange,
                    onPanEnd: onGestureEnded
                ))
                #endif
                #if os(macOS)
                .focusedSceneValue(\.mainContentMode, mode)
                .focusedSceneValue(\.mainContentCommands, menuCommands)
                .onAppear { updateMenuCommands() }
                .onChange(of: mode) { _, _ in updateMenuCommands() }
                .onChange(of: selectedCutlingIDs) { _, _ in updateMenuCommands() }
                #endif
                .navigationDestination(isPresented: $showRecentlyDeleted) {
                    RecentlyDeletedView()
                }
                .onChange(of: pendingOpenCutlingID) { _, id in
                    openPendingCutling(id: id)
                }
                .onAppear { openPendingCutling(id: pendingOpenCutlingID) }
                #if os(iOS)
                .onAppear { syncTipParameters() }
                .onChange(of: store.cutlings.count) { _, _ in syncTipParameters() }
                .onChange(of: mode) { _, newMode in
                    DragToSelectTip.isSelecting = newMode == .selecting
                }
                .onAppear { refreshKeyboardStatus() }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active { refreshKeyboardStatus() }
                }
                .onChange(of: activeSheet) { _, newValue in
                    if newValue == nil { refreshKeyboardStatus() }
                }
                #endif
                .overlay(alignment: .bottom) {
                    if let name = copiedCutlingName {
                        copiedBanner(name: name)
                            .padding(.bottom, 12)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .allowsHitTesting(false)
                    }
                }
                .animation(.spring(duration: 0.35, bounce: 0.2), value: copiedCutlingName)
                .onChange(of: copiedCutlingName) { _, name in
                    guard name != nil else { return }
                    #if os(iOS)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    #endif
                    Task {
                        try? await Task.sleep(for: .seconds(1.8))
                        withAccessibleAnimation(.easeOut(duration: 0.25)) {
                            copiedCutlingName = nil
                        }
                    }
                }
                #if os(iOS)
                .navigationDestination(item: $selectedItem) { item in
                    Group {
                        switch item.kind {
                        case .text:
                            TextDetailView(item: item, presentedAsSheet: false)
                        case .image:
                            ImageDetailView(item: item, presentedAsSheet: false)
                        }
                    }
                    .zoomTransition(sourceID: item.id, in: zoomNamespace)
                }
                .sheet(item: $activeSheet) { sheet in
                    switch sheet {
                    case .newCutling(let draft):
                        Group {
                            switch draft.kind {
                            case .text:
                                TextDetailView(
                                    item: nil,
                                    initialName: draft.name,
                                    initialValue: draft.text,
                                    initialIcon: draft.icon,
                                    initialColor: draft.color,
                                    initialTriggers: draft.inputTypeTriggers ?? [],
                                    initialExpiresAt: draft.expiresAt,
                                    initialWasTruncated: draft.wasTruncated,
                                    initialFormat: draft.format,
                                    presentedAsSheet: true
                                )
                            case .image:
                                ImageDetailView(
                                    item: nil,
                                    initialName: draft.name,
                                    initialImageData: draft.imageData,
                                    initialExpiresAt: draft.expiresAt,
                                    presentedAsSheet: true
                                )
                            }
                        }
                        .zoomTransition(sourceID: addButtonZoomID, in: zoomNamespace)
                    case .keyboardManager:
                        KeyboardView()
                            .zoomTransition(sourceID: keyboardButtonZoomID, in: zoomNamespace)
                    case .keyboardSetup:
                        KeyboardSetupView()
                    }
                }
                #endif
                #if os(macOS)
                .sheet(item: $activeSheet) { sheet in
                    switch sheet {
                    case .keyboardManager:
                        KeyboardView()
                            .environmentObject(store)
                    case .keyboardSetup:
                        KeyboardSetupView()
                            .environmentObject(store)
                    case .newCutling:
                        EmptyView()
                    }
                }
                #endif
                #if os(macOS)
                .onChange(of: activeSheet) { _, sheet in
                    guard case .newCutling(let draft) = sheet else { return }
                    activeSheet = nil
                    openAddWindow(for: draft.kind)
                }
                #endif
                #if os(iOS)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    let groupDefaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
                    guard groupDefaults?.string(forKey: "pendingControlAction") == "addFromClipboard" else { return }
                    groupDefaults?.removeObject(forKey: "pendingControlAction")
                    // Image first: Safari puts the image URL beside it.
                    let pasteboard = UIPasteboard.general
                    let imageData = [UTType.gif, .png, .jpeg].lazy
                        .compactMap { pasteboard.data(forPasteboardType: $0.identifier) }
                        .first ?? pasteboard.image?.pngData()
                    if let data = imageData {
                        if store.findDuplicateImage(data: data) == nil {
                            present(NewCutlingDraft(kind: .image, name: String(localized: "Shared Image"), imageData: data))
                        }
                    } else {
                        let clipboard = CutlingPasteboard.readText(allowHTML: true)
                        if let string = clipboard.plain, !string.isEmpty, store.findDuplicateText(value: string) == nil {
                            present(textDraft(plain: string, markdown: clipboard.markdown))
                        }
                    }
                }
                #endif
        }
        #if os(iOS)
        .tutorialOverlay(.grid)
        // After the overlay, so the bar draws above the dim.
        .tutorialHUD(.grid)
        .animation(.easeInOut(duration: 0.25), value: tutorial.isActive)
        .animation(.easeInOut(duration: 0.25), value: tutorial.step)
        // Auto-launch once for anyone who hasn't seen it: fresh setups (when
        // hasCompletedSetup flips true) and existing users on update (caught on
        // appear). Always skippable; never shown again once seen or skipped.
        .onAppear { startTutorialIfUnseen() }
        .onChange(of: hasCompletedSetup) { _, _ in startTutorialIfUnseen() }
        // Search can filter the target card out of the grid, leaving the
        // spotlight with nothing to resolve, so it stays shut for the duration.
        .onChange(of: tutorial.isActive, initial: true) { _, active in
            if active { closeSearchForTutorial() }
        }
        .onChange(of: searchIsPresented) { _, presented in
            if presented, !tutorial.allowsSearch { closeSearchForTutorial() }
        }
        // Drive navigation for the steps the walkthrough performs itself.
        .onChange(of: tutorial.step) { _, step in
            switch step {
            case .createdCelebrate, .recoveredCelebrate, .editOpen, .deleteOpen:
                // Centre the relevant card (celebration / ⋯). The scroll must wait
                // for the transition that precedes each of these steps to finish
                // (the create sheet dismissing, the editor or Recently Deleted
                // popping) and for the card to be laid out — firing it inline lands
                // the card at the screen edge instead of centred.
                guard let id = store.lastAddedCutlingID else { break }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.5))
                    guard tutorial.step == step else { return }
                    withAnimation(.easeInOut(duration: 0.3)) {
                        scrollGrid(toCard: id)
                    }
                }
            case .recoverIntro:
                // Wait for the edit editor to finish popping before pushing
                // Recently Deleted, otherwise the navigation races and the
                // pushed screen comes up blank.
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.6))
                    if tutorial.step == .recoverIntro, !showRecentlyDeleted {
                        showRecentlyDeleted = true
                    }
                }
            default: break
            }
        }
        // Forced advancement: react to the real action behind each step.
        .onChange(of: activeSheet) { _, sheet in
            if case .newCutling = sheet { tutorial.advance(from: .createAdd) }
            // The create editor was dismissed without saving — restart create.
            if sheet == nil {
                switch tutorial.step {
                case .createName, .createSave: tutorial.reset(to: .createAdd)
                default: break
                }
            }
        }
        .onChange(of: store.cutlings.count) { oldValue, newValue in
            if newValue > oldValue { tutorial.advance(from: .createSave) }
            if newValue < oldValue { tutorial.advance(from: .deleteConfirm) }
        }
        .onChange(of: selectedItem) { _, item in
            if item != nil {
                // The ⋯ button opens the editor for both the edit and delete steps.
                tutorial.advance(from: .editOpen)
                tutorial.advance(from: .deleteOpen)
            } else {
                tutorial.advance(from: .editSave)
            }
        }
        .onChange(of: store.recentlyDeleted.count) { oldValue, newValue in
            if newValue < oldValue {
                let wasRecovering = tutorial.step == .recoverTap
                tutorial.advance(from: .recoverTap)   // → recoveredCelebrate
                if wasRecovering { showRecentlyDeleted = false }   // return home to celebrate
            }
        }
        #endif
    }

    #if os(iOS)
    /// Launches the walkthrough exactly once for any user who hasn't seen it —
    /// both fresh setups (after "Get Started") and existing users on update.
    /// Always skippable. The short delay lets the setup / What's New sheet
    /// dismiss and the grid settle so the spotlight lands on the real controls.
    private func startTutorialIfUnseen() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-SNAPSHOT_MODE") || CutlingApp.isKeyboardTestRun { return }
        #endif
        guard hasCompletedSetup, !hasSeenInteractiveTutorial, !tutorial.isActive else { return }
        // The walkthrough's first act is creating a cutling; at the text limit
        // the + only raises an alert and the flow could never proceed.
        guard store.canAdd(.text).allowed else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.8))
            guard hasCompletedSetup, !hasSeenInteractiveTutorial, !tutorial.isActive else { return }
            // Mark it seen the moment it starts, not when it ends: a force-quit
            // (or a crash) part-way through otherwise replays the whole thing on
            // every launch, creating another cutling each time. HIG: "don't
            // present it again on subsequent launches." The contextual TipKit
            // hints gated on this flag also test `!tutorial.isActive`, so they
            // still stay quiet until the walkthrough is actually over.
            hasSeenInteractiveTutorial = true
            tutorial.start()
        }
    }

    /// Force the search field shut while the walkthrough runs. `.searchable`
    /// offers no `disabled`, so this is the only way to keep the grid unfiltered.
    private func closeSearchForTutorial() {
        searchText = ""
        searchIsPresented = false
    }
    #endif

    // MARK: - Main Content View
    
    private var mainContent: some View {
        Group {
            if mode == .ordering {
                orderingListView
            } else {
                gridScrollView
            }
        }
        #if os(iOS)
        .background {
            Color(uiColor: .systemGroupedBackground)
                .padding(-50)
                .ignoresSafeArea()
        }
        #endif
        #if os(macOS)
        .background(.background)
        #endif
        .dropDestination(for: DroppedItem.self) { items, _ in
            guard let first = items.first else { return false }
            handleDroppedItem(first)
            return true
        }
        .navigationTitle("Cutlings")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .modifier(SubtitleModifier(count: store.cutlings.count, counted: store.countedCount))
        .searchable(text: $searchText, isPresented: $searchIsPresented, prompt: "Search cutlings")
        #if os(iOS)
        .toolbar(showBottomBar ? .visible : .hidden, for: .bottomBar)
        #endif
        .toolbar {
            #if os(iOS)
            if mode == .browsing {
                if #available(iOS 26, *) {
                    ToolbarItem(placement: .primaryAction) {
                        addMenu
                            .id(toolbarWidthClass)
                    }
                    .matchedTransitionSource(id: addButtonZoomID, in: zoomNamespace)
                } else {
                    ToolbarItem(placement: .primaryAction) {
                        addMenu
                    }
                }
            }
            #endif
            if mode == .browsing {
                #if os(iOS)
                if #available(iOS 26, *) {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            activeSheet = .keyboardManager
                        } label: {
                            Image(systemName: "keyboard")
                        }
                        .accessibilityIdentifier("keyboardToolbarButton")
                        .disabled(!tutorial.allowsUnrelatedControls)
                        .id(toolbarWidthClass)
                    }
                    .matchedTransitionSource(id: keyboardButtonZoomID, in: zoomNamespace)
                } else {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            activeSheet = .keyboardManager
                        } label: {
                            Image(systemName: "keyboard")
                        }
                        .accessibilityIdentifier("keyboardToolbarButton")
                        .disabled(!tutorial.allowsUnrelatedControls)
                    }
                }
                #endif
                #if os(macOS)
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        activeSheet = .keyboardManager
                    } label: {
                        Image(systemName: "keyboard")
                    }
                    .accessibilityIdentifier("keyboardToolbarButton")
                }
                #endif
            }
            ToolbarItemGroup(placement: .primaryAction) {
                #if os(iOS)
                primaryToolbarContent
                    .id(toolbarWidthClass)
                #else
                primaryToolbarContent
                #endif
            }
            
            #if os(iOS)
            ToolbarItemGroup(placement: .bottomBar) {
                bottomToolbarContent
                    .id(toolbarWidthClass)
            }
            #endif
            #if os(macOS)
            ToolbarItemGroup(placement: .automatic) {
                macOSToolbarContent
            }
            #endif
        }
    }
    
    // MARK: - Toolbar Content Views
    
    @ViewBuilder
    private var primaryToolbarContent: some View {
        switch mode {
        case .browsing:
            browsingToolbarItems
        case .selecting:
            selectingPrimaryToolbarItems
        case .ordering:
            orderingPrimaryToolbarItems
        }
    }
    
    @ViewBuilder
    private var bottomToolbarContent: some View {
        switch mode {
        case .selecting:
            selectingBottomToolbarItems
        case .ordering:
            orderingBottomToolbarItems
        case .browsing:
            EmptyView()
        }
    }
    
    #if os(macOS)
    @ViewBuilder
    private var macOSToolbarContent: some View {
        switch mode {
        case .selecting:
            Button {
                shareSelectedCutlings()
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .disabled(selectedIDs.isEmpty)
            Button(role: .destructive) {
                if !selectedIDs.isEmpty {
                    showDeleteConfirmation = true
                }
            } label: {
                Label("Delete", systemImage: "trash")
            }
            .keyboardShortcut(.delete, modifiers: [])
            .disabled(selectedIDs.isEmpty)
            .confirmationDialog(
                "Delete \(selectedIDs.count) item\(selectedIDs.count == 1 ? "" : "s")?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    deleteSelectedCutlings()
                }
                Button("Cancel", role: .cancel) {}
            }
        case .ordering:
            Menu {
                Button { sortCutlings(by: .nameAscending) } label: { Label("Name (A → Z)", systemImage: "textformat.abc") }
                Button { sortCutlings(by: .nameDescending) } label: { Label("Name (Z → A)", systemImage: "textformat.abc") }
                Divider()
                Button { sortCutlings(by: .textFirst) } label: { Label("Text First", systemImage: "doc.text") }
                Button { sortCutlings(by: .imageFirst) } label: { Label("Images First", systemImage: "photo") }
                Divider()
                Button { sortCutlings(by: .shortestFirst) } label: { Label("Shortest First", systemImage: "text.line.first.and.arrowtriangle.forward") }
                Button { sortCutlings(by: .longestFirst) } label: { Label("Longest First", systemImage: "text.line.last.and.arrowtriangle.forward") }
                Divider()
                Button { sortCutlings(by: .reverse) } label: { Label("Reverse Order", systemImage: "arrow.up.arrow.down") }
            } label: {
                Label("Sort", systemImage: "arrow.up.arrow.down.circle")
            }
            .menuIndicator(.hidden)
        case .browsing:
            EmptyView()
        }
    }
    #endif
    
    // MARK: - Mode Change Handler
    
    private func handleModeChange(_ newValue: MainContentMode) {
        #if os(iOS)
        panGesture?.isEnabled = newValue == .selecting
        if newValue != .selecting {
            selectionProperties = .init()
        }
        #endif
        #if os(macOS)
        if newValue != .selecting {
            selectedCutlingIDs.removeAll()
        }
        #endif

        withAccessibleAnimation {
            if newValue != .browsing {
                searchText = ""
                searchIsPresented = false
            }
            showBottomBar = newValue != .browsing
        }
    }

    // MARK: - Navigation Title

    // MARK: - Ordering List View

    private var orderingListView: some View {
        List {
            ForEach(store.cutlings) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.title3)
                        .foregroundStyle(item.tintColor)
                        .frame(width: 28)

                    if item.kind == .image,
                       let filename = item.imageFilename,
                       let thumbnail = store.loadThumbnail(named: filename) {
                        Image(platformImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 40, height: 40)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.body.weight(.medium))
                            .lineLimit(1)
                        if item.kind == .text {
                            TextPreviewView(text: item.value, format: item.textFormat, style: .subheadline, secondary: true, maxLines: 1, hidesCursor: true)
                        }
                    }

                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .onMove(perform: moveCutlings)
        }
        #if os(iOS)
        .environment(\.editMode, .constant(.active))
        .listStyle(.insetGrouped)
        #endif
        #if os(macOS)
        .listStyle(.inset)
        #endif
    }

    // MARK: - Grid Scroll View

    private var gridScrollView: some View {
        #if os(iOS)
        ScrollViewReader { proxy in
            scrollDriven(gridScrollContent)
                .onChange(of: legacyScroll) { _, request in
                    guard let request else { return }
                    withAnimation(.easeInOut(duration: 0.3)) {
                        if let card = request.card {
                            proxy.scrollTo(card, anchor: .center)
                        } else if let last = filtered.last?.id {
                            proxy.scrollTo(last, anchor: .bottom)
                        }
                    }
                }
        }
        #else
        gridScrollContent
        #endif
    }

    /// One card of the grid, in either group.
    @ViewBuilder
    private func gridCard(_ item: Cutling) -> some View {
        let isSelected = selectedIDs.contains(item.id)
        let isMarkedForDeletion: Bool = {
            #if os(iOS)
            selectionProperties.toBeDeletedIDs.contains(item.id)
            #endif
            #if os(macOS)
            false
            #endif
        }()

        let isDisappearing = disappearingIDs.contains(item.id)

        CardView(
            item: item,
            isSelecting: mode == .selecting,
            isSelected: isSelected && !isMarkedForDeletion,
            onEdit: {
                selectedItem = item
            },
            onToggleSelection: {
                toggleSelection(for: item)
            },
            onDelete: {
                beginDisappear(item)
            },
            isTutorialAnchor: isTutorialTargetCard(item),
            tutorialMode: cardTutorialMode(for: item),
            onDragBegan: { beginDrag(of: item.id) }
        )
        .frame(height: cardHeight)
        .opacity(isDisappearing ? 0 : (draggingID == item.id ? 0.25 : 1))
        .modifier(LegacyGridDrop(delegate: GridDropDelegate(
            accepts: { canReorder },
            entered: { dragEntered(item.id) },
            landed: dragLanded
        )))
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: isDisappearing)
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: draggingID)
        .transition(.asymmetric(
            insertion: .scale(scale: 0.85).combined(with: .opacity),
            removal: .identity
        ))
        .id(item.id)
        #if os(iOS)
        .zoomSource(id: item.id, in: zoomNamespace)
        #endif
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: { newValue in
            cutlingLocations[item.id] = newValue
        }
    }

    /// The Pinned group's title row: the fold chevron sits on the cards' ••• centres, the folded group shows its count.
    private func pinnedHeader(count: Int) -> some View {
        HStack(spacing: 8) {
            Text("Pinned")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if pinnedFolded {
                Text(count, format: .number)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button {
                withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2)) {
                    pinnedFolded.toggle()
                }
            } label: {
                Image(systemName: pinnedFolded ? "chevron.right" : "chevron.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? Color.accentColor : Color(red: 0, green: 115 / 255, blue: 80 / 255))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 12)
            .frame(height: 25)
            .accessibilityLabel(pinnedFolded ? Text("Show Pinned") : Text("Hide Pinned"))
        }
        .padding(.leading, 4)
        .frame(maxWidth: .infinity)
    }

    private var gridScrollContent: some View {
        ScrollView {
            #if os(iOS)
            gridTipBanner
            #endif
            if filtered.isEmpty {
                Group {
                    if searchText.isEmpty {
                        ContentUnavailableView(
                            "No Cutlings Yet",
                            systemImage: "tray",
                            description: Text("Tap + to add your first cutling.")
                        )
                    } else {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 80)
            } else {
                let groups = shown
                let grouped = searchText.isEmpty && !groups.pinned.isEmpty
                LazyVGrid(columns: columns, spacing: 12) {
                    if grouped {
                        Section {
                            if !pinnedFolded {
                                reorderableCards(groups.pinned, pinned: true)
                            }
                        } header: {
                            pinnedHeader(count: groups.pinned.count)
                        }
                        Section {
                            reorderableCards(groups.rest, pinned: false)
                        } header: {
                            Text("Cutlings")
                                .font(.title3.bold())
                                .padding(.leading, 4)
                                .padding(.top, 12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityAddTraits(.isHeader)
                        }
                    } else {
                        reorderableCards(filtered, pinned: false)
                    }
                }
                .modifier(ReorderGridModifier(
                    isEnabled: mode == .browsing && searchText.isEmpty,
                    move: applyReorder,
                    payloads: { ids in ids.compactMap { id in store.cutlings.first { $0.id == id }.map(store.dragPayload) } }
                ))
                .padding()
//                #if os(iOS)
//                .padding(.bottom, searchIsPresented ? 0 : 160)
//                #else
//                .padding(.bottom, 40)
//                #endif
                .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: filtered.map(\.id))
            }
        }
        #if os(iOS)
        .background { LegacyDragEnd(ended: dragCancelled) }
        #endif
        // A card lands only on a card's own cell. Let go anywhere else on the grid (over the title, in a margin) the drag is
        // cancelled as Apple's collection views do: the order the card passed through is dropped and the card flies back.
        .modifier(LegacyGridDrop(delegate: GridDropDelegate(accepts: { canReorder }, entered: {}, landed: { dragCancelled(); return false })))
        // A drag that ends where nothing of the grid takes it (out of the app, onto the search field) reports nothing back.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { dragCancelled() }
        }
        .onChange(of: searchText) { dragCancelled() }
        #if os(iOS)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
        .environment(\.cardPreviewWidth, gridWidth > 40 ? min(gridWidth - 40, 350) : 350)
        .environment(\.hostWindow, hostWindow)
        .background(HostWindowReader(host: hostWindow))
        #endif
    }

    #if os(iOS)
    /// The grid's iOS 18 scroll position: requests to scroll to a card or the end, and the edge auto-scroll of a
    /// drag-select (which needs iOS 18's gesture recognizer, so iOS 17 has neither).
    @ViewBuilder
    private func scrollDriven(_ content: some View) -> some View {
        if #available(iOS 18, *) {
            content
                .scrollPosition($scrollProperties.position)
                .onScrollGeometryChange(for: CGFloat.self, of: {
                    $0.contentOffset.y + $0.contentInsets.top
                }, action: { _, newValue in
                    scrollProperties.currentScrollOffset = newValue
                })
                .onChange(of: scrollProperties.direction) { _, newValue in
                    if newValue != .none {
                        guard scrollProperties.timer == nil else { return }
                        scrollProperties.manualScrollOffset = scrollProperties.currentScrollOffset

                        scrollProperties.timer = Timer.scheduledTimer(withTimeInterval: 0.005, repeats: true) { _ in
                            let speed = scrollProperties.speed
                            if case .up = scrollProperties.direction {
                                scrollProperties.manualScrollOffset -= speed
                            }
                            if case .down = scrollProperties.direction {
                                scrollProperties.manualScrollOffset += speed
                            }
                            scrollProperties.position.scrollTo(y: scrollProperties.manualScrollOffset)
                        }
                        scrollProperties.timer?.fire()
                    } else {
                        resetScrollTimer()
                    }
                }
        } else {
            content
        }
    }

    /// Scrolls the grid to a card, centred, or to its end when `card` is nil.
    private func scrollGrid(toCard card: UUID?) {
        if #available(iOS 18, *) {
            if let card {
                scrollProperties.position.scrollTo(id: card, anchor: .center)
            } else {
                scrollProperties.position.scrollTo(edge: .bottom)
            }
        } else {
            legacyScroll = LegacyScroll(card: card)
        }
    }
    #endif

    #if os(iOS)
    /// Inline TipKit banner shown above the grid. Mode-driven so we never
    /// stack two tips at once: long-press hint while browsing, drag-to-select
    /// hint while in select mode. TipKit's own rule engine still controls
    /// whether the banner is actually rendered or collapsed.
    @ViewBuilder
    private var gridTipBanner: some View {
        switch mode {
        case .browsing:
            EmptyView()
        case .selecting:
            TipView(dragToSelectTip)
                .padding(.horizontal)
                .padding(.top, 8)
        case .ordering:
            EmptyView()
        }
    }
    #endif

    // MARK: - Toolbar Content

    #if os(iOS)
    @ViewBuilder
    private var addMenu: some View {
        // During the walkthrough's first step, + opens a text cutling directly
        // (no submenu) so the tutorial can spotlight a single concrete action.
        if tutorial.isActive && tutorial.step == .createAdd {
            Button {
                let canAddText = store.canAdd(.text)
                if canAddText.allowed {
                    activeSheet = .newCutling(NewCutlingDraft(kind: .text))
                } else {
                    unlockDraft = NewCutlingDraft(kind: .text)
                    limitAlertMessage = canAddText.reason ?? String(localized: "Cannot add text cutling")
                }
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel(String(localized: "Add cutling"))
            .accessibilityIdentifier("addCutlingButton")
            .tutorialFrame(.addButton)
            .disabled(!tutorial.allowsAddButton)
        } else {
            Menu {
                Button {
                    let canAddText = store.canAdd(.text)
                    if canAddText.allowed {
                        activeSheet = .newCutling(NewCutlingDraft(kind: .text))
                    } else {
                        unlockDraft = NewCutlingDraft(kind: .text)
                        limitAlertMessage = canAddText.reason ?? String(localized: "Cannot add text cutling")
                    }
                } label: {
                    Label("Text Cutling", systemImage: "doc.text")
                        .accessibilityIdentifier("newTextCutling")
                }
                Button {
                    let canAddImage = store.canAdd(.image)
                    if canAddImage.allowed {
                        activeSheet = .newCutling(NewCutlingDraft(kind: .image))
                    } else {
                        unlockDraft = NewCutlingDraft(kind: .image)
                        limitAlertMessage = canAddImage.reason ?? String(localized: "Cannot add image cutling")
                    }
                } label: {
                    Label("Image Cutling", systemImage: "photo")
                }
            } label: {
                Image(systemName: "plus")
            }
            .menuIndicator(.hidden)
            .accessibilityLabel(String(localized: "Add cutling"))
            .accessibilityIdentifier("addCutlingButton")
            .tutorialFrame(.addButton)
            .disabled(!tutorial.allowsAddButton)
        }
    }
    #endif

    @ViewBuilder
    private var browsingToolbarItems: some View {
        #if os(macOS)
        Menu {
            Button {
                let canAddText = store.canAdd(.text)
                if canAddText.allowed {
                    openAddWindow(for: .text)
                } else {
                    limitAlertMessage = canAddText.reason ?? String(localized: "Cannot add text cutling")

                }
            } label: {
                Label("Text Cutling", systemImage: "doc.text")
                        .accessibilityIdentifier("newTextCutling")
            }
            Button {
                let canAddImage = store.canAdd(.image)
                if canAddImage.allowed {
                    openAddWindow(for: .image)
                } else {
                    limitAlertMessage = canAddImage.reason ?? String(localized: "Cannot add image cutling")

                }
            } label: {
                Label("Image Cutling", systemImage: "photo")
            }
        } label: {
            Image(systemName: "plus")
        }
        .menuIndicator(.hidden)
        #endif
        
        Menu {
            Button {
                #if os(iOS)
                moreMenuTip.invalidate(reason: .actionPerformed)
                #endif
                mode = .selecting
            } label: {
                Label("Select Cutlings", systemImage: "checkmark.circle")
            }

            Button {
                #if os(iOS)
                moreMenuTip.invalidate(reason: .actionPerformed)
                #endif
                mode = .ordering
            } label: {
                Label("Reorder Cutlings", systemImage: "arrow.up.arrow.down")
            }
            .disabled(store.cutlings.count < 2)

            #if os(iOS)
            #if DEBUG
            Button {
                moreMenuTip.invalidate(reason: .actionPerformed)
                activeSheet = .keyboardSetup
            } label: {
                Label("Keyboard Setup", systemImage: keyboardNeedsAttention ? "exclamationmark.triangle" : "keyboard.badge.ellipsis")
            }
            #else
            if keyboardNeedsAttention {
                Button {
                    moreMenuTip.invalidate(reason: .actionPerformed)
                    activeSheet = .keyboardSetup
                } label: {
                    Label("Keyboard Setup", systemImage: "exclamationmark.triangle")
                }
            }
            #endif
            #endif

            Divider()

            Button {
                #if os(iOS)
                moreMenuTip.invalidate(reason: .actionPerformed)
                #endif
                showRecentlyDeleted = true
            } label: {
                Label("Recently Deleted", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
        }
        .menuIndicator(.hidden)
        .accessibilityLabel(String(localized: "More options"))
        #if os(iOS)
        .tutorialFrame(.moreButton)
        .disabled(!tutorial.allowsMoreButton)
        .modifier(MoreButtonTipModifier(
            recoverActive: tutorial.recoverWhereActive,
            moreTip: moreMenuTip,
            recoverTip: recoverWhereTip
        ))
        #endif
    }

    @ViewBuilder
    private var selectingPrimaryToolbarItems: some View {
        Button {
            mode = .browsing
        } label: {
            if #available(iOS 26, macOS 26, *) {
                Image(systemName: "xmark")
            } else {
                Text("Cancel")
            }
        }
    }

    @ViewBuilder
    private var orderingPrimaryToolbarItems: some View {
        Button {
            mode = .browsing
        } label: {
            if #available(iOS 26, macOS 26, *) {
                Image(systemName: "checkmark")
            } else {
                Text("Done")
            }
        }
    }

    @ViewBuilder
    private var selectingBottomToolbarItems: some View {
        Button {
            shareSelectedCutlings()
        } label: {
            Image(systemName: "square.and.arrow.up")
        }
        .disabled(selectedIDs.isEmpty)
        Spacer()
        Button(role: .destructive) {
            if !selectedIDs.isEmpty {
                showDeleteConfirmation = true
            }
        } label: {
            Image(systemName: "trash")
                .foregroundStyle(selectedIDs.isEmpty ? Color.secondary : Color.red)
        }
        .disabled(selectedIDs.isEmpty)
        .confirmationDialog(
            "Delete \(selectedIDs.count) item\(selectedIDs.count == 1 ? "" : "s")?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deleteSelectedCutlings()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private var orderingBottomToolbarItems: some View {
        Menu {
            Button {
                sortCutlings(by: .nameAscending)
            } label: {
                Label("Name (A → Z)", systemImage: "textformat.abc")
            }
            Button {
                sortCutlings(by: .nameDescending)
            } label: {
                Label("Name (Z → A)", systemImage: "textformat.abc")
            }
            Divider()
            Button {
                sortCutlings(by: .textFirst)
            } label: {
                Label("Text First", systemImage: "doc.text")
            }
            Button {
                sortCutlings(by: .imageFirst)
            } label: {
                Label("Images First", systemImage: "photo")
            }
            Divider()
            Button {
                sortCutlings(by: .shortestFirst)
            } label: {
                Label("Shortest First", systemImage: "text.line.first.and.arrowtriangle.forward")
            }
            Button {
                sortCutlings(by: .longestFirst)
            } label: {
                Label("Longest First", systemImage: "text.line.last.and.arrowtriangle.forward")
            }
            Divider()
            Button {
                sortCutlings(by: .reverse)
            } label: {
                Label("Reverse Order", systemImage: "arrow.up.arrow.down")
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down.circle")
        }
        Spacer()
    }

    // MARK: - Sorting

    private enum SortOrder {
        case nameAscending, nameDescending
        case textFirst, imageFirst
        case shortestFirst, longestFirst
        case reverse
    }

    private func sortCutlings(by order: SortOrder) {
        withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            switch order {
            case .nameAscending:
                store.sortCutlings { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            case .nameDescending:
                store.sortCutlings { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedDescending }
            case .textFirst:
                store.sortCutlings { lhs, rhs in
                    if lhs.kind == rhs.kind { return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending }
                    return lhs.kind == .text
                }
            case .imageFirst:
                store.sortCutlings { lhs, rhs in
                    if lhs.kind == rhs.kind { return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending }
                    return lhs.kind == .image
                }
            case .shortestFirst:
                store.sortCutlings { $0.plainValue.count < $1.plainValue.count }
            case .longestFirst:
                store.sortCutlings { $0.plainValue.count > $1.plainValue.count }
            case .reverse:
                store.reverseCutlings()
            }
        }
    }

    // MARK: - Move / Reorder

    private func moveCutlings(from source: IndexSet, to destination: Int) {
        store.moveCutlings(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Gesture Handling (mirrors reference exactly)

    #if os(iOS)
    private func onGestureChange(_ gesture: UIPanGestureRecognizer) {
        guard let view = gesture.view else { return }
        let position = gesture.location(in: view)
        let edgeThreshold: CGFloat = 320

        if let fallingIndex = filtered.indices.first(where: {
            cutlingLocations[filtered[$0].id]?.contains(position) == true
        }) {
            if selectionProperties.start == nil {
                selectionProperties.start = fallingIndex
                selectionProperties.isDeleteDrag = selectionProperties.previousIDs.contains(filtered[fallingIndex].id)
            }

            selectionProperties.end = fallingIndex

            if let start = selectionProperties.start, let end = selectionProperties.end {
                let range = (start > end ? end...start : start...end)
                let rangeIDs = Set(range.map { filtered[$0].id })

                if selectionProperties.isDeleteDrag {
                    selectionProperties.toBeDeletedIDs = selectionProperties.previousIDs.intersection(rangeIDs)
                } else {
                    selectionProperties.selectedIDs = selectionProperties.previousIDs.union(rangeIDs)
                }
            }
        }

        // Check scroll direction and calculate speed based on how deep into the edge zone
        if position.y < edgeThreshold {
            let depth = (edgeThreshold - position.y) / edgeThreshold // 0…1
            scrollProperties.speed = 3 + depth * 12 // 3…15
            scrollProperties.direction = .up
        } else if position.y > view.bounds.height - edgeThreshold {
            let depth = (position.y - (view.bounds.height - edgeThreshold)) / edgeThreshold // 0…1
            scrollProperties.speed = 3 + depth * 12 // 3…15
            scrollProperties.direction = .down
        } else {
            scrollProperties.speed = 0
            scrollProperties.direction = .none
        }
    }

    private func onGestureEnded() {
        // Remove IDs that were marked for deletion during a deselect-drag
        selectionProperties.selectedIDs.subtract(selectionProperties.toBeDeletedIDs)
        selectionProperties.toBeDeletedIDs = []

        // Commit the current selection as the new baseline
        selectionProperties.previousIDs = selectionProperties.selectedIDs
        selectionProperties.start = nil
        selectionProperties.end = nil
        selectionProperties.isDeleteDrag = false

        resetScrollTimer()
    }

    private func resetScrollTimer() {
        scrollProperties.manualScrollOffset = 0
        scrollProperties.timer?.invalidate()
        scrollProperties.timer = nil
        scrollProperties.direction = .none
        scrollProperties.speed = 0
    }
    #endif

    // MARK: - Tap Selection

    private func toggleSelection(for cutling: Cutling) {
        #if os(iOS)
        if selectionProperties.selectedIDs.contains(cutling.id) {
            selectionProperties.selectedIDs.remove(cutling.id)
        } else {
            selectionProperties.selectedIDs.insert(cutling.id)
        }
        // Commit after tap, just like the reference
        selectionProperties.previousIDs = selectionProperties.selectedIDs
        #endif
        #if os(macOS)
        if selectedCutlingIDs.contains(cutling.id) {
            selectedCutlingIDs.remove(cutling.id)
        } else {
            selectedCutlingIDs.insert(cutling.id)
        }
        #endif
    }

    // MARK: - Delete

    /// State-driven disappearance: animate the card out via `disappearingIDs`,
    /// then remove from the store once the animation finishes. Sidesteps the
    /// context-menu dismissal transaction that was swallowing `withAnimation`.
    private func beginDisappear(_ item: Cutling) {
        guard !disappearingIDs.contains(item.id) else { return }
        let duration: Double = reduceMotion ? 0.15 : 0.35
        disappearingIDs.insert(item.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                store.delete(item)
            }
            disappearingIDs.remove(item.id)
        }
    }

    private func deleteSelectedCutlings() {
        let idsToDelete = selectedIDs
        let cutlingsToDelete = store.cutlings.filter { idsToDelete.contains($0.id) }
        showDeleteConfirmation = false
        withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            for cutling in cutlingsToDelete {
                store.delete(cutling)
            }
        }
        Task { @MainActor in
            #if os(iOS)
            selectionProperties = .init()
            #endif
            #if os(macOS)
            selectedCutlingIDs.removeAll()
            #endif
            mode = .browsing
        }
    }
    
    // MARK: - Share

    private func shareSelectedCutlings() {
        let selected = store.cutlings.filter { selectedIDs.contains($0.id) }
        guard !selected.isEmpty else { return }

        #if os(iOS)
        let imageStore = store
        Task { @MainActor in
            // Fan-out LP metadata fetches for any URL-bearing text cutlings so
            // the share sheet shows hero/favicon previews.
            let metadataMap: [UUID: LPLinkMetadata] = await withTaskGroup(of: (UUID, LPLinkMetadata?).self) { group in
                for cutling in selected where cutling.kind == .text {
                    let trimmed = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard let url = URL(string: trimmed),
                          let scheme = url.scheme,
                          ["http", "https", "ftp"].contains(scheme.lowercased()) else { continue }
                    let id = cutling.id
                    group.addTask {
                        let metadata = await CutlingActivityItemSource.fetchLinkMetadata(for: url)
                        return (id, metadata)
                    }
                }
                var result: [UUID: LPLinkMetadata] = [:]
                for await (id, metadata) in group {
                    if let metadata { result[id] = metadata }
                }
                return result
            }

            var items: [Any] = []
            for cutling in selected {
                switch cutling.kind {
                case .text:
                    items.append(CutlingActivityItemSource(cutling: cutling, linkMetadata: metadataMap[cutling.id]))
                case .image:
                    if let filename = cutling.imageFilename,
                       let data = imageStore.loadImageData(named: filename) {
                        items.append(CutlingActivityItemSource(cutling: cutling, imageData: data))
                    }
                }
            }
            guard !items.isEmpty else { return }

            hostWindow.presentShareSheet(items: items)
        }
        #endif
        #if os(macOS)
        var items: [Any] = []
        for cutling in selected {
            switch cutling.kind {
            case .text:
                let trimmed = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if let url = URL(string: trimmed),
                   let scheme = url.scheme, ["http", "https", "ftp"].contains(scheme.lowercased()) {
                    items.append(url)
                } else {
                    items.append(cutling.writtenText)
                }
            case .image:
                if let filename = cutling.imageFilename,
                   let data = store.loadImageData(named: filename),
                   let image = NSImage(data: data) {
                    items.append(NSPreviewRepresentingActivityItem(item: image, title: cutling.name, image: image, icon: nil))
                }
            }
        }
        guard !items.isEmpty else { return }

        let picker = NSSharingServicePicker(items: items)
        guard let window = NSApp.keyWindow,
              let contentView = window.contentView else { return }
        picker.show(relativeTo: .zero, of: contentView, preferredEdge: .minY)
        #endif
    }

    // MARK: - Scroll to New Item
    
    private func scrollToBottom() {
        #if os(iOS)
        withAccessibleAnimation(.spring(duration: 0.5, bounce: 0.3)) {
            scrollGrid(toCard: nil)
        }
        #endif
        #if os(macOS)
        // On macOS, we can use the same approach if needed
        // For now, the list is typically smaller and visible
        #endif
    }

    // MARK: - Menu Commands (macOS)

    #if os(macOS)
    private func updateMenuCommands() {
        menuCommands.enterSelectMode = { mode = .selecting }
        menuCommands.enterReorderMode = { mode = .ordering }
        menuCommands.deleteSelected = {
            if !selectedIDs.isEmpty {
                showDeleteConfirmation = true
            }
        }
        menuCommands.selectedCount = selectedIDs.count
        menuCommands.cutlingsCount = store.cutlings.count
    }
    #endif

    // MARK: - Drag & Drop

    @MainActor
    private func handleDroppedItem(_ item: DroppedItem) {
        switch item {
        case .cutling(let cutling, let imageData):
            handleDroppedCutling(cutling, imageData: imageData)
        case .image(let data):
            handleDroppedImage(data: data)
        case .url(let url):
            handleDroppedURL(url)
        case .text(let text):
            handleDroppedText(text)
        }
    }

    @MainActor
    private func handleDroppedCutling(_ cutling: Cutling, imageData: Data?) {
        // Same cutling dropped back on itself: no-op
        if store.cutlings.contains(where: { $0.id == cutling.id }) { return }

        switch cutling.kind {
        case .text:
            if store.findDuplicateText(value: cutling.plainValue) != nil {
                showDuplicateNotice()
                return
            }
            var draft = textDraft(plain: cutling.plainValue, markdown: cutling.textFormat == .rich ? cutling.value : nil)
            if draft.format == nil, cutling.textFormat == .code { draft.format = .code }
            draft.name = cutling.name
            draft.icon = cutling.icon
            draft.color = cutling.color
            draft.inputTypeTriggers = cutling.inputTypeTriggers
            draft.expiresAt = cutling.expiresAt
            present(draft)
        case .image:
            guard let data = imageData else {
                dropNotice = DropNotice(
                    title: "Couldn't Read Image",
                    message: String(localized: "The dropped image couldn't be loaded.")
                )
                return
            }
            if store.findDuplicateImage(data: data) != nil {
                showDuplicateNotice()
                return
            }
            present(NewCutlingDraft(
                kind: .image,
                name: cutling.name,
                imageData: data,
                expiresAt: cutling.expiresAt
            ))
        }
    }

    @MainActor
    private func handleDroppedImage(data: Data) {
        if store.findDuplicateImage(data: data) != nil {
            showDuplicateNotice()
            return
        }
        present(NewCutlingDraft(
            kind: .image,
            name: String(localized: "Shared Image"),
            imageData: data
        ))
    }

    @MainActor
    private func handleDroppedURL(_ url: URL) {
        guard !url.isFileURL else { return }
        if store.findDuplicateText(value: url.absoluteString) != nil {
            showDuplicateNotice()
            return
        }
        present(NewCutlingDraft(
            kind: .text,
            text: url.absoluteString
        ))
    }

    @MainActor
    private func handleDroppedText(_ text: String) {
        let (finalText, wasTruncated) = truncatedForCutling(text)
        if store.findDuplicateText(value: finalText) != nil {
            showDuplicateNotice()
            return
        }
        present(NewCutlingDraft(
            kind: .text,
            text: finalText,
            wasTruncated: wasTruncated
        ))
    }

    /// Opens the editor for what the person dropped or pasted. At the free limit the unlock sheet opens first, and its
    /// Continue brings the editor back with the item in it, so nothing they were adding is lost.
    @MainActor
    private func present(_ draft: NewCutlingDraft) {
        let check = store.canAdd(draft.kind)
        if check.allowed {
            activeSheet = .newCutling(draft)
            return
        }
        #if os(iOS)
        unlockDraft = store.needsUnlock ? draft : nil
        #endif
        limitAlertMessage = check.reason ?? String(localized: "Cannot add more cutlings.")
    }

    /// A text draft that keeps formatting when it fits, else trimmed plain text.
    private func textDraft(plain: String, markdown: String?) -> NewCutlingDraft {
        if let markdown,
           RichText.plainText(markdown).count <= store.textLimit(excluding: nil),
           markdown.count <= RichText.maxStoredLength {
            return NewCutlingDraft(kind: .text, text: markdown, format: .rich)
        }
        let (text, wasTruncated) = truncatedForCutling(plain)
        return NewCutlingDraft(kind: .text, text: text, wasTruncated: wasTruncated)
    }

    private func truncatedForCutling(_ text: String) -> (String, Bool) {
        if text.count > store.textLimit(excluding: nil) {
            return (String(text.prefix(store.textLimit(excluding: nil))), true)
        }
        return (text, false)
    }

    @MainActor
    private func showDuplicateNotice() {
        dropNotice = DropNotice(
            title: "Already Saved",
            message: String(localized: "A matching cutling already exists.")
        )
    }
}

// MARK: - Grid Drag Drop

/// From iOS and macOS 27 the grid's cards move with Apple's own reorder container and leave the app through its drag
/// container (reordering-items-in-lists-stacks-grids-and-custom-layouts, WWDC26 session 271): `reorderContainer` scopes
/// the move, with a collection per group, `dragContainer` gives the dragged card its transfer representations, and the
/// outer `dropDestination` still takes what other apps drop in. Before 27 this does nothing and `LegacyGridDrop` works.
private struct ReorderGridModifier: ViewModifier {
    let isEnabled: Bool
    /// The cards that moved, whether the group they landed in is the pinned one, and the card they landed before (nil: the end).
    let move: (_ sources: [UUID], _ pinned: Bool, _ before: UUID?) -> Void
    let payloads: ([UUID]) -> [CutlingPayload]

    func body(content: Content) -> some View {
        if #available(iOS 27, macOS 27, *) {
            content
                .reorderContainer(for: CutlingPayload.self, in: Bool.self, isEnabled: isEnabled) { difference in
                    switch difference.destination.position {
                    case .before(let id): move(difference.sources, difference.destination.collectionID, id)
                    case .end: move(difference.sources, difference.destination.collectionID, nil)
                    }
                }
                .dragContainer(for: CutlingPayload.self) { payloads($0) }
        } else {
            content
        }
    }
}

/// The drop side of the card's own drag before iOS and macOS 27.
private struct LegacyGridDrop: ViewModifier {
    let delegate: GridDropDelegate

    func body(content: Content) -> some View {
        if #available(iOS 27, macOS 27, *) {
            content
        } else {
            content.onDrop(of: [.cutling], delegate: delegate)
        }
    }
}

/// The drop side of dragging a card to a new place: it takes only the grid's own drag, says "move" so no copy badge
/// shows, tells the grid when the card enters a cell, and when it lands.
private struct GridDropDelegate: DropDelegate {
    let accepts: () -> Bool
    let entered: () -> Void
    let landed: () -> Bool

    func validateDrop(info: DropInfo) -> Bool { accepts() }
    func dropEntered(info: DropInfo) { entered() }
    /// Entering can come before the drag's item is asked for (iOS 17), so a card the finger rests on is also tried on update;
    /// the grid ignores a card it has already traded with.
    func dropUpdated(info: DropInfo) -> DropProposal? { entered(); return DropProposal(operation: .move) }
    func performDrop(info: DropInfo) -> Bool { landed() }
}

#if os(iOS)
/// Before iOS 27 nothing tells the grid that a drag of its own card is over when it is let go where no drop handler of the
/// grid is (over the title, in the navigation bar): the cards the held card passed would stay in the order it left them.
/// A drop interaction on the whole window hears every drag session end (`dropInteraction(_:sessionDidEnd:)`, UIKit), and
/// takes only the app's own `.cutling` drags, so what other apps drop in is not touched. A landed card has been saved
/// by then, so ending again changes nothing.
private struct LegacyDragEnd: UIViewRepresentable {
    let ended: () -> Void

    func makeUIView(context: Context) -> DragEndView { DragEndView(ended: ended) }
    func updateUIView(_ view: DragEndView, context: Context) { view.ended = ended }

    final class DragEndView: UIView, UIDropInteractionDelegate {
        var ended: () -> Void
        private var interaction: UIDropInteraction?
        private weak var host: UIView?

        init(ended: @escaping () -> Void) {
            self.ended = ended
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }
        required init?(coder: NSCoder) { fatalError() }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let interaction, let host { host.removeInteraction(interaction) }
            interaction = nil
            guard #unavailable(iOS 27), let window else { return }
            let drop = UIDropInteraction(delegate: self)
            window.addInteraction(drop)
            interaction = drop
            host = window
        }

        func dropInteraction(_ interaction: UIDropInteraction, canHandle session: UIDropSession) -> Bool {
            session.localDragSession != nil && session.hasItemsConforming(toTypeIdentifiers: [UTType.cutling.identifier])
        }

        func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: UIDropSession) -> UIDropProposal {
            UIDropProposal(operation: .cancel)
        }

        func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnd session: UIDropSession) {
            ended()
        }
    }
}
#endif

// MARK: - Dropped Item Transferable

enum DroppedItem: Transferable {
    case cutling(Cutling, imageData: Data?)
    case image(Data)
    case url(URL)
    case text(String)

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .cutling) { data in
            let payload = try JSONDecoder().decode(CutlingPayload.self, from: data)
            return DroppedItem.cutling(payload.cutling, imageData: payload.imageData)
        }
        DataRepresentation(importedContentType: .image) { data in
            DroppedItem.image(data)
        }
        ProxyRepresentation(importing: { (url: URL) in
            DroppedItem.url(url)
        })
        ProxyRepresentation(importing: { (text: String) in
            DroppedItem.text(text)
        })
    }
}

// MARK: - Zoom Transition

#if os(iOS)
extension View {
    /// Zooms a pushed or presented view out of the view marked `zoomSource` with the same id (iOS 18); iOS 17 keeps
    /// the standard push and sheet.
    @ViewBuilder
    func zoomTransition(sourceID: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }

    /// The view a `zoomTransition` with the same id zooms out of (iOS 18).
    @ViewBuilder
    func zoomSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }
}
#endif

// MARK: - Pan Gesture Recognizer

#if os(iOS)
@available(iOS 18.0, *)
struct PanGestureRecognizer: UIGestureRecognizerRepresentable {
    var handle: (UIPanGestureRecognizer) -> ()
    
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        return UIPanGestureRecognizer()
    }
    
    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {}
    
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        handle(recognizer)
    }
}
#endif

// MARK: - Pan Gesture Modifier

#if os(iOS)
struct PanGestureModifier: ViewModifier {
    let isSelecting: Bool
    @Binding var panGesture: UIPanGestureRecognizer?
    let onPanChange: (UIPanGestureRecognizer) -> Void
    let onPanEnd: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .gesture(
                    PanGestureRecognizer { gesture in
                        if panGesture == nil {
                            panGesture = gesture
                            gesture.isEnabled = isSelecting
                        }
                        switch gesture.state {
                        case .began, .changed:
                            onPanChange(gesture)
                        case .ended, .cancelled, .failed:
                            onPanEnd()
                        default:
                            break
                        }
                    }
                )
        } else {
            content
        }
    }
}
#endif

// MARK: - Helper View Modifiers

private struct SubtitleModifier: ViewModifier {
    let count: Int
    /// What the free limit counts (the starter "Try Me" cutling is left out).
    let counted: Int
    @ObservedObject private var purchases = PurchaseManager.shared

    /// "4 of 5 free" on a free copy, so the unlock ask is never a surprise; "12 Cutlings" once unlocked.
    private var label: String {
        purchases.isUnlocked
            ? String(localized: "\(count) Cutlings")
            : String(localized: "\(counted) of \(Unlock.freeLimit) free")
    }

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .navigationSubtitle(label)
        #endif
        #if os(iOS)
        if #available(iOS 26, *) {
            content
                .navigationSubtitle(label)
        } else {
            content
        }
        #endif
    }
}

struct SheetsModifier: ViewModifier {
    @EnvironmentObject var store: CutlingStore
    @Binding var selectedItem: Cutling?

    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    func body(content: Content) -> some View {
        content
            #if os(macOS)
            .onChange(of: selectedItem) { _, newItem in
                if let item = newItem {
                    openWindow(id: "editCutling", value: item.id)
                    selectedItem = nil
                }
            }
            #endif
    }
}

struct DropNotice: Identifiable {
    let id = UUID()
    let title: LocalizedStringKey
    let message: String
}

struct AlertsModifier: ViewModifier {
    @Binding var limitAlertMessage: String?
    @Binding var dropNotice: DropNotice?
    @Binding var unlockDraft: NewCutlingDraft?
    let openDraft: (NewCutlingDraft) -> Void

    func body(content: Content) -> some View {
        content
            .limitAlert($limitAlertMessage, draft: $unlockDraft, open: openDraft)
            .alert(
                dropNotice?.title ?? "",
                isPresented: Binding(
                    get: { dropNotice != nil },
                    set: { if !$0 { dropNotice = nil } }
                ),
                presenting: dropNotice
            ) { _ in
                Button("OK", role: .cancel) {}
            } message: { notice in
                Text(notice.message)
            }
    }
}

struct ChangeHandlersModifier: ViewModifier {
    let mode: MainContentMode
    let lastAddedCutlingID: UUID?
    @Binding var selectedItem: Cutling?
    @Binding var activeSheet: ActiveSheet?
    @Binding var hasScrolledToNew: Bool
    let onModeChange: (MainContentMode) -> Void
    let onScrollToNew: () -> Void

    @Environment(\.requestReview) private var requestReview
    @AppStorage("lastVersionPromptedForReview") private var lastVersionPromptedForReview = ""

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: mode) { _, newValue in
                onModeChange(newValue)
            }
            .onChange(of: lastAddedCutlingID) { _, newID in
                guard newID != nil, !hasScrolledToNew else { return }
                hasScrolledToNew = true

                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(100))
                    onScrollToNew()

                    try? await Task.sleep(for: .seconds(1))
                    hasScrolledToNew = false
                }

                requestReviewIfAppropriate()
            }
            .onChange(of: selectedItem) { old, new in
                if old != nil, new == nil {
                    requestReviewIfAppropriate()
                }
            }
            #if os(iOS)
            .onChange(of: activeSheet) { old, new in
                if old != nil, new == nil {
                    requestReviewIfAppropriate()
                }
            }
            #endif
    }

    private func requestReviewIfAppropriate() {
        #if DEBUG
        // Screenshot and promo runs never show the rating sheet.
        if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE") { return }
        #endif
        let pasteCount = UserDefaults(suiteName: appGroupID)?.integer(forKey: "keyboardPasteCount") ?? 0

        guard pasteCount >= 5,
              currentAppVersion != lastVersionPromptedForReview else {
            return
        }

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            requestReview()
            lastVersionPromptedForReview = currentAppVersion
        }
    }
}

// MARK: - Preview

#Preview {
    MainContentView()
        .environmentObject(CutlingStore.shared)
    #if os(macOS)
        .frame(width: 400, height: 500)
    #endif
}

#endif

