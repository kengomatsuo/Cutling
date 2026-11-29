//
//  CardView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import SwiftUI
import LinkPresentation
import UniformTypeIdentifiers

#if os(iOS)
import UIKit
#endif
#if os(macOS)
import AppKit
#endif

// MARK: - Cross-Platform Image Helpers

#if os(iOS)
func loadPlatformImage(from data: Data) -> UIImage? {
    UIImage(data: data)
}

extension Image {
    init(platformImage: UIImage) {
        self.init(uiImage: platformImage)
    }
}
#endif
#if os(macOS)
func loadPlatformImage(from data: Data) -> NSImage? {
    NSImage(data: data)
}

extension Image {
    init(platformImage: NSImage) {
        self.init(nsImage: platformImage)
    }
}
#endif

// MARK: - Card Shape

let cardShape = RoundedRectangle(
    cornerRadius: .init(24),
    style: .continuous
)

/// How a grid card responds while the interactive tutorial is running.
/// `.normal` is also the everyday (non-tutorial) behaviour.
enum CardTutorialMode {
    case normal        // full interaction
    case disabled      // fully inert
    case ellipsisOnly  // only the ⋯ button works (tap-to-copy and menu off)
}

// MARK: - Card View

/// The grid every set of cards sits in (the main screen and Recently Deleted). A card is 140 pt tall at the default text
/// size and grows with the person's text size; at the accessibility sizes the cards widen, one to a row on iPhone and two
/// or three on iPad, as Apple's own grids do, where fixed 140 pt cards let a bigger icon and name run over the card below.
struct CardGrid: DynamicProperty {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(iOS)
    @ScaledMetric(relativeTo: .body) private var scaledHeight: CGFloat = 140
    #endif

    var columns: [GridItem] {
        #if os(iOS)
        if dynamicTypeSize.isAccessibilitySize { return [GridItem(.adaptive(minimum: 320, maximum: 520), spacing: 12)] }
        return [GridItem(.adaptive(minimum: 160, maximum: 240), spacing: 12)]
        #else
        return [GridItem(.adaptive(minimum: 180, maximum: 280), spacing: 14)]
        #endif
    }

    var cardHeight: CGFloat {
        #if os(iOS)
        scaledHeight
        #else
        160
        #endif
    }
}

#if os(iOS)
/// The window a SwiftUI view sits in, kept by a UIKit view placed behind it, so a sheet UIKit presents opens in that view's
/// own window. The app's first connected scene is not it once a screen holds two windows or the app moves between screens
/// (iPad, iPhone Duo).
@MainActor final class HostWindow {
    weak var window: UIWindow?

    /// The share sheet over whatever this window shows now, anchored at its centre for iPad's popover.
    func presentShareSheet(items: [Any]) {
        guard var top = window?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = top.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
        top.present(sheet, animated: true)
    }
}

/// Puts the window of the view it sits behind into a `HostWindow`.
struct HostWindowReader: UIViewRepresentable {
    let host: HostWindow

    func makeUIView(context: Context) -> ReaderView { ReaderView(host: host) }
    func updateUIView(_ uiView: ReaderView, context: Context) {}

    final class ReaderView: UIView {
        let host: HostWindow

        init(host: HostWindow) {
            self.host = host
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let window { host.window = window }
        }
    }
}

extension EnvironmentValues {
    /// The grid's window, for the sheets a card presents.
    @Entry var hostWindow: HostWindow? = nil
    /// The widest a card's long-press preview may be: 350 pt, or 40 pt less than the grid where the grid is narrower
    /// (a small iPhone, Slide Over), set by the grid from its own width so it follows the window as it resizes.
    @Entry var cardPreviewWidth: CGFloat = 350
}
#endif

