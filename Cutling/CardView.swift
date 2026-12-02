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
    case tapToOpen     // only a tap, which opens the editor, works (the Copy button and the menu are off)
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

#endif

/// One card of the main grid: what a cutling looks like, with no behaviour of its own. The grid's
/// collection view (CutlingGrid.swift) taps, lifts, moves, selects and opens the menu of the card it sits in.
struct CardView: View {
    @EnvironmentObject var store: CutlingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.cardCopyStyle) private var copyStyle

    let item: Cutling
    let isSelecting: Bool
    let isSelected: Bool
    /// The card shows its "Copied" confirmation.
    var isCopied = false
    /// The copy glyph while it changes: the state it shows (`nil` follows `isCopied`) and whether it is between glyphs.
    @State private var shownCopied: Bool?
    @State private var glyphHidden = false
    /// The check waits undrawn (`nil` follows `isCopied`) and draws itself on when it comes.
    @State private var checkUndrawn: Bool?
    /// The corner button copies the card, as Shortcuts' play button runs a shortcut; a tap on the card opens it.
    let onCopy: () -> Void
    let onTogglePin: () -> Void
    /// Locks down interaction while the walkthrough runs; `.normal` otherwise.
    var tutorialMode: CardTutorialMode = .normal

    /// The Copy button and the long-press menu are live only in `.normal`. In `.tapToOpen` only a tap works, which opens
    /// the editor; `.disabled` makes the whole card inert.
    private var cardInteractive: Bool { tutorialMode == .normal }
    private var cardFullyDisabled: Bool { tutorialMode == .disabled }

    /// The ••• button's circle, 36 pt at the default text size, grows with the dots in it.
    @ScaledMetric(relativeTo: .subheadline) private var buttonSize: CGFloat = 36

    var body: some View {
        cardContent
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            #if os(iOS)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            #endif
            #if os(macOS)
            .background(.background.secondary)
            #endif
            .coordinateSpace(.named("cutlingCard"))
            .contentShape(cardShape)
            .clipShape(cardShape)
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(), value: isCopied)
            .accessibilityIdentifier("cutlingCard")
            .accessibilityElement(children: .combine)
            .accessibilityLabel(item.shownName)
            .accessibilityValue(item.kind == .text ? item.writtenText : String(localized: "Image"))
            .accessibilityHint(isSelecting ? String(localized: "Double tap to toggle selection") : String(localized: "Double tap to open, long press for options"))
            .accessibilityAddTraits(isSelecting && isSelected ? .isSelected : [])
            .accessibilityActions {
                if !isSelecting && cardInteractive {
                    Button(action: onCopy) { Text("Copy") }
                    Button(action: onTogglePin) { item.isPinned ? Text("Unpin") : Text("Pin") }
                }
            }
            // Tutorial: a `.disabled` card ignores taps and its Copy button.
            .disabled(cardFullyDisabled)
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
            Text(item.shownName)
                .font(.headline)
                .lineLimit(1)
                .containingGlyphs()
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
                        Text(item.shownName)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                            .lineLimit(1)
                            .containingGlyphs()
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

    // MARK: - Shared

    /// The copy glyph; once copied, a check that draws itself on (iOS 26), else swaps in. The glyph going away shrinks
    /// and fades first, and the next comes only after it (`glyphGap`), so the check and the copy glyph never show at
    /// once. Both glyphs stay in place and only their scale and opacity change: inserted and removed, the leaving glyph
    /// swelled to the circle's size for a frame before shrinking (filmed).
    @ViewBuilder
    private var copyGlyph: some View {
        if #available(iOS 26, macOS 26, *) {
            let copied = shownCopied ?? isCopied
            let showCheck = !glyphHidden && copied
            let showCopy = !glyphHidden && !copied
            ZStack {
                Image(systemName: "checkmark")
                    .symbolEffect(.drawOn, isActive: checkUndrawn ?? !isCopied)
                    .scaleEffect(showCheck ? 1 : 0.5)
                    .opacity(showCheck ? 1 : 0)
                Image(systemName: "doc.on.doc.fill")
                    .scaleEffect(showCopy ? 1 : 0.5)
                    .opacity(showCopy ? 1 : 0)
            }
            // The glyph holds the state it shows from the start, so the change itself never redraws it on the card's
            // spring (the first copy swelled the glyph to the circle's size for a frame, filmed).
            .onAppear { shownCopied = isCopied; checkUndrawn = !isCopied }
            .onChange(of: isCopied) { old, new in
                shownCopied = old
                checkUndrawn = !old
                withAnimation(.easeIn(duration: 0.15)) { glyphHidden = true }
                Task { @MainActor in
                    try? await Task.sleep(for: Self.glyphGap)
                    shownCopied = new
                    checkUndrawn = !new
                    withAnimation(.easeOut(duration: 0.2)) { glyphHidden = false }
                }
            }
        } else {
            Image(systemName: isCopied ? "checkmark" : "doc.on.doc.fill").contentTransition(.symbolEffect(.replace))
        }
    }
    /// How long the leaving glyph has before the next one comes.
    private static let glyphGap: Duration = .milliseconds(200)

    /// The copy button's colour: the card's own on a light card, white on a picture; in `.grey`, iOS's two greys (the
    /// secondary label on the tertiary fill), as its neutral round buttons draw.
    private var copyInk: Color {
        if item.kind == .image { return .white }
        return copyStyle == .grey ? Self.greyInk : item.tintColor
    }
    private var copyCircle: Color {
        if item.kind == .image { return .white.opacity(0.3) }
        return copyStyle == .grey ? Self.greyCircle : item.tintColor.opacity(0.18)
    }
    #if os(iOS)
    private static let greyInk = Color(uiColor: .secondaryLabel)
    private static let greyCircle = Color(uiColor: .tertiarySystemFill)
    #else
    private static let greyInk = Color(nsColor: .secondaryLabelColor)
    private static let greyCircle = Color(nsColor: .quaternaryLabelColor)
    #endif

    private var topRightButton: some View {
        ZStack {
            if isSelecting {
                // Select mode's taps are the collection view's own selection, so this is a picture, not a button.
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(
                        isSelected ? Color.white : (item.kind == .image ? Color.white : Color.primary),
                        isSelected ? Color.accentColor : (item.kind == .image ? Color.white : Color.primary)
                    )
                    .scaleEffect(isSelected ? 1.3 : 1.2)
                    .rotationEffect(.degrees(isSelected ? 0 : -15))
                    .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.15), value: isSelected)
                    .frame(width: buttonSize, height: buttonSize)
            } else {
                Button(action: onCopy) {
                    // Copies the card, where Shortcuts' tile has its play button: Shortcuts draws a white glyph on a white
                    // circle at a quarter over the tile's colour; a card is light, so its glyph takes the card's colour on a
                    // circle of that colour at a fifth. Once copied it shows a check, as Shortcuts' does when a run ends.
                    copyGlyph
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(copyInk)
                        .frame(width: buttonSize, height: buttonSize)
                }
                .buttonStyle(CopyPressStyle(circle: copyCircle))
                .disabled(!cardInteractive)
                .accessibilityLabel(isCopied ? Text("Copied") : Text("Copy"))
                .accessibilityIdentifier("copyButton")
            }
        }
    }
}

