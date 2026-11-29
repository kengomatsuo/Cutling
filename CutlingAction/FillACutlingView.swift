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
import Vision
import UniformTypeIdentifiers

struct FillACutlingView: View {
    let extensionContext: NSExtensionContext
    let dismiss: () -> Void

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
            let values = FillInFinder.fill(cutling.fillInFields, with: found)
            let kinds = Set(cutling.fillInFields.compactMap(\.valueKind))
            return values.isEmpty && !found.contains(where: { kinds.contains($0.kind) }) ? nil : Row(cutling: cutling, values: values)
        }
        .sorted { $0.values.count > $1.values.count }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !loaded {
                    ProgressView()
                } else if rows.isEmpty {
                    List { Text("Nothing here fits a blank") }
                } else {
                    List {
                        Section("Found") { chips }
                        Section("Cutlings") { ForEach(rows) { row in rowView(row) } }
                        Section {
                            Toggle("Offer in the Keyboard for 10 Minutes", isOn: $offer)
                                .onChange(of: offer) { _, on in FillInShared.setEnabled(on); if on { writeShared() } }
                        }
                    }
                }
            }
            .navigationTitle("Fill a Cutling")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: dismiss) { Image(systemName: "xmark") }.accessibilityLabel("Cancel")
                }
            }
            .sheet(item: $opened) { cutling in
                FillInForm(cutling: cutling, actionTitle: "Copy", initialValues: FillInFinder.fill(cutling.fillInFields, with: found), offered: found,
                           onDone: { values in copy(cutling, values) }, onCancel: { opened = nil })
            }
        }
        .task { await load() }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(Array(found.enumerated()), id: \.offset) { _, candidate in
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
                Image(systemName: row.cutling.icon).foregroundStyle(.white).frame(width: 28, height: 28)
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
        for item in extensionContext.inputItems.compactMap({ $0 as? NSExtensionItem }) {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let shared = await Self.string(from: provider) { text += shared + "\n" }
                else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier), text.isEmpty,
                        let image = await Self.image(from: provider) { text = await Self.recognise(image); route = .picture }
            }
        }
        found = await FillInFinder.find(in: text, route: route)
        loaded = true
        if offer { writeShared() }
        // The model's names arrive late, as more chips.
        if FillInNameModel.enabled, let names = await FillInNameModel.names(in: text) {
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

    private static func image(from provider: NSItemProvider) async -> UIImage? {
        guard let item = try? await provider.loadItem(forTypeIdentifier: UTType.image.identifier) else { return nil }
        // Cut down while decoding: a screenshot 30,000 points tall would be 140 MB decoded, over an extension's memory.
        if let url = item as? URL, let data = try? Data(contentsOf: url, options: .alwaysMapped) { return loadDisplayImage(from: data, maxPixels: 2_000) }
        if let data = item as? Data { return loadDisplayImage(from: data, maxPixels: 2_000) }
        return item as? UIImage
    }

    /// The words in a picture, read on the device. A large screenshot is made smaller first: an extension has little memory.
    private static func recognise(_ image: UIImage) async -> String {
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2_000 / max(longest, 1))
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let small = UIGraphicsImageRenderer(size: target, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        guard let cg = small.cgImage else { return "" }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let lines = (request.results as? [VNRecognizedTextObservation])?.compactMap { $0.topCandidates(1).first?.string } ?? []
                continuation.resume(returning: lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.automaticallyDetectsLanguage = true
            if let supported = try? request.supportedRecognitionLanguages() {
                request.recognitionLanguages = FillInFinder.readingLanguages(supported: supported)
            }
            DispatchQueue.global(qos: .userInitiated).async {
                do { try VNImageRequestHandler(cgImage: cg).perform([request]) } catch { continuation.resume(returning: "") }
            }
        }
    }
}
