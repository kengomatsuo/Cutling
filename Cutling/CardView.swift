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

    let item: Cutling
    let isSelecting: Bool
    let isSelected: Bool
    /// The card shows its "Copied" confirmation.
    var isCopied = false
    /// What the copy button's circle holds: the copy glyph, nothing (the two frames before the check), or the check.
    @State private var face = CopyFace.copy
    /// The check waits undrawn and draws itself on when it comes.
    @State private var checkUndrawn = true
    /// The check and the circle's light going out together, before the copy glyph is back whole.
    @State private var isFading = false
    /// The steps from copied to the check, or from the check back; a newer change of `isCopied` ends the older one's.
    @State private var faceSteps: Task<Void, Never>?
    /// The check on the circle now was put there by this card's own copy steps, which also take it away: the grid hands
    /// the card its "no longer copied" a few frames late, and waiting for it kept the check 862 to 1,030 ms from its
    /// first stroke to its fade against Shortcuts' 846 ms (filmed on iOS 27.2).
    @State private var checkTimedHere = false
    /// The corner button copies the card, as Shortcuts' play button runs a shortcut; a tap on the card opens it.
    let onCopy: () -> Void
    let onTogglePin: () -> Void
    /// The copy button's circle, 29 pt at the default text size as Shortcuts' play button's, grows with the text.
    @ScaledMetric(relativeTo: .subheadline) private var buttonSize: CGFloat = 29
    /// The copy glyph's point size: 12 pt tall at the default text size, the height of Shortcuts' play glyph in its circle.
    @ScaledMetric(relativeTo: .subheadline) private var copyGlyphSize: CGFloat = 9.5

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
            .accessibilityIdentifier("cutlingCard")
            .accessibilityElement(children: .combine)
            .accessibilityLabel(item.shownName)
            .accessibilityValue(item.kind == .text ? item.writtenText : String(localized: "Image"))
            .accessibilityHint(isSelecting ? String(localized: "Double tap to toggle selection") : String(localized: "Double tap to open, long press for options"))
            .accessibilityAddTraits(isSelecting && isSelected ? .isSelected : [])
            .accessibilityActions {
                if !isSelecting {
                    Button(action: onCopy) { Text("Copy") }
                    Button(action: onTogglePin) { item.isPinned ? Text("Unpin") : Text("Pin") }
                }
            }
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
                Image(systemName: item.icon).symbolRenderingMode(.hierarchical)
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

    /// The copy glyph, and once copied a check, as Shortcuts' play button shows one when a run ends (`CopyTiming`): the
    /// copy glyph is gone in one frame, the circle stands empty for two, the check draws itself on from its left end
    /// (iOS 26; before that it appears whole), and when the card is no longer copied the check and the circle's light go
    /// out together and the copy glyph is back whole in the next frame. Never two glyphs at once. Both glyphs stay in
    /// place and only their opacity changes: inserted and removed, the leaving glyph swelled to the circle's size for a
    /// frame (filmed).
    private var copyGlyph: some View {
        ZStack {
            checkGlyph
                .font(.subheadline.weight(.semibold))
                .opacity(face == .check ? 1 : 0)
            Image(systemName: "doc.on.doc.fill")
                .font(.system(size: copyGlyphSize, weight: .semibold))
                .opacity(face == .copy ? 1 : 0)
        }
        .opacity(isFading ? 0 : 1)
        // A card that comes on screen already copied (scrolled back to) shows its check at once.
        .onAppear { if isCopied { showFace(.check) } }
        // A recycled cell shows another card: its button starts from that card's own state.
        .onChange(of: item.id) {
            faceSteps?.cancel()
            checkTimedHere = false
            showFace(isCopied ? .check : .copy)
        }
        .onChange(of: isCopied) { _, copied in
            if copied {
                faceSteps?.cancel()
                checkTimedHere = true
                faceSteps = Task { @MainActor in
                    // A second copy during the fade starts from the copy glyph again.
                    showFace(.copy)
                    // The finger has just lifted: the held button eases back to full first, as Shortcuts' does.
                    try? await Task.sleep(for: CopyTiming.release)
                    guard !Task.isCancelled else { return }
                    showFace(.empty)
                    try? await Task.sleep(for: CopyTiming.empty)
                    guard !Task.isCancelled else { return }
                    showFace(.check)
                    // The check stays as long as Shortcuts', counted from its own first stroke, then goes out.
                    try? await Task.sleep(for: CopyTiming.check)
                    guard !Task.isCancelled else { return }
                    await fadeToCopy()
                    if !Task.isCancelled { checkTimedHere = false }
                }
            } else if !checkTimedHere, face != .copy {
                // A card that came on screen already copied shows a check no steps of its own will take away.
                faceSteps?.cancel()
                faceSteps = Task { @MainActor in await fadeToCopy() }
            }
        }
    }

    /// The check and the circle's light go out together on a straight line, and the copy glyph is back whole after.
    private func fadeToCopy() async {
        withAnimation(.linear(duration: CopyTiming.fadeSeconds)) { isFading = true }
        try? await Task.sleep(for: .seconds(CopyTiming.fadeSeconds))
        guard !Task.isCancelled else { return }
        showFace(.copy)
    }

    @ViewBuilder
    private var checkGlyph: some View {
        if #available(iOS 26, macOS 26, *) {
            Image(systemName: "checkmark").symbolEffect(.drawOn, isActive: checkUndrawn)
        } else {
            Image(systemName: "checkmark")
        }
    }

    /// Puts one face in the circle in a single frame, with no animation of its own; a check then draws itself on.
    private func showFace(_ new: CopyFace) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) {
            face = new
            isFading = false
            if new != .check { checkUndrawn = true }
        }
        if new == .check { checkUndrawn = false }
    }

    /// The copy button keeps iOS's own neutral colours, never the card's: the secondary label on the tertiary fill, as iOS's
    /// round buttons on a light surface draw (Shortcuts draws white on its tile's colour only because its tiles are coloured;
    /// a card is light). It takes Shortcuts' size, press and check timing. A picture's button keeps the primary label on a
    /// material, readable over any photo.
    private var copyInk: AnyShapeStyle {
        item.kind == .image ? AnyShapeStyle(HierarchicalShapeStyle.primary) : AnyShapeStyle(HierarchicalShapeStyle.secondary)
    }
    private var copyGround: AnyShapeStyle {
        item.kind == .image ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(.fill.tertiary)
    }
    /// No white is laid over the neutral circle.
    private var copyLight: Double { 0 }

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
                    // Copies the card, where Shortcuts' tile has its play button; once copied it shows a check, as
                    // Shortcuts' does when a run ends.
                    copyGlyph
                        .foregroundStyle(copyInk)
                        .frame(width: buttonSize, height: buttonSize)
                }
                .buttonStyle(CopyPressStyle(ground: copyGround, light: copyLight, reach: max(0, (44 - buttonSize) / 2)))
                .accessibilityLabel(isCopied ? Text("Copied") : Text("Copy"))
                .accessibilityIdentifier("copyButton")
            }
        }
    }
}