/// The card's copy button: in the card's colour, or in iOS's two neutral greys.
enum CardCopyStyle { case tinted, grey }
extension EnvironmentValues {
    @Entry var cardCopyStyle: CardCopyStyle = .tinted
}

/// Shortcuts' play button while held: its glyph fades to half, the circle stays (recorded on iOS 27.2).
private struct CopyPressStyle: ButtonStyle {
    let circle: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.5 : 1)
            .background(Circle().fill(circle))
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
                    LabeledContent("Name", value: item.shownName)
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

#if os(iOS) && DEBUG
/// One card copied at 1 s and back to its copy glyph 1.5 s later, as the grid shows it; the app shows it on launch with
/// `-COPY_DEMO`, to film the copy button frame by frame.
struct CopyDemo: View {
    @State private var copied = false
    var body: some View {
        CardView(item: Cutling(name: "BCA Account", value: "7520230411", icon: "building.columns.fill", color: "38c554"),
                 isSelecting: false, isSelected: false, isCopied: copied, onCopy: {}, onTogglePin: {}, tutorialMode: .normal)
            .frame(width: 200, height: 130)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .task {
                try? await Task.sleep(for: .seconds(2))
                copied = true
                try? await Task.sleep(for: .seconds(1.5))
                copied = false
            }
    }
}

#Preview("Copy button: colour or two greys") {
    let cards = [
        Cutling(name: "Home Address", value: "123 Main Street, Apt 4B", icon: "house.fill", color: "1281ff"),
        Cutling(name: "Bank Account", value: "IBAN: DE89 3704 0044", icon: "banknote.fill", color: "38c554"),
    ]
    VStack(spacing: 14) {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            VStack(alignment: .leading, spacing: 6) {
                ForEach([CardCopyStyle.tinted, .grey], id: \.self) { style in
                    HStack(spacing: 12) {
                        ForEach(cards) { card in
                            CardView(item: card, isSelecting: false, isSelected: false, isCopied: false, onCopy: {}, onTogglePin: {}, tutorialMode: .normal)
                                .frame(height: 130)
                        }
                    }
                    .environment(\.cardCopyStyle, style)
                }
            }
            .padding(14)
            .background(Color(uiColor: .systemGroupedBackground))
            .environment(\.colorScheme, scheme)
        }
    }
    .environmentObject(CutlingStore.shared)
}

#Preview("Cards, copy button") {
    let cards = [
        Cutling(name: "SIT Student ID", value: "Z126045", icon: "graduationcap.fill", color: "01cba7"),
        Cutling(name: "BCA Account", value: "7520230411", icon: "building.columns.fill", color: "38c554"),
        Cutling(name: "Address", value: "Citra 6 Blok H.11", icon: "house.fill", color: "1281ff"),
        Cutling(name: "Signature", value: "Best regards,", icon: "envelope.fill", color: "b671e2"),
    ]
    VStack(spacing: 16) {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            HStack(spacing: 12) {
                CardView(item: cards[0], isSelecting: false, isSelected: false, isCopied: false, onCopy: {}, onTogglePin: {}, tutorialMode: .normal)
                CardView(item: cards[1], isSelecting: false, isSelected: false, isCopied: true, onCopy: {}, onTogglePin: {}, tutorialMode: .normal)
            }
            .frame(height: 130)
            .padding(12)
            .background(Color(uiColor: .systemGroupedBackground))
            .environment(\.colorScheme, scheme)
        }
    }
    .environmentObject(CutlingStore.shared)
}
#endif
