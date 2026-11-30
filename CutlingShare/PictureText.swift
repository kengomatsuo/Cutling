//
//  PictureText.swift
//  CutlingShare
//
//  The share sheet's choice for one picture: Image (today's form), Text (the picture as a strip with each value boxed where it
//  was read, then the values as rows to tick, each saved as its own text cutling named by its kind) and Fill (Fill a Cutling on
//  the picture's values). The picture is read by PictureReader; the choice is made for the person only when the read lands
//  inside the budget, and never moves by itself once drawn.
//  Full account: docs/plans/iphone-context/README.md (IC2, IC3, IC4)
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
import UIKit
import VisionKit

/// What the sheet knows about the one picture shared.
struct PictureChoice {
    /// nil while the picture is still being read past the budget: Text shows a spinner.
    var reading: PictureReading?
    var segment: PictureReading.Segment = .image
    /// The person changed the segment, ticked a value or edited one: a late read never moves what they chose.
    var touched = false
    var ticked: Set<UUID> = []
    /// Each value as the cutling it becomes, edited on its row's page.
    var items: [UUID: SharedItem] = [:]
    /// Words picked by hand with Live Text, first above what was found.
    var selected: PictureValue?
    /// A screenshot whose values fit a cutling's blanks: the Fill segment exists.
    var fillAvailable = false

    /// The rows under Found, in order.
    var rows: [PictureValue] {
        (selected.map { [$0] } ?? []) + (reading?.values ?? [])
    }

    /// The ticked rows as the cutlings to save, in row order.
    var toSave: [SharedItem] {
        rows.filter { ticked.contains($0.id) }.compactMap { items[$0.id] }
    }

    /// The share sheet's budget for the read before it draws (spec.json timing.budgetMs).
    static let budget: Duration = .milliseconds(1_200)

    /// A name nobody chose: the sheet's own, or a camera's or screenshot's file name. A name the person gave is kept.
    static func isPlaceholderName(_ name: String) -> Bool {
        name == String(localized: "Shared Image")
            || name.range(of: #"^(IMG|PXL|DSC|DCIM|Photo|Image|Screenshot|Screen Shot)[ _-]?.*\d"#, options: [.regularExpression, .caseInsensitive]) != nil
            || name.allSatisfy { $0.isNumber || "_- ".contains($0) }
    }

    /// A link that may be a one-time key (a login, a payment, a reset): its page is never fetched, since opening it could use
    /// it up or act on it. Only its address is shown.
    static func looksLikeToken(_ link: String) -> Bool {
        guard let parts = URLComponents(string: link), let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme) else { return true }
        let keys: Set<String> = ["token", "code", "otp", "auth", "key", "sig", "signature", "session", "ticket", "nonce", "invite", "reset", "login", "pay", "payment"]
        if (parts.queryItems ?? []).contains(where: { keys.contains($0.name.lowercased()) || ($0.value ?? "").count >= 20 }) { return true }
        return parts.path.split(separator: "/").contains { segment in
            segment.count >= 20 && segment.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        } || parts.path.lowercased().split(separator: "/").contains { keys.contains(String($0)) }
    }

    /// Lets the first of two racers through, once.
    final class FirstOf: @unchecked Sendable {
        private let lock = NSLock()
        private var taken = false
        func claim() -> Bool { lock.withLock { defer { taken = true }; return !taken } }
    }

    /// The cutling a value becomes: named by its kind, with that kind's icon and the input types its text suggests.
    static func item(for value: PictureValue) -> SharedItem {
        let suggestion = InputTypeCategory.suggest(from: value.value, defaultIcon: value.kind.icon, defaultName: value.kind.title)
        return SharedItem(name: value.label ?? value.kind.title, icon: value.kind.icon, content: .text(value.value),
                          inputTypeTriggers: value.kind == .allText || value.kind == .selectedText ? [] : suggestion.triggers,
                          sensitiveContentTypes: SensitiveContentType.detect(in: value.value))
    }
}

// MARK: - The control

struct PictureSegmentControl: View {
    @Binding var segment: PictureReading.Segment
    let reading: Bool
    let fill: Bool

    var body: some View {
        Picker(selection: $segment) {
            Text("Image").tag(PictureReading.Segment.image)
            if reading {
                // Still reading: Text is there and says so.
                Text("\(Image(systemName: "circle.dotted")) \(String(localized: "Text"))").tag(PictureReading.Segment.text)
            } else {
                Text("Text").tag(PictureReading.Segment.text)
            }
            if fill { Text("Fill").tag(PictureReading.Segment.fill) }
        } label: {
            EmptyView()
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .accessibilityIdentifier("pictureSegment")
    }
}

// MARK: - The strip

/// The picture, cut to where its values are, with each value boxed where it was read. A tap opens Select Text.
struct PictureStrip: View {
    let image: UIImage
    let boxes: [CGRect]
    var height: CGFloat = 132