/// What the copy button's circle holds.
private enum CopyFace { case copy, empty, check }

/// Shortcuts' play button on a shortcut's tile, measured on iOS 27.2 from screenshots and from every changed frame of
/// screen recordings (docs/plans/release-2.0/proof/shortcuts-cards.md). The card's copy button takes each value.
enum CopyTiming {
    /// The white over the tile's colour that makes the circle: 18.2 of 255 levels more on every channel, whatever the
    /// colour, in light and dark.
    static let light = 18.2 / 255
    /// The same under the check: 20.3 levels.
    static let checkLight = 20.3 / 255
    /// Held: the glyph and the light at 0.75 of rest, from the first frame.
    static let pressed = 0.75
    /// Lifted: back to rest on an ease-out of 0.33 s.
    static let releaseSeconds = 0.33
    static let release: Duration = .seconds(releaseSeconds)
    /// The circle stands empty for two frames before the check's first stroke.
    static let empty: Duration = .milliseconds(33)
    /// From the check's first stroke to the start of its fade: it is drawn within about 300 ms and stays 530 more
    /// (846 ms filmed).
    static let check: Duration = .milliseconds(830)
    /// The check and the light go out on a straight line over 190 ms; the glyph is back whole in the next frame.
    static let fadeSeconds = 0.19
    /// How long a card stays copied, which its label says to VoiceOver: as long as its check takes to start going out.
    /// The card times the check itself (`CardView.checkTimedHere`).
    static let copied: Duration = release + empty + check
}

/// Shortcuts' play button while held: in the first frame its glyph and the circle's light fall to 0.75 of rest, and on
/// lifting they ease back over 0.33 s. The colour under them stays.
private struct CopyPressStyle: ButtonStyle {
    /// What the button stands on: the card's colour, or a material on a picture.
    let ground: AnyShapeStyle
    /// The white laid over the ground, which makes the circle lighter than the colour, as on a tile.
    let light: Double
    /// How far past the circle the button takes a tap: to 44 pt across, into the card's margin, without moving anything.
    let reach: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let strength = configuration.isPressed ? CopyTiming.pressed : 1
        configuration.label
            .opacity(strength)
            .background {
                Circle().fill(ground)
                Circle().fill(.white).opacity(light * strength).blendMode(.plusLighter)
            }
            .animation(configuration.isPressed ? nil : .easeOut(duration: CopyTiming.releaseSeconds), value: configuration.isPressed)
            .padding(reach)
            .contentShape(Rectangle())
            .padding(-reach)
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
/// One card copied at 2 s and no longer copied `CopyTiming.copied` later, as the grid shows it; the app shows it on launch with
/// `-COPY_DEMO`, to film the copy button frame by frame.
struct CopyDemo: View {
    @State private var copied = false
    var body: some View {
        CardView(item: Cutling(name: "BCA Account", value: "7520230411", icon: "building.columns.fill", color: "38c554"),
                 isSelecting: false, isSelected: false, isCopied: copied, onCopy: {}, onTogglePin: {})
            .frame(width: 200, height: 130)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .task {
                try? await Task.sleep(for: .seconds(2))
                copied = true
                try? await Task.sleep(for: CopyTiming.copied)
                copied = false
            }
    }
}

/// Icons saved in outline (an ID card picked from Shortcuts' list, an airplane with no filled form) as cards draw them.
#Preview("Cards, outline icons") {
    let cards = [
        Cutling(name: "ID Card Number", value: "3173 0412 9601 0002", icon: "person.number.sign.rectangle", color: "1281ff"),
        Cutling(name: "Flight", value: "GA 410", icon: "airplane", color: "f7a33c"),
        Cutling(name: "Watch", value: "Series 11", icon: "applewatch", color: "7e8994"),
        Cutling(name: "Contact", value: "Card", icon: "person.text.rectangle", color: "b671e2"),
    ]
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
        ForEach(cards) { card in
            CardView(item: card, isSelecting: false, isSelected: false, isCopied: false, onCopy: {}, onTogglePin: {}).frame(height: 130)
        }
    }
    .padding(12)
    .background(Color(uiColor: .systemGroupedBackground))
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
                CardView(item: cards[0], isSelecting: false, isSelected: false, isCopied: false, onCopy: {}, onTogglePin: {})
                CardView(item: cards[1], isSelecting: false, isSelected: false, isCopied: true, onCopy: {}, onTogglePin: {})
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
