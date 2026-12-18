//
//  MacPickerView.swift
//  Cutling: the Mac picker, one glass panel under the menu bar icon and beside the pointer (direction A,
//  docs/plans/mac-picker/README.md). State and rules live in MacPickerModel; this draws them.
//

#if os(macOS)
import SwiftUI
import AppKit
import TipKit

private typealias Style = MacPickerStyle

struct MacPickerView: View {
    @Bindable var model: MacPickerModel
    @EnvironmentObject private var store: CutlingStore
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("captureClipboardHistory") private var captureClipboardHistory = true
    // Read so a change in Settings redraws the label that says Copy or Paste.
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @FocusState private var searchFocused: Bool
    @Namespace private var glassNamespace

    /// The tour: one tip, on History (a copy can be kept with +). Only what a person would otherwise miss has a tip.
    private let tipGroup = TipGroup(.ordered) {
        HistoryTabTip()
    }
    /// Fires the first time a cutling lands in Recently Deleted, once the ordered tour has nothing to show.
    private let recentlyDeletedTip = RecentlyDeletedButtonTip()

    /// The History tip shows only while the person is on History: the picker never switches tab by itself, so ⌘⇧V
    /// always opens on Saved, and nothing pops over the list as it appears.
    private var shownTip: (any Tip)? {
        model.tab == .history && tipGroup.currentTip is HistoryTabTip ? tipGroup.currentTip : nil
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.12) : .spring(response: 0.24, dampingFraction: 0.88)
    }

    var body: some View {
        // One toolbar that stays where it is and morphs, as iOS 26's navigation bar does on a push: the search field
        // becomes the fill-in's field, Back materialises on the leading edge, New and More melt into the field.
        // Only the content under it is pushed.
        VStack(spacing: 0) {
            header
            ZStack(alignment: .bottom) {
                if let session = model.fill {
                    MacPickerFillInBody(model: model, session: session, pastes: model.pastes)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    VStack(spacing: 0) {
                        scopeBar
                        listArea
                    }
                    .transition(.move(edge: .leading).combined(with: .opacity))
                    if model.showsAccessBar { accessBar }
                }
            }
            .frame(maxHeight: .infinity)
            .clipped()
        }
        .frame(width: Style.Panel.w, height: Style.Panel.h)
        // The panel mirrors for a right-to-left language even when its window was not told: Back, the field, the step and the buttons swap sides.
        .environment(\.layoutDirection, Locale.Language(identifier: Locale.preferredLanguages.first ?? "en").characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
        .modifier(PanelContainerShape())
        .clipped()
        .animation(animation, value: model.fill != nil)
        .background(PickerWindowReader(model: model))
        .onAppear {
            model.doors = PickerDoors(
                openWindow: { openWindow(id: $0) },
                openEditor: { openWindow(id: "editCutling", value: $0) },
                openSettings: { openSettings() }
            )
            model.opened()
        }
        .onDisappear { model.closed() }
        #if DEBUG
        .task { await runSnapshotDriver() }
        .onReceive(PromoTakeDirector.shared.$requestedTab) { requested in
            if let requested { model.choose(requested) }
        }
        #endif
        .onChange(of: model.fill == nil) { _, isList in
            if isList { DispatchQueue.main.async { searchFocused = true } }
        }
        .onChange(of: model.searchText) { _, _ in model.clearArmed = false }
        .onChange(of: shownTip == nil) { _, _ in model.tourActive = shownTip != nil }
    }

    // MARK: Top bar

    /// One field between Back and New/More. On macOS 26 and later they sit in one `GlassEffectContainer`, each with a
    /// `glassEffectID`: the field keeps its glass and moves, Back materialises, and New and More, leaving with
    /// `.matchedGeometry`, flow into the field (SwiftUICore.swiftinterface:3530 GlassEffectTransition, :11708, :22766, :3085).
    private var header: some View {
        Group {
            if #available(macOS 26.0, *) {
                GlassEffectContainer(spacing: Style.Circle.gap) {
                    HStack(spacing: Style.Circle.gap) {
                        if model.fill != nil {
                            MacPickerFillInBack(model: model)
                                .glassEffectID("back", in: glassNamespace)
                                .glassEffectTransition(.materialize)
                        }
                        barField
                            .glassEffect(.regular, in: .capsule)
                            .glassEffectID("field", in: glassNamespace)
                        if model.fill == nil {
                            // Leaving, each morphs into the nearest glass in the container: the field beside it.
                            plusMenu.glassEffectID("plus", in: glassNamespace).glassEffectTransition(.matchedGeometry)
                            moreMenu.glassEffectID("more", in: glassNamespace).glassEffectTransition(.matchedGeometry)
                        }
                    }
                }
            } else {
                HStack(spacing: Style.Circle.gap) {
                    if model.fill != nil { MacPickerFillInBack(model: model).transition(.opacity) }
                    barField.background(Style.Palette.control, in: Capsule())
                    if model.fill == nil {
                        plusMenu.transition(.opacity)
                        moreMenu.transition(.opacity)
                    }
                }
            }
        }
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Panel.pad)
    }

    /// The toolbar's one field: it holds the search, or the fill-in's blank. It stays the same view, so when a form opens it
    /// slides over to make room for Back and stretches across New and More, and only its contents cross-fade.
    private var barField: some View {
        ZStack {
            if let session = model.fill {
                MacPickerFillInField(model: model, session: session).transition(.opacity)
            } else {
                searchField.transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var searchField: some View {
        HStack(spacing: Style.Search.gap) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: Style.Search.icon))
                .foregroundStyle(Style.Palette.secondary)
            TextField("Search cutlings", text: $model.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: Style.Search.font))
                .tint(Style.Palette.accent)
                .focused($searchFocused)
                .onAppear {
                    // Defer to the next runloop tick so the host window (popover or panel) is key by the time focus is assigned.
                    DispatchQueue.main.async { searchFocused = true }
                }
            if !model.searchText.isEmpty {
                Button { model.searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: Style.Search.font))
                        .foregroundStyle(Style.Palette.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, Style.Search.padX)
        .frame(height: Style.Search.h)
    }

    /// A round menu button: the system's glass button style on macOS 26 and later, a tinted circle below.
    @ViewBuilder
    private func roundMenu<Items: View>(_ symbol: String, @ViewBuilder items: () -> Items) -> some View {
        if #available(macOS 26.0, *) {
            standardGlassMenu(symbol, items: items)
        } else {
            legacyMenu(symbol, items: items)
        }
    }

    /// The glass is on the label, not `.buttonStyle(.glass)`: inside the panel's own glass that style flattened to a grey disc with no
    /// rim (measured), where `glassEffect` on the label keeps the rim and the lens (SwiftUICore.swiftinterface:3085).
    @available(macOS 26.0, *)
    private func standardGlassMenu<Items: View>(_ symbol: String, @ViewBuilder items: () -> Items) -> some View {
        Menu { items() } label: {
            Image(systemName: symbol)
                .font(.system(size: Style.Circle.icon, weight: .medium))
                .frame(width: Style.Circle.size, height: Style.Circle.size)
                .glassEffect(.regular.interactive(), in: .circle)
                // Glass takes no clicks: without the shape only the glyph's own pixels open the menu.
                .contentShape(Circle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private func legacyMenu<Items: View>(_ symbol: String, @ViewBuilder items: () -> Items) -> some View {
        Menu { items() } label: {
            Image(systemName: symbol)
                .font(.system(size: Style.Circle.icon, weight: .medium))
                .foregroundStyle(Style.Palette.label)
                .frame(width: Style.Circle.size, height: Style.Circle.size)
                .background(Style.Palette.control, in: Circle())
                .contentShape(Circle())
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
    }

    private var plusMenu: some View {
        roundMenu("plus") {
            Button("New Text Cutling") { model.openAddWindow(MacPickerModel.addTextWindow) }
                .keyboardShortcut("n", modifiers: .command)
            Button("New Image Cutling") { model.openAddWindow(MacPickerModel.addImageWindow) }
                .keyboardShortcut("n", modifiers: [.command, .shift])
        }
        .help("New Cutling")
        .accessibilityLabel("New Cutling")
    }

    /// Settings and Recently Deleted share this anchor; the Recently Deleted tip waits until the ordered tour has no tip.
    private var moreTip: (any Tip)? {
        shownTip == nil ? recentlyDeletedTip : nil
    }

    /// A tip's popover hangs from an empty view behind the menu button: a Menu is not a reliable popover anchor.
    private func tipAnchor(_ tip: (any Tip)?) -> some View {
        Color.clear.popoverTip(tip, arrowEdge: .bottom)
    }

    private var moreMenu: some View {
        roundMenu("ellipsis") {
            #if DEBUG
            if !CutlingStore.isMacSnapshotMode {
                Text(verbatim: "DEBUG")
            }
            #endif
            Button("Recently Deleted") { model.showRecentlyDeleted() }
            Button("Clear History") { model.choose(.history); model.pressClearHistory() }
                .disabled(store.historyCutlings.isEmpty)
            Divider()
            #if DIRECT_BUILD
            Button("Fill from Other Windows\u{2026}") { model.showSettings() }
            #else
            Button("Fill from a Screenshot of the Window\u{2026}") { model.showSettings() }
            #endif
            Button("Settings\u{2026}") { model.showSettings() }
                .keyboardShortcut(",", modifiers: .command)
            Button("Help") { model.showHelp() }
            Divider()
            Button("Quit Cutling") { NSApp.terminate(nil) }
                .keyboardShortcut("q", modifiers: .command)
        }
        .help("More")
        .accessibilityLabel("More")
        .background(tipAnchor(moreTip))
    }

    // MARK: Scope bar

    private var savedLabel: String {
        let saved = String(localized: "Saved")
        return "\(saved) \(model.savedCount)"
    }

    /// Saved and History: the system's segmented control. The tour's two tips hang from clear halves behind it.
    @ViewBuilder
    private var scopeBar: some View {
        if #available(macOS 26.0, *) {
            GlassSegmentedControl(
                labels: [savedLabel, String(localized: "History")],
                selection: Binding(get: { model.tab == .saved ? 0 : 1 }, set: { value in model.choose(value == 0 ? .saved : .history) })
            )
            // Only the thumb moves: the list under it swaps at once, as a scope bar's content does, since a spring on the swap
            // carried the new tab's rows up from the bottom of the panel.
            .animation(animation, value: model.tab)
            .background {
                HStack(spacing: 0) {
                    Color.clear
                    Color.clear.popoverTip(shownTip, arrowEdge: .top)
                }
            }
            .padding(.horizontal, Style.Panel.pad)
            .padding(.top, Style.Scope.top)
            .padding(.bottom, Style.Scope.bottom)
        } else {
            legacyScopeBar
        }
    }

    private var legacyScopeBar: some View {
        HStack(spacing: 0) {
            segment(.saved, title: "Saved", count: model.savedCount)
            segment(.history, title: "History", count: nil)
        }
        .padding(Style.Scope.thumbInset)
        .frame(height: Style.Scope.h)
        .background(Style.Palette.control, in: Capsule())
        .animation(animation, value: model.tab)
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Scope.top)
        .padding(.bottom, Style.Scope.bottom)
    }

    @ViewBuilder
    private func segment(_ value: MacPickerTab, title: LocalizedStringKey, count: Int?) -> some View {
        let on = model.tab == value
        let button = Button {
            model.choose(value)
        } label: {
            HStack(spacing: Style.Trailing.gap) {
                Text(title)
                    .font(.system(size: Style.Scope.font, weight: on ? .semibold : .medium))
                    .foregroundStyle(on ? Style.Palette.label : Style.Palette.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let count {
                    Text("\(count)")
                        .font(.system(size: Style.Scope.font).monospacedDigit())
                        .foregroundStyle(Style.Palette.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if on {
                    Capsule()
                        .fill(Style.Palette.thumb)
                        .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
        // Below macOS 26 each segment is a button, so each can carry its own tour tip.
        if value == .history, shownTip != nil {
            button.popoverTip(shownTip, arrowEdge: .top)
        } else {
            button
        }
    }

    // MARK: List

    @ViewBuilder
    private var listArea: some View {
        let entries = model.entries
        if entries.isEmpty {
            emptyState
        } else {
            let selected = model.selectedID(in: entries)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(entries) { entry in
                            switch entry {
                            case .header(let header):
                                PickerGroupHeader(
                                    header: header,
                                    armed: model.clearArmed,
                                    onClear: { model.pressClearHistory() }
                                )
                            case .row(let row):
                                MacPickerRow(
                                    model: model,
                                    row: row,
                                    isSelected: row.cutling.id == selected,
                                    trailing: trailing(for: row, selected: selected),
                                    previewShown: model.previewing == row.cutling.id,
                                    tourActive: model.tourActive
                                )
                                .equatable()
                            }
                        }
                    }
                    .padding(.horizontal, Style.List.insetX)
                    .padding(.bottom, Style.List.bottom)
                }
                // The last row scrolls clear of the access bar.
                .contentMargins(.bottom, model.showsAccessBar ? Style.Bar.h + Style.Bar.inset : 0, for: .scrollContent)
                .modifier(AccessBarFade(active: model.showsAccessBar))
                .modifier(SoftTopEdge())
                .onChange(of: model.chosen) { _, id in
                    if let id { proxy.scrollTo(id.uuidString) }
                }
            }
        }
    }

    private func trailing(for row: PickerRow, selected: UUID?) -> RowTrailing {
        guard row.cutling.id == selected else { return .none }
        if model.copied == row.cutling.id { return .copied }
        return model.pastes ? .paste : .copy
    }

    // MARK: Empty states

    @ViewBuilder
    private var emptyState: some View {
        if model.isSearching {
            // The system's own no-results view.
            ContentUnavailableView.search(text: model.searchText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if model.tab == .saved {
            emptyView("tray", "No saved cutlings yet", button: "New Text Cutling") { model.openAddWindow(MacPickerModel.addTextWindow) }
        } else if captureClipboardHistory {
            emptyView("clock", "Copy something to see it here")
        } else {
            emptyView("clock", "Clipboard history is off", button: "Settings\u{2026}") { model.showSettings() }
        }
    }

    /// Symbol, title, and a button where there is a next step (sizes from the spec's `empty`).
    private func emptyView(_ symbol: String, _ title: LocalizedStringKey, button: LocalizedStringKey? = nil, action: @escaping () -> Void = {}) -> some View {
        VStack(spacing: Style.Empty.gap) {
            Image(systemName: symbol)
                .font(.system(size: Style.Empty.icon, weight: .light))
                .foregroundStyle(Style.Palette.tertiary)
                .padding(.bottom, Style.Empty.gap)
            Text(title)
                .font(.system(size: Style.Empty.title, weight: .semibold))
                .multilineTextAlignment(.center)
            if let button {
                Button(action: action) {
                    Text(button)
                        .font(.system(size: Style.Fill.actionFont, weight: .medium))
                        .padding(.horizontal, Style.Fill.actionPadX)
                        .frame(height: Style.Empty.button)
                        .background(Style.Palette.control, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, Style.Empty.gap)
            }
        }
        .padding(.horizontal, Style.Empty.padX)
        .padding(.bottom, Style.Empty.lift)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Access bar

    private var accessBar: some View {
        HStack(spacing: Style.Row.gap) {
            Image(systemName: "accessibility")
                .font(.system(size: Style.Row.glyph, weight: .semibold))
                .foregroundStyle(Style.Palette.onTile)
                .frame(width: Style.Bar.icon, height: Style.Bar.icon)
                .background(Style.Palette.systemBlue, in: Circle())
            Text("Direct paste needs Accessibility access.")
                .font(.system(size: Style.Bar.title, weight: .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { model.grantAccess() } label: {
                Text("Grant\u{2026}")
                    .font(.system(size: Style.Bar.buttonFont, weight: .semibold))
                    .foregroundStyle(Style.Palette.onAccent)
                    .padding(.horizontal, Style.Choice.padX)
                    .frame(height: Style.Bar.button)
                    .background(Style.Palette.accent, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Style.Bar.padX)
        .frame(minHeight: Style.Bar.h)
        .background {
            RoundedRectangle(cornerRadius: Style.Bar.radius, style: .continuous)
                .fill(.regularMaterial)
                .overlay(RoundedRectangle(cornerRadius: Style.Bar.radius, style: .continuous).fill(Style.Palette.bar))
                .shadow(color: .black.opacity(0.16), radius: 10, y: 6)
                .overlay(RoundedRectangle(cornerRadius: Style.Bar.radius, style: .continuous)
                    .strokeBorder(.black.opacity(0.10), lineWidth: Style.hairline))
        }
        .padding(Style.Bar.inset)
    }

    // MARK: Debug captures

    #if DEBUG
    /// Screenshot runs: open the window -SNAPSHOT_SCREEN names, then step aside.
    private func runSnapshotDriver() async {
        guard CutlingStore.isMacSnapshotMode else { return }
        try? await Task.sleep(for: .seconds(0.5))
        switch UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") {
        case "editor":
            // `-SNAPSHOT_EDIT_AT n` opens the n-th cutling instead of the first (the stress seed's cases).
            let at = UserDefaults.standard.integer(forKey: "SNAPSHOT_EDIT_AT")
            if store.cutlings.indices.contains(at) { openWindow(id: "editCutling", value: store.cutlings[at].id) }
        case "settings":
            openSettings()
        case "notFound":
            openWindow(id: "editCutling", value: UUID())
        case "newText":
            openWindow(id: "addText")
        case "newImage":
            openWindow(id: "addImage")
        case "editImage":
            let images = store.cutlings.filter { $0.kind == .image }
            let at = UserDefaults.standard.integer(forKey: "SNAPSHOT_EDIT_AT")
            if images.indices.contains(at) { openWindow(id: "editCutling", value: images[at].id) }
        case "deleted":
            openWindow(id: RecentlyDeletedWindow.id)
        case "welcome":
            openWindow(id: WelcomeWindow.id)
        case "fillin":
            guard let cutling = model.snapshotFill() else { return }
            await parkWindowsForCapture()
            // -SNAPSHOT_FILL_COPY: after the capture, finish the form as Return does, so a walk can paste the result.
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_FILL_COPY") {
                try? await Task.sleep(for: .seconds(4))
                if let session = model.fill {
                    model.fill = nil
                    model.copyText(cutling, values: session.values, plainOnly: false)
                }
            }
            return
        case "picker", "popover", "statusitem", "paste":
            model.applyDebugSelection()
            // `-SNAPSHOT_TIP_STEP n`: the tour after n tips have been closed; `-SNAPSHOT_TIP_DELETED` lets the Recently Deleted tip show.
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_TIP_DELETED") { RecentlyDeletedButtonTip.hasDeletedCutlings = true }
            if let steps = UserDefaults.standard.string(forKey: "SNAPSHOT_TIP_STEP").flatMap(Int.init) {
                for _ in 0..<steps {
                    try? await Task.sleep(for: .seconds(2.5))
                    FileHandle.standardError.write(Data("PICKERKEYS tip before close: \(String(describing: tipGroup.currentTip.map { type(of: $0) }))\n".utf8))
                    tipGroup.currentTip?.invalidate(reason: .actionPerformed)
                }
            }
            await model.runDebugKeys()
            // The stress shots read the panel and its preview below the desktop, as the editor's do, never over the owner's work;
            // the second pass catches the preview popover, which opens after the first.
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_STRESS") {
                await parkWindowsForCapture()
                await parkWindowsForCapture()
            }
            return
        default:
            return
        }
        CutlingPickerController.shared.hide()
        await parkWindowsForCapture()
    }

    /// Never holds keyboard focus (the owner may be typing elsewhere), and sits below the desktop picture: the window
    /// still draws, and screencapture -l still reads it, but it never covers the owner's work.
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
}

/// Saved and History as Apple's own scope bar: a glass capsule 36 pt high across the panel with a neutral thumb inset 4 pt, the
/// look of the segmented control in a Finder toolbar (measured: capsule 36 pt, thumb 28 pt high, 8% darker than the capsule).
/// A SwiftUI segmented `Picker` draws that look only inside a toolbar and sizes itself to its labels everywhere else, and
/// `NSSegmentedControl` draws a flat 24 pt control outside one, so this is built from the glass API (`glassEffect`) and reads to
/// VoiceOver as the segmented picker it stands for.
@available(macOS 26.0, *)
private struct GlassSegmentedControl: View {
    let labels: [String]
    @Binding var selection: Int
    @Namespace private var thumbSpace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                Button { selection = index } label: {
                    Text(verbatim: label)
                        .font(.system(size: Style.Scope.font + 0.5, weight: selection == index ? .medium : .regular))
                        .foregroundStyle(Style.Palette.label)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            if selection == index {
                                Capsule().fill(Color.primary.opacity(0.08)).matchedGeometryEffect(id: "thumb", in: thumbSpace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Style.Scope.thumbInset26)
        .frame(height: Style.Scope.h26)
        .glassEffect(.regular, in: .capsule)
        .accessibilityRepresentation {
            Picker("", selection: $selection) {
                ForEach(Array(labels.enumerated()), id: \.offset) { index, label in Text(verbatim: label).tag(index) }
            }
            .pickerStyle(.segmented)
        }
    }
}

/// The panel's corner radius as the container shape, so shapes inside it can be concentric with it on macOS 26 and later.
private struct PanelContainerShape: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.containerShape(RoundedRectangle(cornerRadius: Style.Panel.radius, style: .continuous))
        } else {
            content
        }
    }
}

/// The list fades out over the 70 pt above the access bar, so nothing reads through it.
private struct AccessBarFade: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        if active {
            content.mask {
                VStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: Style.fadeH + Style.Bar.h / 2)
                    Color.clear.frame(height: Style.Bar.inset + Style.Bar.h / 2)
                }
            }
        } else {
            content
        }
    }
}

/// Rows pass under the top bar through the system's soft scroll edge, on macOS 26 and later.
private struct SoftTopEdge: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            content
        }
    }
}

/// Hands the picker its host window, for the key monitor.
private struct PickerWindowReader: NSViewRepresentable {
    let model: MacPickerModel

    func makeNSView(context: Context) -> NSView { Reader(model: model) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class Reader: NSView {
        let model: MacPickerModel
        init(model: MacPickerModel) {
            self.model = model
            super.init(frame: .zero)
        }
        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window = unsafe window else { return }
            model.hostWindow = window
        }
    }
}
#endif
