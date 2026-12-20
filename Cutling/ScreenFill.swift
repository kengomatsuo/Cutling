//
//  ScreenFill.swift
//  Cutling
//
//  One press, mid-chat: a shortcut on the Action button, Back Tap or Control Center runs Apple's Take Screenshot, then
//  Fill from Screenshot. Cutling reads the picture on the iPhone (PictureReader), keeps the values in the keyboard for
//  10 minutes (FillInShared; adding the shortcut is the yes to that), and shows a card over the chat: the values, and
//  the cutlings they fill, drawn filled. On iOS 26 and later each finished row has Copy (SnippetIntent, Button(intent:));
//  before that the card is a picture of the same rows, and the keyboard holds the values. The screenshot is never written.
//  Full account: docs/plans/iphone-context/README.md (IC5)
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import AppIntents
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// What one screenshot gave, as the card draws it; carried to the card as JSON because iOS may redraw the card at any time.
nonisolated struct ScreenFillResult: Codable, Equatable {
    struct Chip: Codable, Equatable { var kind: FillInValueKind; var value: String }
    struct Piece: Codable, Equatable { var text: String; var value: Bool; var blank: Bool }
    struct Row: Codable, Equatable, Identifiable {
        var id: UUID
        var name: String
        var icon: String
        var color: String?
        var pieces: [Piece]
        /// The finished text when every blank is filled: the row has Copy.
        var text: String?
    }
    var chips: [Chip] = []
    var rows: [Row] = []
    /// The values went to the keyboard for 10 minutes.
    var kept = false

    var json: String { (try? String(data: JSONEncoder().encode(self), encoding: .utf8)) ?? "{}" }
    init() {}
    init(json: String) { self = (try? JSONDecoder().decode(ScreenFillResult.self, from: Data(json.utf8))) ?? ScreenFillResult() }
}

nonisolated enum ScreenFill {
    private static var defaults: UserDefaults? { UserDefaults(suiteName: "group.com.matsuokengo.Cutling") }
    /// When Fill from Screenshot last ran: Settings shows the route as on once it has.
    static let lastRunKey = "fillFromScreenLastRun"
    /// The row last copied from the card, so the redrawn card says Copied.
    static let copiedKey = "fillFromScreenCopied"
    /// The rows the card has room for.
    static let maxRows = 4

    static var hasRun: Bool { defaults?.object(forKey: lastRunKey) != nil }
    static var copied: String? { defaults?.string(forKey: copiedKey) }

    /// Reads the screenshot and keeps what it found. Adding the shortcut is the yes to keeping values for 10 minutes: the
    /// first run turns the Settings switch on unless the person has set it; a switch turned off keeps nothing.
    @MainActor
    static func run(_ data: Data) async -> ScreenFillResult {
        let store = CutlingStore.shared
        let texts = store.cutlings.filter { $0.kind == .text }
        let own = FillInFinder.own(fromCutlingTexts: texts.map(\.plainValue))
        let reading = await PictureReader.read(data, own: own)
        var candidates = reading.candidates
        // Where the chat's header gave no name, Apple Intelligence reads the words on screen for who wrote them and who
        // they are to, on the iPhone and only where it is on (FillInNameModel; an iPhone without it skips this).
        if !candidates.contains(where: { $0.kind == .name }), !reading.allText.isEmpty,
           let names = await FillInNameModel.names(in: String(reading.allText.suffix(2_000))) {
            for name in [names.sender, names.addressed] where !name.isEmpty && !candidates.contains(where: { $0.kind == .name && $0.value == name }) {
                candidates.append(FillInCandidate(kind: .name, value: name, quote: "", route: .picture))
            }
        }
        var result = ScreenFillResult()
        // The chips: a first name beside the full name it begins is left out.
        for candidate in candidates where !(candidate.kind == .name && candidates.contains { $0.kind == .name && $0.value.hasPrefix(candidate.value + " ") }) {
            result.chips.append(.init(kind: candidate.kind, value: candidate.value))
        }
        // An iPad screenshot can hold two apps: values are listed and no row is drawn filled.
        let pictures = UIDevice.current.userInterfaceIdiom == .phone
        var rows: [(ScreenFillResult.Row, Int)] = []
        for cutling in texts where !cutling.fillInFields.isEmpty {
            let values = FillInFinder.fill(cutling.fillInFields, with: candidates, pictures: pictures)
            let kinds = Set(cutling.fillInFields.compactMap(\.valueKind))
            guard !values.isEmpty || candidates.contains(where: { kinds.contains($0.kind) }) else { continue }
            let complete = cutling.fillInFields.allSatisfy { !(values[$0.key] ?? "").isEmpty }
            var pieces: [ScreenFillResult.Piece] = []
            for piece in Placeholders(cutling.plainValue, marked: true).pieces {
                switch piece {
                case .text(let run): pieces.append(.init(text: run, value: false, blank: false))
                case .field(let field, _):
                    if let value = values[field.key], !value.isEmpty { pieces.append(.init(text: value, value: true, blank: false)) }
                    else { pieces.append(.init(text: field.label, value: false, blank: true)) }
                default: break
                }
            }
            let text = complete ? cutling.filled(.now(values: values, clipboard: nil)).cutling.plainValue : nil
            rows.append((.init(id: cutling.id, name: cutling.name, icon: cutling.icon, color: cutling.color, pieces: pieces, text: text), values.count))
        }
        result.rows = rows.sorted { $0.1 > $1.1 }.prefix(maxRows).map(\.0)

        if defaults?.object(forKey: FillInShared.enabledKey) == nil { FillInShared.setEnabled(true) }
        result.kept = FillInShared.write(candidates.map { FillInSharedValues.Entry(kind: $0.kind, value: $0.value, picture: true) })
        defaults?.set(Date(), forKey: lastRunKey)
        defaults?.removeObject(forKey: copiedKey)
        return result
    }

    /// What a dialog says the press found: "Found Budi Santoso, A-20517 and Dec 4, 2026."
    static func summary(_ result: ScreenFillResult) -> String {
        guard !result.chips.isEmpty else { return String(localized: "Nothing here fits a blank") }
        let list = result.chips.map(\.value).formatted(.list(type: .and))
        return String(localized: "Found \(list).")
    }
}