    var body: some View {
        GeometryReader { geo in
            let layout = Self.layout(image: image.size, boxes: boxes, width: geo.size.width, height: height)
            ZStack(alignment: .topLeading) {
                Image(uiImage: image)
                    .resizable()
                    .frame(width: layout.size.width, height: layout.size.height)
                    .offset(x: layout.offset.x, y: layout.offset.y)
                ForEach(Array(boxes.enumerated()), id: \.offset) { _, box in
                    let rect = CGRect(x: box.minX * layout.size.width + layout.offset.x - 3, y: box.minY * layout.size.height + layout.offset.y - 2,
                                      width: box.width * layout.size.width + 6, height: box.height * layout.size.height + 4)
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Cutling.defaultTint.opacity(0.16))
                        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Cutling.defaultTint, lineWidth: 1.5))
                        .frame(width: rect.width, height: rect.height)
                        .offset(x: rect.minX, y: rect.minY)
                }
            }
            .frame(width: geo.size.width, height: height, alignment: .topLeading)
            .clipped()
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityHidden(true)
    }

    /// The size the picture is drawn at and where, so the values' region fills the width and sits in the middle of the height.
    static func layout(image: CGSize, boxes: [CGRect], width: CGFloat, height: CGFloat) -> (size: CGSize, offset: CGPoint) {
        guard image.width > 0, image.height > 0 else { return (.zero, .zero) }
        var region = boxes.reduce(CGRect.null) { $0.union($1) }
        if region.isNull { region = CGRect(x: 0, y: 0, width: 1, height: 0.2) }
        region = region.insetBy(dx: -0.04, dy: -0.02).intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        // As wide as the values need, never smaller than the strip.
        let scale = max(width / max(region.width * image.width, 1), height / image.height, width / image.width)
        let size = CGSize(width: image.width * scale, height: image.height * scale)
        var x = -region.midX * size.width + width / 2
        var y = -region.midY * size.height + height / 2
        x = min(0, max(width - size.width, x))
        y = min(0, max(height - size.height, y))
        return (size, CGPoint(x: x, y: y))
    }
}

// MARK: - A row

struct PictureValueRow: View {
    let value: PictureValue
    let ticked: Bool
    let saved: Bool
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: toggle) {
                Image(systemName: ticked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(ticked ? AnyShapeStyle(Cutling.defaultTint) : AnyShapeStyle(.tertiary))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(saved)
            .opacity(saved ? 0.4 : 1)
            Image(systemName: value.kind.icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Cutling.defaultTint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .opacity(saved ? 0.4 : 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(value.label ?? value.kind.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(saved ? .secondary : .primary)
                Text(saved ? String(localized: "Already Saved") : value.value.replacingOccurrences(of: "\n", with: " "))
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(value.label ?? value.kind.title), \(saved ? String(localized: "Already Saved") : value.value)"))
        .accessibilityAddTraits(ticked ? .isSelected : [])
        .accessibilityAction(named: Text(ticked ? "Deselect" : "Select")) { if !saved { toggle() } }
        .accessibilityIdentifier("pictureRow-\(value.kind.rawValue)")
    }
}

// MARK: - Picking by hand

/// The picture with Live Text: drag over any words, then the checkmark returns them.
struct SelectTextPage: View {
    let image: UIImage
    let done: (String) -> Void
    @State private var selection = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        LiveTextImage(image: image, selection: $selection)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Select Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        done(selection)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Cutling.defaultTint)
                    .disabled(selection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Done")
                }
            }
    }

    /// Live Text reads the same languages as the reader; where the device has no Live Text the strip does not open.
    static var available: Bool { ImageAnalyzer.isSupported }
}

private struct LiveTextImage: UIViewRepresentable {
    let image: UIImage
    @Binding var selection: String

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection) }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView(image: image)
        view.contentMode = .scaleAspectFit
        view.isUserInteractionEnabled = true
        let interaction = ImageAnalysisInteraction()
        interaction.delegate = context.coordinator
        interaction.preferredInteractionTypes = .textSelection
        view.addInteraction(interaction)
        context.coordinator.interaction = interaction
        Task { @MainActor in
            let analyzer = ImageAnalyzer()
            if let analysis = try? await analyzer.analyze(image, configuration: ImageAnalyzer.Configuration([.text])) {
                interaction.analysis = analysis
            }
        }
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {}

    final class Coordinator: NSObject, ImageAnalysisInteractionDelegate {
        var selection: Binding<String>
        weak var interaction: ImageAnalysisInteraction?
        init(selection: Binding<String>) { self.selection = selection }

        func textSelectionDidChange(_ interaction: ImageAnalysisInteraction) {
            selection.wrappedValue = interaction.selectedText
        }
    }
}