struct CardView: View {
    @EnvironmentObject var store: CutlingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.askToUnlock) private var askToUnlock
    #if os(iOS)
    @Environment(\.hostWindow) private var hostWindow
    @Environment(\.cardPreviewWidth) private var previewWidth
    #endif

    let item: Cutling
    let isSelecting: Bool
    let isSelected: Bool
    let onEdit: () -> Void
    let onToggleSelection: () -> Void
    let onDelete: () -> Void
    /// When true, the ⋯ button publishes its frame as the tutorial's edit/delete
    /// spotlight target (the first card in the grid during the walkthrough).
    var isTutorialAnchor: Bool = false
    /// Locks down interaction while the walkthrough runs; `.normal` otherwise.
    var tutorialMode: CardTutorialMode = .normal
    /// Called when a drag of this card lifts, so the grid can start moving the others out of its way.
    var onDragBegan: () -> Void = {}

    /// Tap-to-copy, the long-press menu, and dragging are all live only in
    /// `.normal`. In `.ellipsisOnly` just the ⋯ button works; `.disabled`
    /// makes the whole card inert.
    private var cardInteractive: Bool { tutorialMode == .normal }

    /// Duplicate at the free limit asks to unlock with the copy waiting; the original stays as it is until then.
    private func duplicate() {
        guard store.needsUnlock else { store.duplicate(item); return }
        let original = item
        let cutlings = store
        #if os(macOS)
        MacUnlockWindow.shared.show(MacUnlockWaiting(icon: original.icon, onUnlocked: { cutlings.duplicate(original) }))
        #else
        askToUnlock(UnlockWaiting(icon: original.icon, onUnlocked: { cutlings.duplicate(original) }))
        #endif
    }
    /// Read from the store, not from the card's `item`: the long-press menu of a card that moved to the other group
    /// kept the `item` it was built with.
    private var isPinned: Bool { store.cutlings.first { $0.id == item.id }?.isPinned ?? item.isPinned }
    private func togglePin() { store.setPinned(!isPinned, for: [item.id]) }
    private var cardFullyDisabled: Bool { tutorialMode == .disabled }

    /// The ••• button's circle, 36 pt at the default text size, grows with the dots in it.
    @ScaledMetric(relativeTo: .subheadline) private var buttonSize: CGFloat = 36
    @State private var copied = false
    @State private var showInfo = false
    /// A cutling with blanks asks for them before it is copied; true copies without formatting.
    @State private var fillRequest: Bool?

    #if os(iOS)
    private static let haptic = UIImpactFeedbackGenerator(style: .light)
    #endif

    var body: some View {
        cardContent
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            #if os(iOS)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            #endif
            #if os(macOS)
            .background(.background.secondary)
            #endif
            .contentShape(cardShape)
            .clipShape(cardShape)
            #if os(iOS)
            .contentShape(.contextMenuPreview, cardShape)
            #endif
            .contentShape(.dragPreview, cardShape)
            .overlay(alignment: .center) {
                copiedOverlay
            }
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(), value: copied)
            .modifier(CardDraggableModifier(item: item, isEnabled: !isSelecting && cardInteractive, onBegan: onDragBegan))
            #if os(iOS)
            .contextMenu {
                cardContextMenu
            } preview: {
                previewContent
            }
            #endif
            #if os(macOS)
            .contextMenu {
                cardContextMenu
            }
            #endif
            .accessibilityIdentifier("cutlingCard")
            .accessibilityElement(children: .combine)
            .accessibilityLabel(item.name)
            .accessibilityValue(item.kind == .text ? item.writtenText : String(localized: "Image"))
            .accessibilityHint(isSelecting ? String(localized: "Double tap to toggle selection") : String(localized: "Double tap to copy, long press for options"))
            .accessibilityAddTraits(isSelecting && isSelected ? .isSelected : [])
            .accessibilityActions {
                if !isSelecting && cardInteractive {
                    Button(action: togglePin) { isPinned ? Text("Unpin") : Text("Pin") }
                }
            }
            .onTapGesture {
                handleTap()
            }
            .sheet(isPresented: $showInfo) {
                CutlingInfoView(item: item)
                    .environmentObject(store)
            }
            .sheet(isPresented: Binding(get: { fillRequest != nil }, set: { if !$0 { fillRequest = nil } })) {
                FillInForm(cutling: item, actionTitle: "Copy") { values in
                    let plainOnly = fillRequest ?? false
                    fillRequest = nil
                    CutlingPasteboard.copyFilled(item, values: values, plainOnly: plainOnly)
                    didCopy()
                } onCancel: {
                    fillRequest = nil
                }
                #if os(macOS)
                .frame(width: 360, height: 320)
                #endif
            }
            // Tutorial: a `.disabled` card ignores taps, the long-press menu,
            // and the ⋯ button. `.ellipsisOnly` keeps the ⋯ live (handled in
            // handleTap / cardContextMenu) so only that one control responds.
            .disabled(cardFullyDisabled)
            #if os(iOS)
            // Publishes the whole-card frame for the "created" celebration step.
            .modifier(ConditionalFrameReporter(target: .card, active: isTutorialAnchor))
            #endif
    }

    // MARK: - Card Content

    @ViewBuilder
    private var cardContent: some View {
        switch item.kind {
        case .text:
            textCard
        case .image:
            imageCard
        }
    }

    @ViewBuilder
    private var copiedOverlay: some View {
        let content = Label("Copied", systemImage: "checkmark")
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)

        if #available(iOS 26.0, macOS 26.0, *) {
            // Per Apple's docs, .glassEffectTransition only animates when the
            // glass effect is inside a GlassEffectContainer. Without the
            // container, the transition falls back to a plain fade.
            GlassEffectContainer(spacing: 0) {
                if copied {
                    content
                        .glassEffect(.regular, in: Capsule())
                        .glassEffectTransition(.materialize)
                }
            }
        } else if copied {
            content
                .background(.thinMaterial)
                .clipShape(Capsule())
                .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var cardContextMenu: some View {
        // Suppressed during the walkthrough so long-press can't bypass the
        // guided ⋯ → editor flow (an empty menu presents no actions).
        if !isSelecting && cardInteractive {
            ControlGroup {
                Button {
                    markContextMenuDiscovered()
                    copyToClipboard()
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }

                Button {
                    markContextMenuDiscovered()
                    shareItem()
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }

                // Two buttons, not one with two labels: a card that moves to the other group keeps its menu's
                // button, so a changed label alone was never shown on a card pinned from its own menu.
                if isPinned {
                    Button {
                        markContextMenuDiscovered()
                        togglePin()
                    } label: {
                        Label("Unpin", systemImage: "pin.slash.fill")
                    }
                } else {
                    Button {
                        markContextMenuDiscovered()
                        togglePin()
                    } label: {
                        Label("Pin", systemImage: "pin.fill")
                    }
                }
            }

            // Copy keeps formatting; this drops it.
            if item.kind == .text, item.textFormat == .rich {
                Button {
                    markContextMenuDiscovered()
                    if item.fillInFields.isEmpty {
                        CutlingPasteboard.copyFilled(item, plainOnly: true)
                    } else {
                        fillRequest = true
                    }
                } label: {
                    Label("Copy as Plain Text", systemImage: "textformat")
                }
            }

            Button {
                markContextMenuDiscovered()
                onEdit()
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .accessibilityIdentifier("editButton")

            Button {
                markContextMenuDiscovered()
                duplicate()
            } label: {
                Label("Duplicate", systemImage: "plus.square.on.square")
            }

            Button {
                markContextMenuDiscovered()
                showInfo = true
            } label: {
                Label("Get Info", systemImage: "info.circle")
            }

            Divider()

            Button(role: .destructive) {
                markContextMenuDiscovered()
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    /// Previously flipped a TipKit parameter to hide the long-press hint after
    /// first use. The interactive tutorial now teaches long-press directly and
    /// that tip was removed, so this is intentionally a no-op (call sites kept
    /// for clarity at each context-menu action).
    private func markContextMenuDiscovered() {}


    private func handleTap() {
        // During the walkthrough, tap-to-copy is off; only the ⋯ button is live.
        guard cardInteractive else { return }
        #if os(iOS)
        if !isSelecting {
            Self.haptic.impactOccurred()
        }
        #endif
        if isSelecting {
            onToggleSelection()
        } else {
            copyToClipboard()
        }
    }

    // MARK: - Text Card

    private var textCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Image(systemName: item.icon)
                    .font(.title2)
                    .foregroundStyle(item.tintColor)
                Spacer()
                topRightButton
            }
            Text(item.name)
                .font(.headline)
                .lineLimit(1)
            TextPreviewView(text: item.value, format: item.textFormat, style: .subheadline, secondary: true, maxLines: 3, hidesCursor: true)
            if let expiresAt = item.expiresAt, expiresAt > Date() {
                Spacer(minLength: 0)
                Label {
                    Text(expiresAt, style: .timer)
                } icon: {
                    Image(systemName: "clock")
                }
                .font(.caption2)
                .foregroundStyle(.orange)
                .accessibilityLabel(String(localized: "Expires \(expiresAt.formatted(date: .abbreviated, time: .shortened))"))
            }
        }
        .padding()
    }

    // MARK: - Image Card

    private var imageCard: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                if let filename = item.imageFilename,
                   let thumbnail = store.loadThumbnail(named: filename) {
                    Image(platformImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    Color.secondary.opacity(0.15)
                    Image(systemName: "photo")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .frame(width: geo.size.width, height: geo.size.height)
                }

                VStack(alignment: .leading) {
                    HStack {
                        Spacer()
                        topRightButton
                            .shadow(radius: 2)
                    }
                    Spacer()
                    HStack {
                        Text(item.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                            .lineLimit(1)
                        if let expiresAt = item.expiresAt, expiresAt > Date() {
                            Spacer()
                            Label {
                                Text(expiresAt, style: .timer)
                            } icon: {
                                Image(systemName: "clock")
                            }
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.85))
                            .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                            .accessibilityLabel(String(localized: "Expires \(expiresAt.formatted(date: .abbreviated, time: .shortened))"))
                        }
                    }
                }
                .padding()
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .background(
                    LinearGradient(
                        colors: [.clear, .clear, .black.opacity(0.4)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
    }

    // MARK: - Preview Content

    #if os(iOS)
    @ViewBuilder
    private var previewContent: some View {
        switch item.kind {
        case .text:
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: item.icon)
                        .font(.title2)
                        .foregroundStyle(item.tintColor)
                    Text(item.name)
                        .font(.headline)
                    Spacer()
                }

                TextPreviewView(text: item.value, format: item.textFormat, style: .body, maxLines: 18, hidesCursor: true)
            }
            .padding()
            .frame(
                width: previewWidth,
                alignment: .leading
            )
            .fixedSize(horizontal: false, vertical: true)
            .background(.background)

        case .image:
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: item.icon)
                        .foregroundStyle(item.tintColor)
                    Text(item.name)
                        .font(.headline)
                    Spacer()
                }
                .padding()
                .background(.background)

                if let filename = item.imageFilename,
                   let data = store.loadImageData(named: filename),
                   let img = loadPlatformImage(from: data) {
                    Image(platformImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(minHeight: 100, maxHeight: 500)
                }
            }
            .frame(width: previewWidth)
            .background(.background)
        }
    }
    #endif

    // MARK: - Shared

    private var topRightButton: some View {
        Button {
            if isSelecting {
                onToggleSelection()
            } else {
                onEdit()
            }
        } label: {
            ZStack {
                if !isSelecting {
                    Circle()
                        .fill(item.kind == .image ? AnyShapeStyle(.thinMaterial) : AnyShapeStyle(.quinary))
                }

                if isSelecting {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(
                            isSelected ? Color.white : (item.kind == .image ? Color.white : Color.primary),
                            isSelected ? Color.accentColor : (item.kind == .image ? Color.white : Color.primary)
                        )
                        .scaleEffect(isSelected ? 1.3 : 1.2)
                        .rotationEffect(.degrees(isSelected ? 0 : -15))
                        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.15), value: isSelected)
                } else {
                    Image(systemName: "ellipsis")
                        .font(.subheadline)
                        .foregroundStyle(Color.primary)
                        .scaleEffect(1.3)
                }
            }
            .frame(width: buttonSize, height: buttonSize)
        }
        .buttonStyle(.plain)
        #if os(iOS)
        .modifier(ConditionalFrameReporter(target: .editEllipsis, active: isTutorialAnchor && !isSelecting))
        #endif
    }

    private func copyToClipboard() {
        switch item.kind {
        case .text:
            guard item.fillInFields.isEmpty else {
                fillRequest = false
                return
            }
            CutlingPasteboard.copyFilled(item)

        case .image:
            if let filename = item.imageFilename,
               let data = store.loadImageData(named: filename) {
                #if os(iOS)
                if let uiImage = UIImage(data: data) {
                    UIPasteboard.general.image = uiImage
                }
                #endif
                #if os(macOS)
                if let nsImage = NSImage(data: data) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.writeObjects([nsImage])
                }
                #endif
            }
        }
        didCopy()
    }

    private func didCopy() {
        copied = true
        #if os(iOS)
        unsafe UIAccessibility.post(notification: .announcement, argument: String(localized: "Copied"))
        #endif
        #if os(macOS)
        unsafe NSAccessibility.post(element: NSApp as Any, notification: .valueChanged)
        // Mac has no keyboard; copies gate the review prompt
        let defaults = UserDefaults(suiteName: appGroupID)
        defaults?.set((defaults?.integer(forKey: "keyboardPasteCount") ?? 0) + 1, forKey: "keyboardPasteCount")
        #endif
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }

    private func shareItem() {
        switch item.kind {
        case .text:
            #if os(iOS)
            let cutling = item
            let trimmed = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let url = URL(string: trimmed),
               let scheme = url.scheme,
               ["http", "https", "ftp"].contains(scheme.lowercased()) {
                Task { @MainActor in
                    let metadata = await CutlingActivityItemSource.fetchLinkMetadata(for: url)
                    presentShareSheet(items: [CutlingActivityItemSource(cutling: cutling, linkMetadata: metadata)])
                }
            } else {
                presentShareSheet(items: [CutlingActivityItemSource(cutling: cutling)])
            }
            #endif
            #if os(macOS)
            let trimmed = item.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let url = URL(string: trimmed),
               let scheme = url.scheme,
               ["http", "https", "ftp"].contains(scheme.lowercased()) {
                presentShareSheet(items: [url])
            } else {
                presentShareSheet(items: [item.writtenText])
            }
            #endif
        case .image:
            guard let filename = item.imageFilename,
                  let data = store.loadImageData(named: filename) else { return }
            #if os(iOS)
            presentShareSheet(items: [CutlingActivityItemSource(cutling: item, imageData: data)])
            #endif
            #if os(macOS)
            guard let image = NSImage(data: data) else { return }
            let previewItem = NSPreviewRepresentingActivityItem(item: image, title: item.name, image: image, icon: nil)
            presentShareSheet(items: [previewItem])
            #endif
        }
    }

    private func presentShareSheet(items: [Any]) {
        #if os(iOS)
        hostWindow?.presentShareSheet(items: items)
        #endif
        #if os(macOS)
        let picker = NSSharingServicePicker(items: items)
        guard let window = NSApp.keyWindow,
              let contentView = window.contentView else { return }
        picker.show(relativeTo: .zero, of: contentView, preferredEdge: .minY)
        #endif
    }
}