// MARK: - Intents

/// Fill from Screenshot, iOS 26 and later: the card with Copy on each finished row.
@available(iOS 26.0, *)
struct FillFromScreenshotIntent: AppIntent {
    static let title: LocalizedStringResource = "Fill from Screenshot"
    static let description = IntentDescription("Reads a screenshot and fills your cutlings with what it finds. The screenshot isn’t saved.")
    static var supportedModes: IntentModes { .background }

    @Parameter(title: "Image", supportedTypeIdentifiers: ["public.image"])
    var image: IntentFile

    init() {}
    init(image: IntentFile) { self.image = image }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ShowsSnippetIntent {
        let result = await ScreenFill.run(image.data)
        return .result(value: ScreenFill.summary(result), snippetIntent: ScreenFillCardIntent(json: result.json))
    }
}

/// The card. It only reads: iOS may run it again to redraw.
@available(iOS 26.0, *)
struct ScreenFillCardIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Fill from Screenshot"
    static let isDiscoverable = false

    @Parameter(title: "Card")
    var json: String

    init() {}
    init(json: String) { self.json = json }

    func perform() async throws -> some IntentResult & ShowsSnippetView {
        let card = ScreenFillResult(json: json), copied = ScreenFill.copied
        return .result(view: await MainActor.run { ScreenFillCard(result: card, copied: copied, interactive: true) })
    }
}

/// Fill from Screenshot before iOS 26: the same card as a picture, and a line naming what was found.
/// Hidden in Shortcuts from iOS 26, where the action with Copy replaces it.
@available(iOS, obsoleted: 26.0)
struct FillFromScreenshotLegacyIntent: AppIntent {
    static let title: LocalizedStringResource = "Fill from Screenshot"
    static let description = IntentDescription("Reads a screenshot and fills your cutlings with what it finds. The screenshot isn’t saved.")

