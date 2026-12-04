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
    var deleteSelected: (() -> Void)?
    var selectedCount: Int = 0
    var cutlingsCount: Int = 0
}
#endif

// MARK: - Mode Enum

enum MainContentMode: Equatable {
    case browsing
    case selecting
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
    @Environment(\.scenePhase) private var scenePhase
    /// New windows: the Mac's add and edit windows, and a card's editor on iPad and the iPhone Duo.
    @Environment(\.openWindow) var openWindow

    // MARK: Parent Bindings
    @Binding var activeSheet: ActiveSheet?
    @Binding var pendingOpenCutlingID: UUID?
    @Binding var copiedCutlingName: String?

    @State private var clipboardNotice: ClipboardNotice?

    // MARK: Navigation
    @State var selectedItem: Cutling? = nil
    @State private var showRecentlyDeleted = false
    @State var limitAlertMessage: String?
    /// The cutling the + menu was starting when the free limit stopped it; the unlock sheet's Continue opens it.
    @State private var unlockDraft: NewCutlingDraft?
    /// A duplicate or a restore waiting for the unlock sheet (iPhone and iPad).
    @State var unlockWaiting: UnlockWaiting?
    @State var dropNotice: DropNotice?

    // MARK: Search
    @State private var searchText = ""
    /// Whether the Pinned group is folded, kept per device.
    @AppStorage("pinnedGroupFolded") private var pinnedFolded = false
    @State private var searchIsPresented = false

    // MARK: Mode & Selection
    @State private var mode: MainContentMode = .browsing
    @State private var showBottomBar = false
    @State private var showDeleteConfirmation = false
    /// The card whose "Copied" confirmation shows.
    @State var copiedID: UUID?
    @State var infoItem: Cutling?
    /// The card being renamed from its menu, and the name being typed.
    @State var renameItem: Cutling?
    @State var renameDraft = ""
    /// The card whose icon and colour its menu's Choose Icon is changing.
    @State var iconItem: Cutling?
    @State var fillRequest: FillRequest?
    @State private var scrollRequest: GridScrollRequest?
    /// The cards Select mode has selected, which the grid's collection view keeps and tells the screen.
    @State private var selectedCutlingIDs: Set<UUID> = []
    #if os(macOS)
    @State private var menuCommands = MainContentCommands()
    #endif

    // MARK: Grid Tracking
    #if os(iOS)
    /// The window this grid sits in, for the share sheet it and its cards present.
    @State var hostWindow = HostWindow()
    /// The window's width class, which keys the toolbar's items: an iPhone Duo unfolding moves the bar's items from the
    /// outer screen's side bar to the inner one's, and items that are zoom transition sources came back as an empty capsule
    /// until the app relaunched (iOS 27.2). Items rebuilt for the new width class keep their buttons and their zoom.
    @Environment(\.horizontalSizeClass) private var toolbarWidthClass
    #endif
    @State private var hasScrolledToNew = false

    // MARK: Transitions (iOS)
    #if os(iOS)
    @Namespace private var zoomNamespace
    /// The card the editor zooms out of: its id and its frame in the grid, taken when it was opened.
    private let addButtonZoomID = "addButton"
    private let keyboardButtonZoomID = "keyboardButton"

    // MARK: TipKit (iOS)
    private let moreMenuTip = MoreMenuTip()
    private let recoverWhereTip = RecoverWhereTip()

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

    /// What the grid shows, in pinned-first order (`Cutling.pinnedFirst`, the rule every list shares).
    private var shown: (pinned: [Cutling], rest: [Cutling]) {
        let live = store.cutlings.filter { !$0.isExpired }
        return searchText.isEmpty ? Cutling.pinnedFirst(live) : Cutling.pinnedFirst(live.filter { $0.matchesSearch(searchText) })
    }

