//
//  FillACutlingView.swift
//  CutlingAction
//
//  Fill a Cutling: what is shared (selected text, or a screenshot of a chat) is read on the device, the values found are shown as chips,
//  and every cutling whose blanks those values fit is drawn filled with a Copy button, or a chevron to the fill-in for the rest.
//  The sheet holds no sentence. One switch, off until turned on, offers the values in the keyboard for 10 minutes (FillInShared).
//  Full account: docs/plans/smart-fill-ins/README.md, SF8
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct FillACutlingView: View {
    /// What was shared; nil when the share sheet's Fill segment hands in a picture it has already read.
    var extensionContext: NSExtensionContext?
    let dismiss: () -> Void
    /// Candidates already read from a picture (the share sheet's Fill segment), and the rows above the list there (its control).
    var preread: [FillInCandidate]? = nil
    var top: AnyView? = nil

    @State private var found: [FillInCandidate] = []
    @State private var loaded = false
    @State private var offer = FillInShared.enabled
    @State private var copied: UUID?
    @State private var opened: Cutling?
    @State private var cutlings: [Cutling] = []

    /// A row: a cutling, the values that fill it, and whether any blank is left.
    private struct Row: Identifiable {
        let cutling: Cutling
        let values: [String: String]
        var id: UUID { cutling.id }
        var complete: Bool { cutling.fillInFields.allSatisfy { !(values[$0.key] ?? "").isEmpty } }
    }

    private var rows: [Row] {
        // A cutling shows when a found value fits one of its blanks, filled or only offered (a screenshot's values are never filled).
        cutlings.compactMap { cutling in
            let values = FillInFinder.fill(cutling.fillInFields, with: found, pictures: Self.picturesFill)
            let kinds = Set(cutling.fillInFields.compactMap(\.valueKind))
            return values.isEmpty && !found.contains(where: { kinds.contains($0.kind) }) ? nil : Row(cutling: cutling, values: values)
        }
        .sorted { $0.values.count > $1.values.count }
    }

    /// On an iPhone a screenshot shows one app, so its values may draw a row filled, offered with Copy (iphone-context approval 5).
    /// An iPad screenshot can hold two apps side by side: there its values are only listed, as on the Mac.
    static var picturesFill: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    var body: some View {
        if top != nil {
            content.task { await load() }
        } else {
            NavigationStack {
                content
                    .navigationTitle("Fill a Cutling")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(action: dismiss) { Image(systemName: "xmark") }.accessibilityLabel("Cancel")
                        }
                    }
            }
            .task { await load() }
        }
    }

    private var content: some View {
            Group {
                if !loaded {
                    ProgressView()
                } else if rows.isEmpty {
                    List { if let top { top }; Text("Nothing here fits a blank") }
                } else {
                    List {
                        if let top { top }
                        Section("Found") { chips }
                        Section("Cutlings") { ForEach(rows) { row in rowView(row) } }
                        Section {
                            Toggle("Offer in the Keyboard for 10 Minutes", isOn: $offer)
                                .onChange(of: offer) { _, on in FillInShared.setEnabled(on); if on { writeShared() } }
                        }
                    }
                }
            }
            .sheet(item: $opened) { cutling in
                FillInForm(cutling: cutling, actionTitle: "Copy", initialValues: FillInFinder.fill(cutling.fillInFields, with: found, pictures: Self.picturesFill),
                           offered: found, onDone: { values in copy(cutling, values) }, onCancel: { opened = nil })
            }
    }

    /// The chips: a first name is left out beside the full name it begins ("Budi" beside "Budi Santoso").
    private var chipValues: [FillInCandidate] {
        found.filter { candidate in
            !(candidate.kind == .name && found.contains { $0.kind == .name && $0.value.count > candidate.value.count && $0.value.hasPrefix(candidate.value + " ") })
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(Array(chipValues.enumerated()), id: \.offset) { _, candidate in
                    Label(candidate.value, systemImage: candidate.kind.icon)
                        .font(.footnote)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                }
            }
        }
        .accessibilityIdentifier("fillFound")
    }

    private func rowView(_ row: Row) -> some View {
        Button {
            if row.complete { copy(row.cutling, row.values) } else { opened = row.cutling }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: row.cutling.icon).symbolRenderingMode(.hierarchical).foregroundStyle(.white).frame(width: 28, height: 28)
                    .background(row.cutling.tintColor, in: RoundedRectangle(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.cutling.name).font(.headline)
                    filledText(row.cutling, row.values).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if row.complete {
                    Text(copied == row.cutling.id ? "Copied" : "Copy").font(.subheadline.bold()).foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 6).background(Color.accentColor, in: Capsule())
                } else {
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fillRow-\(row.cutling.name)")
    }

    /// The cutling's text with each blank drawn as its value, or as its name when nothing fills it.
    private func filledText(_ cutling: Cutling, _ values: [String: String]) -> Text {
        var out = Text("")
        // The engine's chunks: dates read in, each If and lookup decided by these values.
        for chunk in Placeholders(cutling.plainValue, marked: true).chunks(.now(values: values, clipboard: nil)) {
            switch chunk {
            case .text(let run): out = out + Text(run)
            case .field(let field):
                if let value = values[field.key], !value.isEmpty { out = out + Text(value).foregroundColor(.accentColor).bold() }
                else { out = out + Text(field.label).italic() }
            case .cursor: break
            }
        }
        return out
    }

    private func copy(_ cutling: Cutling, _ values: [String: String]) {
        let text = cutling.filled(.now(values: values, clipboard: nil)).cutling.plainValue
        // Local only: a value read from what the person shared does not travel by Universal Clipboard.
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]], options: [.localOnly: true])
        FillInCounters.advance(after: cutling)
        copied = cutling.id
        opened = nil
        Task { try? await Task.sleep(for: .milliseconds(700)); dismiss() }
    }

    private func writeShared() {
        FillInShared.write(found.map { FillInSharedValues.Entry(kind: $0.kind, value: $0.value) })
    }

    // MARK: Reading what was shared

    private func load() async {
        FillInShared.deleteIfExpired()
        cutlings = CutlingStore.shared.cutlings.filter { $0.kind == .text && !$0.fillInFields.isEmpty }
        var text = ""
        var route = FillInCandidate.Route.shared
        var picture: [FillInCandidate]? = preread
        for item in (extensionContext?.inputItems ?? []).compactMap({ $0 as? NSExtensionItem }) {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let shared = await Self.string(from: provider) { text += shared + "\n" }
                else if text.isEmpty, picture == nil,
                        let data = provider.hasItemConformingToTypeIdentifier(UTType.image.identifier)
                            ? await Self.imageData(from: provider) : await SharedFallback.read(provider)?.pictureData {
                    // The picture reader: values, and the chat's name from the band under the status bar (iphone-context IC1).
                    let own = FillInFinder.own(fromCutlingTexts: CutlingStore.shared.cutlings.filter { $0.kind == .text }.map(\.plainValue))
                    let reading = await PictureReader.read(data, own: own)
                    picture = reading.candidates
                    text = reading.allText
                    route = .picture
                }
            }
        }
        if let picture { found = picture } else { found = await FillInFinder.find(in: text, route: route) }
        loaded = true
        if offer { writeShared() }
        // The model's names arrive late, as more chips.
        if let names = await FillInNameModel.names(in: text) {
            for name in [names.addressed, names.sender] where !name.isEmpty && !found.contains(where: { $0.value == name }) {
                found.append(FillInCandidate(kind: .name, value: name, quote: "", route: route))
            }
            if offer { writeShared() }
        }
    }

    /// The text a provider holds: an app that registers text as an object hands it over as data, not as a string.
    private static func string(from provider: NSItemProvider) async -> String? {
        guard let item = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) else { return nil }
        if let text = item as? String { return text }
        if let data = item as? Data { return String(data: data, encoding: .utf8) }
        if let text = item as? NSAttributedString { return text.string }
        return nil
    }

    /// The picture's bytes; the reader cuts it down while decoding (a screenshot 30,000 points tall would be 140 MB decoded).
    private static func imageData(from provider: NSItemProvider) async -> Data? {
        // The types the provider registered, in its order: asking for `public.image` itself fails when only `public.png` is registered (iOS 17.2).
        let identifiers = provider.registeredTypeIdentifiers.filter { UTType($0)?.conforms(to: .image) == true } + [UTType.image.identifier]
        for identifier in identifiers {
            guard let item = try? await provider.loadItem(forTypeIdentifier: identifier) else { continue }
            if let url = item as? URL, let data = try? Data(contentsOf: url, options: .alwaysMapped) { return data }
            if let data = item as? Data { return data }
            if let data = (item as? UIImage)?.pngData() { return data }
        }
        guard provider.canLoadObject(ofClass: UIImage.self) else { return nil }
        let image: UIImage? = await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: UIImage.self) { object, _ in continuation.resume(returning: object as? UIImage) }
        }
        return image?.pngData()
    }
}