    @Parameter(title: "Image", supportedTypeIdentifiers: ["public.image"])
    var image: IntentFile

    init() {}

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog & ShowsSnippetView {
        let result = await ScreenFill.run(image.data)
        let summary = ScreenFill.summary(result)
        let view = await MainActor.run { ScreenFillCard(result: result, copied: nil, interactive: false) }
        return .result(value: summary, dialog: IntentDialog(stringLiteral: summary), view: view)
    }
}

/// Copy on a card's row: the finished text, local to this iPhone, and the cutling's counters move on once.
struct CopyScreenFillIntent: AppIntent {
    static let title: LocalizedStringResource = "Copy Filled Cutling"
    static let isDiscoverable = false

    @Parameter(title: "Text")
    var text: String
    @Parameter(title: "Cutling")
    var cutlingID: String

    init() {}
    init(text: String, cutlingID: UUID) {
        self.text = text
        self.cutlingID = cutlingID.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // Local only: values read from the screen do not travel by Universal Clipboard.
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]], options: [.localOnly: true])
        if let cutling = CutlingStore.shared.cutlings.first(where: { $0.id.uuidString == cutlingID }) { FillInCounters.advance(after: cutling) }
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(cutlingID, forKey: ScreenFill.copiedKey)
        return .result()
    }
}

// MARK: - The card

struct ScreenFillCard: View {
    let result: ScreenFillResult
    let copied: String?
    let interactive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if result.chips.isEmpty {
                Text("Nothing here fits a blank")
                    .font(.system(size: 15))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ChipFlow(spacing: 6) {
                    ForEach(Array(result.chips.enumerated()), id: \.offset) { _, chip in
                        Label(chip.value, systemImage: chip.kind.icon)
                            .font(.system(size: 13))
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(.quaternary, in: Capsule())
                    }
                }
                if !result.rows.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(result.rows.enumerated()), id: \.element.id) { index, row in
                            if index > 0 { Divider().padding(.leading, 42) }
                            rowView(row)
                        }
                    }
                }
            }
        }
        .padding(16)
    }

    private func rowView(_ row: ScreenFillResult.Row) -> some View {
        HStack(alignment: .top, spacing: 12) {
            CutlingIconImage(row.icon, fillsTile: true)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Cutling.color(fromHex: row.color ?? "") ?? Cutling.palette[row.color ?? ""] ?? Cutling.defaultTint,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).font(.system(size: 17, weight: .semibold)).lineLimit(1)
                filled(row).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let text = row.text {
                copyButton(text: text, id: row.id)
            } else if interactive {
                Button(intent: ViewCutlingIntent(target: CutlingAppEntity(id: row.id, name: row.name))) {
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.tertiary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(row.name))
            }
        }
        .padding(.vertical, 10)
    }

    @ViewBuilder private func copyButton(text: String, id: UUID) -> some View {
        let done = copied == id.uuidString
        let label = Text(done ? String(localized: "Copied") : String(localized: "Copy"))
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(Cutling.defaultTint, in: Capsule())
        if interactive {
            Button(intent: CopyScreenFillIntent(text: text, cutlingID: id)) { label }
                .buttonStyle(.plain)
                .accessibilityIdentifier("screenFillCopy")
        }
    }

    /// The cutling's text with each value bold in Cutling's green and each blank left by its name in italics.
    private func filled(_ row: ScreenFillResult.Row) -> Text {
        row.pieces.reduce(Text("")) { out, piece in
            if piece.value { return out + Text(piece.text).foregroundColor(Cutling.defaultTint).bold() }
            if piece.blank { return out + Text(piece.text).italic() }
            return out + Text(piece.text)
        }
    }
}

/// Chips that wrap onto as many lines as they need.
struct ChipFlow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += line + spacing; line = 0 }
            x += size.width + spacing
            line = max(line, size.height)
        }
        return CGSize(width: width, height: y + line)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, line: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += line + spacing; line = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: min(size.width, bounds.width), height: size.height))
            x += size.width + spacing
            line = max(line, size.height)
        }
    }
}
#endif