    /// Cross-platform accessor for the current selected IDs.
    private var selectedIDs: Set<UUID> { selectedCutlingIDs }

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
        banner(Text("Copied \"\(name)\""), symbol: "checkmark.circle.fill", tint: Cutling.defaultTint)
    }

    /// What Add from Clipboard says when no draft opens: nothing readable was copied, or it is already a cutling.
    enum ClipboardNotice { case nothing, duplicate }

    @ViewBuilder
    private func noticeBanner(_ notice: ClipboardNotice) -> some View {
        switch notice {
        case .nothing: banner(Text("Nothing to save from the clipboard"), symbol: "clipboard", tint: .secondary)
        case .duplicate: banner(Text("Already saved"), symbol: "checkmark.circle.fill", tint: Cutling.defaultTint)
        }
    }

    @ViewBuilder
    private func banner(_ text: Text, symbol: String, tint: Color) -> some View {
        let content = Label {
            text
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(tint)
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
                .sheet(item: $infoItem) { item in
                    CutlingInfoView(item: item)
                        .environmentObject(store)
                }
                .background(cardMenuPresenters)
                .sheet(item: $fillRequest) { request in
                    FillInForm(cutling: request.item, actionTitle: "Copy",
                               runShortcut: { await ShortcutRunner.shared.run($0, input: $1) }) { values in
                        copyFilled(request, values: values)
                    } onCancel: {
                        fillRequest = nil
                    }
                }
                #endif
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
                .onReceive(NotificationCenter.default.publisher(for: KeyboardStatus.changed)) { _ in refreshKeyboardStatus() }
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
                .overlay(alignment: .bottom) {
                    if let notice = clipboardNotice {
                        noticeBanner(notice)
                            .padding(.bottom, 12)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .allowsHitTesting(false)
                            .accessibilityIdentifier("clipboardBanner")
                    }
                }
                .animation(.spring(duration: 0.35, bounce: 0.2), value: clipboardNotice)
                .onChange(of: clipboardNotice) { _, notice in
                    guard notice != nil else { return }
                    Task {
                        try? await Task.sleep(for: .seconds(1.8))
                        withAccessibleAnimation(.easeOut(duration: 0.25)) { clipboardNotice = nil }
                    }
                }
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
                                    initialFromClipboard: draft.fromClipboard,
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
                        } else {
                            clipboardNotice = .duplicate
                        }
                    } else {
                        let clipboard = CutlingPasteboard.readText(allowHTML: true)
                        if let string = clipboard.plain, !string.isEmpty {
                            if store.findDuplicateText(value: string) == nil {
                                var draft = textDraft(plain: string, markdown: clipboard.markdown)
                                draft.fromClipboard = true
                                present(draft)
                            } else {
                                clipboardNotice = .duplicate
                            }
                        } else {
                            clipboardNotice = .nothing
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
        #if DEBUG && os(iOS)
        .onAppear {
            // `-OPEN_TRY_IT`: the keyboard journey starts on the setup guide's Try It page, with no taps through the toolbar and the guide.
            if ProcessInfo.processInfo.arguments.contains("-OPEN_TRY_IT") { DispatchQueue.main.async { activeSheet = .keyboardSetup } }
        }
        #endif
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
                // A tap on the card opens the editor for both the edit and delete steps.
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
        gridScrollView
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
        // An iPad keyboard's ⌘N and ⌘F, as Notes and Shortcuts have them (shown in the list a held ⌘ brings up); with a
        // keyboard attached no key reached the + button or the search field.
        .background {
            Group {
                // Select mode hides +, so ⌘N rests with it.
                Button("New Text Cutling") { newTextCutling() }.keyboardShortcut("n", modifiers: .command)
                    .disabled(mode != .browsing)
                Button("Search") { searchIsPresented = true }.keyboardShortcut("f", modifiers: .command)
            }
            .opacity(0).frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(true)
            .disabled(!tutorial.allowsAddButton)
        }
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
        }
    }
    
    @ViewBuilder
    private var bottomToolbarContent: some View {
        switch mode {
        case .selecting:
            selectingBottomToolbarItems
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
                "Delete \(selectedIDs.count) Cutlings?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    deleteSelectedCutlings()
                }
                Button("Cancel", role: .cancel) {}
            }
        case .browsing:
            EmptyView()
        }
    }
    #endif
    
    // MARK: - Mode Change Handler
    
    private func handleModeChange(_ newValue: MainContentMode) {
        if newValue != .selecting {
            selectedCutlingIDs.removeAll()
        }

        withAccessibleAnimation {
            if newValue != .browsing {
                searchText = ""
                searchIsPresented = false
            }
            showBottomBar = newValue != .browsing
        }
    }

    // MARK: - Grid

    /// What the grid shows, or the empty state when there is nothing to show.
    @ViewBuilder
    private var gridScrollView: some View {
        let groups = shown
        if groups.pinned.isEmpty && groups.rest.isEmpty {
            ScrollView {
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
            }
        } else {
            #if os(iOS)
            CutlingGridView(
                store: store,
                pinned: groups.pinned,
                rest: groups.rest,
                showsGroups: searchText.isEmpty && !groups.pinned.isEmpty,
                pinnedFolded: pinnedFolded,
                isSelecting: mode == .selecting,
                canReorder: mode == .browsing && searchText.isEmpty,
                showsTip: mode == .selecting,
                copiedID: copiedID,
                zoomNamespace: zoomNamespace,
                tutorial: GridTutorial(
                    isActive: tutorial.isActive,
                    targetID: store.lastAddedCutlingID,
                    targetMode: tutorial.cardMode(isTarget: true),
                    otherMode: tutorial.cardMode(isTarget: false)
                ),
                scrollRequest: scrollRequest,
                selectedIDs: $selectedCutlingIDs,
                actions: cardActions,
                toggleFold: {
                    pinnedFolded.toggle()
                    // A folded card can't be seen or tapped, so it leaves the selection, as Delete and Share act on what shows.
                    if pinnedFolded { selectedCutlingIDs.subtract(groups.pinned.map(\.id)) }
                },
                move: applyReorder
            )
            // Under the bars, so the title and the search field follow the cards' scrolling; UIKit insets the cards.
            .ignoresSafeArea()
            // The stand-in measures from the same corner as the cards: the grid ignores the safe area, so the stand-in does too.
            .background(HostWindowReader(host: hostWindow))
            #endif
        }
    }

    #if os(iOS)
    /// A group's cards were dropped in a new order: only the cutlings that moved are saved and synced.
    private func applyReorder(_ order: [UUID]) {
        store.setSortOrders(GridReorder.sortOrders(all: store.cutlings.map { ($0.id, $0.sortOrder) }, group: order))
    }

    /// Scrolls the grid to a card, centred, or to its end when `card` is nil.
    private func scrollGrid(toCard card: UUID?) {
        scrollRequest = GridScrollRequest(card: card)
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
                    newTextCutling()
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

    /// A new text cutling's editor, or the unlock hand-off at the free limit: the + menu's Text Cutling and ⌘N.
    private func newTextCutling() {
        let canAddText = store.canAdd(.text)
        if canAddText.allowed {
            activeSheet = .newCutling(NewCutlingDraft(kind: .text))
        } else {
            unlockDraft = NewCutlingDraft(kind: .text)
            limitAlertMessage = canAddText.reason ?? String(localized: "Cannot add text cutling")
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
            "Delete \(selectedIDs.count) Cutlings?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deleteSelectedCutlings()
            }
            Button("Cancel", role: .cancel) {}
        }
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

    // MARK: - Delete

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
            selectedCutlingIDs.removeAll()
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

    /// A whole cutling dropped from another window or device is copied as it is, as Duplicate copies one: its text and
    /// format, icon, colour, input types as the person set them, pin and Auto-Delete, under a new id, with the picture
    /// that came with it. At the free limit the unlock sheet asks first, with the copy waiting; another limit says which.
    @MainActor
    private func handleDroppedCutling(_ cutling: Cutling, imageData: Data?) {
        // Same cutling dropped back on itself: no-op
        if store.cutlings.contains(where: { $0.id == cutling.id }) { return }
        if cutling.kind == .text, store.findDuplicateText(value: cutling.plainValue) != nil {
            showDuplicateNotice()
            return
        }
        if cutling.kind == .image {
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
        }
        var copy = cutling
        copy.id = UUID()
        copy.imageFilename = nil
        copy.createdDate = Date()
        let check = store.canAdd(copy)
        guard check.allowed else {
            if store.needsUnlock {
                unlockWaiting = UnlockWaiting(icon: copy.icon, onUnlocked: { addDropped(copy, imageData: imageData) })
            } else {
                limitAlertMessage = check.reason ?? String(localized: "Cannot add more cutlings.")
            }
            return
        }
        addDropped(copy, imageData: imageData)
    }

    @MainActor
    private func addDropped(_ copy: Cutling, imageData: Data?) {
        var copy = copy
        if copy.kind == .image {
            guard let data = imageData, let stored = store.saveImageData(data, for: copy.id) else {
                dropNotice = DropNotice(title: "Couldn't Read Image",
                                        message: String(localized: "The dropped image couldn't be loaded."))
                return
            }
            copy.imageFilename = stored
        }
        store.add(copy)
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
    func zoomSource(id: some Hashable, in namespace: Namespace.ID, cornerRadius: CGFloat? = nil) -> some View {
        if #available(iOS 18, *) {
            if let cornerRadius {
                // The zoom morphs between the editor and this shape: the card's continuous 24 pt corners, not a square.
                matchedTransitionSource(id: id, in: namespace) { $0.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)) }
            } else {
                matchedTransitionSource(id: id, in: namespace)
            }
        } else {
            self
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
        // Past the free five (cutlings saved before the limit existed) a ratio such as "55 of 5" means nothing: the count.
        purchases.isUnlocked || counted > Unlock.freeLimit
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