// MARK: - Drag Support

/// The card's own drag, for iOS and macOS before 27. From 27 the grid's `reorderContainer` and `dragContainer` lift
/// the card for both moving and leaving (MainContentView.ReorderGridModifier), so the card adds nothing.
private struct CardDraggableModifier: ViewModifier {
    @EnvironmentObject var store: CutlingStore
    let item: Cutling
    let isEnabled: Bool
    let onBegan: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 27, macOS 27, *) {
            content
        } else if !isEnabled {
            content
        } else {
            // `onDrag` runs its closure when the drag lifts; `draggable` has no such moment.
            content.onDrag {
                onBegan()
                let provider = NSItemProvider()
                provider.register(store.dragPayload(for: item))
                return provider
            }
        }
    }
}

// MARK: - Get Info View

struct CutlingInfoView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: CutlingStore

    let item: Cutling

    private var imageFileSize: Int? {
        guard let filename = item.imageFilename,
              let data = store.loadImageData(named: filename) else { return nil }
        return data.count
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("General") {
                    LabeledContent("Name", value: item.name)
                    LabeledContent("Kind", value: item.kind == .text ? String(localized: "Text") : String(localized: "Image"))
                    if item.color != nil {
                        LabeledContent("Color") {
                            HStack {
                                Text(Cutling.localizedColorName(for: item.color))
                                Circle()
                                    .fill(item.tintColor)
                                    .frame(width: 14, height: 14)
                            }
                        }
                    }
                }

                Section("Size") {
                    if item.kind == .text {
                        LabeledContent("Characters", value: "\(item.plainValue.count)")
                        LabeledContent("Words", value: "\(wordCount)")
                        LabeledContent("Lines", value: "\(lineCount)")
                    } else if let size = imageFileSize {
                        LabeledContent("File Size", value: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))
                    }
                }

                Section("Dates") {
                    LabeledContent("Created", value: item.createdDate.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Modified", value: item.lastModifiedDate.formatted(date: .abbreviated, time: .shortened))
                    if let expiresAt = item.expiresAt {
                        LabeledContent("Expires", value: expiresAt.formatted(date: .abbreviated, time: .shortened))
                    }
                }

                if !item.assignedCategories.isEmpty {
                    Section("Input Types") {
                        ForEach(Array(item.assignedCategories).sorted(by: { $0.displayName < $1.displayName })) { category in
                            Label(category.displayName, systemImage: category.icon)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Info")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        #if os(iOS)
                        if #available(iOS 26, *) {
                            Image(systemName: "xmark")
                        } else {
                            Text("Done")
                        }
                        #endif
                        #if os(macOS)
                        Text("Done")
                        #endif
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 360, idealWidth: 400, minHeight: 300, idealHeight: 400)
        #endif
    }

    private var wordCount: Int {
        var count = 0
        item.plainValue.enumerateSubstrings(in: item.plainValue.startIndex..., options: [.byWords, .substringNotRequired]) { _, _, _, _ in
            count += 1
        }
        return count
    }

    private var lineCount: Int {
        item.plainValue.isEmpty ? 0 : item.plainValue.components(separatedBy: .newlines).count
    }
}

// MARK: - Share Activity Item Sources

#if os(iOS)
/// Single activity item source that publishes the full Cutling metadata via the
/// custom `.cutling` UTType (so our own share extension can round-trip name,
/// icon, color, triggers, etc.) while still providing standard plainText/url/png
/// representations for foreign apps. Preserves `LPLinkMetadata` so the share
/// sheet UI shows the cutling's name and (for images/URLs) its preview.
class CutlingActivityItemSource: NSObject, UIActivityItemSource {
    let cutling: Cutling
    let imageData: Data?
    let previewImage: UIImage?
    let resolvedURL: URL?
    /// Optional pre-fetched LP metadata from the caller (used for URL cutlings
    /// so the share sheet shows hero/favicon right away).
    let preFetchedLPMetadata: LPLinkMetadata?

    init(cutling: Cutling, imageData: Data? = nil, linkMetadata: LPLinkMetadata? = nil) {
        self.cutling = cutling
        self.imageData = imageData
        if let imageData {
            self.previewImage = UIImage(data: imageData)
        } else {
            self.previewImage = nil
        }
        let trimmed = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: trimmed),
           let scheme = url.scheme,
           ["http", "https", "ftp"].contains(scheme.lowercased()) {
            self.resolvedURL = url
        } else {
            self.resolvedURL = nil
        }
        self.preFetchedLPMetadata = linkMetadata
        super.init()
    }

    /// Fetches `LPLinkMetadata` for a URL with a short timeout. Returns nil if
    /// the URL is unfetchable or the deadline passes.
    static func fetchLinkMetadata(for url: URL, timeout: TimeInterval = 1.5) async -> LPLinkMetadata? {
        let provider = LPMetadataProvider()
        provider.timeout = timeout
        return try? await provider.startFetchingMetadata(for: url)
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        if let image = previewImage { return image }
        if let url = resolvedURL { return url }
        return cutling.writtenText
    }

    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        let provider = NSItemProvider()
        provider.suggestedName = cutling.name

        let payload = CutlingPayload(cutling: cutling, imageData: imageData)
        if let payloadData = try? JSONEncoder().encode(payload) {
            provider.registerDataRepresentation(forTypeIdentifier: UTType.cutling.identifier, visibility: .all) { completion in
                completion(payloadData, nil)
                return nil
            }
        }

        if let imageData, let image = previewImage {
            provider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier, visibility: .all) { completion in
                completion(image.pngData() ?? imageData, nil)
                return nil
            }
        } else if let resolvedURL {
            provider.registerObject(resolvedURL as NSURL, visibility: .all)
        } else {
            provider.registerObject(cutling.writtenText as NSString, visibility: .all)
        }

        return provider
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        // Prefer the pre-fetched LP metadata, but override the title with the
        // cutling's chosen name so the share sheet shows what the user named it.
        if let preFetched = preFetchedLPMetadata {
            preFetched.title = cutling.name
            return preFetched
        }
        let metadata = LPLinkMetadata()
        metadata.title = cutling.name
        if let previewImage {
            metadata.imageProvider = NSItemProvider(object: previewImage)
        } else if let resolvedURL {
            metadata.originalURL = resolvedURL
            metadata.url = resolvedURL
        }
        return metadata
    }
}
#endif
