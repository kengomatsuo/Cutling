//
//  MessagesPage.swift
//  CutlingMessages
//
//  One page at every height: row A (the scope and Search, the search field, or a fill-in's sentence), then the grid of
//  cutlings, which is the keyboard's reused-cell grid (CutlingKeyGrid). Messages draws the panel; this view has no
//  background, header or glass of its own. Every size and colour is in docs/plans/imessage/mocks/spec.json.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Messages
import SwiftUI
import UIKit

/// The sizes and colours of Cutling's surface in Messages (spec.json `layout`, `tile`, `image`, `colors`).
enum MessagesStyle {
    static let side: CGFloat = 8
    static let gap: CGFloat = 8
    static let rowA: CGFloat = 36
    static let tileHeight: CGFloat = 64
    static let tileMinWidth: CGFloat = 150
    static let squareMinWidth: CGFloat = 80
    static let radius: CGFloat = 16
    static let pad: CGFloat = 10
    static let circle: CGFloat = 36
    static let circleHit: CGFloat = 44

    static let tile = dynamic(light: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.12),
                              dark: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.24))
    static let control = dynamic(light: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.16),
                                 dark: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.32))
    static let previewInk = dynamic(light: UIColor(white: 0, alpha: 0.62), dark: UIColor(white: 1, alpha: 0.66))
    static let press = dynamic(light: UIColor(white: 0, alpha: 0.12), dark: UIColor(white: 1, alpha: 0.18))
    static let placeholder = dynamic(light: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.2),
                                     dark: UIColor(red: 120 / 255, green: 120 / 255, blue: 128 / 255, alpha: 0.3))
    static let greenText = dynamic(light: UIColor(red: 0, green: 0x66 / 255, blue: 0x47 / 255, alpha: 1),
                                   dark: UIColor(red: 0x66 / 255, green: 0xE6 / 255, blue: 0xB3 / 255, alpha: 1))
    static let contrastStroke = dynamic(light: UIColor(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.36),
                                        dark: UIColor(red: 235 / 255, green: 235 / 255, blue: 245 / 255, alpha: 0.4))
    static let green = Color(red: 0, green: 0xBE / 255, blue: 0x86 / 255)
    /// Ink on Cutling's green: white on it is 2.4:1 (FillInForm notes the same).
    static let onGreen = Color(red: 0x04 / 255, green: 0x13 / 255, blue: 0x0D / 255)
    static let badge = Color.black.opacity(0.6)

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

struct MessagesPage: View {
    let model: MessagesModel

    var body: some View {
        VStack(spacing: 0) {
            if !model.loaded {
                Color.clear
            } else if model.cutlings.isEmpty {
                MessagesEmpty(model: model)
            } else if let session = model.shownFill {
                MessagesRow { FillRow(model: model, session: session) }
                MessagesFillPage(model: model, session: session)
            } else {
                MessagesRow { BrowseRow(model: model) }
                MessagesGrid(model: model)
            }
        }
        .overlay(alignment: .top) {
            if let toast = model.toast {
                MessagesToastView(toast: toast)
                    .padding(.top, MessagesStyle.gap)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
    }
}

/// Row A's place: 36 pt, 8 pt in from the sides, 8 pt under the top safe area.
private struct MessagesRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(height: MessagesStyle.rowA)
            .padding(.horizontal, MessagesStyle.side)
            .padding(.top, MessagesStyle.gap)
    }
}

/// The round button at the end of row A, drawn 36 and tapped on 44.
struct CircleButton: View {
    let symbol: String
    let label: Text
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(prominent ? MessagesStyle.onGreen : Color.primary)
                .frame(width: MessagesStyle.circle, height: MessagesStyle.circle)
                .background(prominent ? MessagesStyle.green : MessagesStyle.control, in: Circle())
                .frame(width: MessagesStyle.circleHit, height: MessagesStyle.circleHit)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(width: MessagesStyle.circle, height: MessagesStyle.circle)
        .accessibilityLabel(label)
    }
}

// MARK: - Browsing

private struct BrowseRow: View {
    @Bindable var model: MessagesModel

    var body: some View {
        if model.searching {
            HStack(spacing: MessagesStyle.gap) {
                SearchField(model: model)
                CircleButton(symbol: "xmark", label: Text("Close")) { model.endSearch() }
            }
            .transition(.opacity)
        } else if model.hasImages && model.hasText {
            HStack(spacing: MessagesStyle.gap) {
                Picker(selection: $model.scope) {
                    Text("All").tag(MessagesScope.all)
                    Text("Images").tag(MessagesScope.images)
                    Text("Text").tag(MessagesScope.text)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: .infinity)
                CircleButton(symbol: "magnifyingglass", label: Text("Search")) { model.beginSearch() }
            }
            .transition(.opacity)
        } else {
            // One kind saved: the search field alone, a button until the panel has expanded.
            Button { model.beginSearch() } label: {
                SearchCapsule { Text("Search cutlings").foregroundStyle(MessagesStyle.previewInk) }
            }
            .buttonStyle(.plain)
            .transition(.opacity)
        }
    }
}

private struct SearchCapsule<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(MessagesStyle.previewInk)
            content
                .font(.system(size: 17))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 11)
        .frame(height: MessagesStyle.rowA)
        .background(MessagesStyle.control, in: Capsule())
        .contentShape(Capsule())
    }
}

private struct SearchField: View {
    @Bindable var model: MessagesModel
    @FocusState private var focused: Bool

    var body: some View {
        SearchCapsule {
            TextField(text: $model.query, prompt: Text("Search cutlings").foregroundStyle(MessagesStyle.previewInk)) {
                    Text("Search cutlings")
                }
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .disabled(model.style != .expanded)
        }
        .onChange(of: model.wantsSearchFocus, initial: true) { _, wants in
            guard wants, model.style == .expanded else { return }
            focused = true
            model.searchFocused()
        }
        .onChange(of: model.style) { _, style in
            if style == .expanded, model.wantsSearchFocus { focused = true; model.searchFocused() }
        }
    }
}

private struct MessagesGrid: View {
    let model: MessagesModel

    var body: some View {
        GeometryReader { geo in
            let shown = model.shown
            if shown.isEmpty, model.searching, !model.query.isEmpty {
                ContentUnavailableView.search(text: model.query)
            } else if model.showsSquares {
                let width = geo.size.width - MessagesStyle.side * 2
                let columns = max(1, Int((width + MessagesStyle.gap) / (MessagesStyle.squareMinWidth + MessagesStyle.gap)))
                let side = (width - MessagesStyle.gap * CGFloat(columns - 1)) / CGFloat(columns)
                CutlingKeyGrid(sections: [CutlingKeySection(entries: shown.map(KeyGridEntry.cutling))], cardHeight: side,
                               cardMinWidth: MessagesStyle.squareMinWidth,
                               spacing: MessagesStyle.gap, horizontalPadding: MessagesStyle.side) { entry in
                    if case .cutling(let cutling) = entry { ImageSquare(model: model, cutling: cutling) }
                }
            } else {
                CutlingKeyGrid(sections: [CutlingKeySection(entries: shown.map(KeyGridEntry.cutling))], cardHeight: MessagesStyle.tileHeight,
                               cardMinWidth: MessagesStyle.tileMinWidth, spacing: MessagesStyle.gap,
                               horizontalPadding: MessagesStyle.side) { entry in
                    if case .cutling(let cutling) = entry { MessagesTile(model: model, cutling: cutling) }
                }
            }
        }
    }
}

// MARK: - Tiles

/// The keyboard's flat highlight on touch-down, on the Messages surface, with a light tap.
struct MessagesPressStyle: ButtonStyle {
    var radius: CGFloat = MessagesStyle.radius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(MessagesStyle.press)
                }
            }
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
    }
}

/// The Inserted mark's tick, drawn in as iOS 26 draws its own confirmations; earlier systems show it whole.
private struct InsertedCheckmark: View {
    @State private var drawn = false

    var body: some View {
        if #available(iOS 26.0, *) {
            Image(systemName: "checkmark")
                .symbolEffect(.drawOn, isActive: !drawn)
                .task { drawn = true }
        } else {
            Image(systemName: "checkmark")
        }
    }
}

/// The keyboard's Inserted mark: a veil and the label, or the tick alone where the label does not fit.
private struct InsertedMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous)
                .fill(.ultraThinMaterial)
                .transition(.opacity)
            ViewThatFits {
                Label { Text("Inserted") } icon: { InsertedCheckmark() }
                    .font(.system(size: 15, weight: .semibold))
                InsertedCheckmark()
                    .font(.system(size: 22, weight: .semibold))
            }
            .transition(.blurReplace)
        }
    }
}

private struct TileSurface: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content
            .background(MessagesStyle.tile, in: RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
            .overlay {
                if contrast == .increased {
                    RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous)
                        .strokeBorder(MessagesStyle.contrastStroke, lineWidth: 1)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
    }
}

/// A cutling as a tile: icon, name and two lines of text, as the keyboard's key holds them; a picture shows a small
/// thumbnail beside its name.
struct MessagesTile: View {
    let model: MessagesModel
    let cutling: Cutling

    var body: some View {
        let missing = cutling.kind == .image && model.imageURL(for: cutling) == nil
        Button { model.tap(cutling) } label: {
            Group {
                switch cutling.kind {
                case .text: textContent
                case .image: imageContent
                }
            }
            .padding(MessagesStyle.pad)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .modifier(TileSurface())
            .overlay { if model.marked == cutling.id { InsertedMark() } }
        }
        .buttonStyle(MessagesPressStyle())
        .opacity(missing ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(cutling.shownName))
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(.isButton)
    }

    private var accessibilityValue: Text {
        let kind = cutling.kind == .image ? (model.isGIF(cutling) ? Text(verbatim: "GIF") : Text("Image")) : Text(verbatim: String(cutling.plainValue.prefix(120)))
        return cutling.isPinned ? kind + Text(verbatim: ", ") + Text("Pinned") : kind
    }

    private var title: some View {
        HStack(spacing: 4) {
            if cutling.kind == .text {
                CutlingIconImage(cutling.icon).symbolRenderingMode(.hierarchical)
                    .font(.system(size: 13))
                    .foregroundStyle(cutling.tintColor)
            }
            Text(cutling.shownName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            if cutling.isPinned {
                Spacer(minLength: 0)
                Image(systemName: "pin.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(MessagesStyle.previewInk)
            }
        }
    }

    private var textContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            title
            cutling.displayText(pillSize: 12)
                .font(cutling.textFormat == .code ? .system(size: 12, design: .monospaced) : .system(size: 12))
                .foregroundStyle(MessagesStyle.previewInk)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .allowsHitTesting(false)
        }
    }

    private var imageContent: some View {
        HStack(spacing: 8) {
            ImageThumb(model: model, cutling: cutling)
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                title
                Group {
                    if model.isGIF(cutling) { Text(verbatim: "GIF") } else { Text("Image") }
                }
                .font(.system(size: 12))
                .foregroundStyle(MessagesStyle.previewInk)
            }
        }
        .frame(maxHeight: .infinity)
    }
}

private struct ImageThumb: View {
    let model: MessagesModel
    let cutling: Cutling

    var body: some View {
        if let image = model.thumbnail(for: cutling) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            MessagesStyle.placeholder.overlay {
                Image(systemName: "photo").font(.system(size: 20)).foregroundStyle(MessagesStyle.previewInk)
            }
        }
    }
}

/// A picture in Images: the square itself, with a GIF badge on an animated one.
struct ImageSquare: View {
    let model: MessagesModel
    let cutling: Cutling

    var body: some View {
        let missing = model.imageURL(for: cutling) == nil
        Button { model.tap(cutling) } label: {
            Color.clear
                .overlay { ImageThumb(model: model, cutling: cutling) }
                .overlay(alignment: .bottomLeading) {
                    if model.isGIF(cutling) {
                        Text(verbatim: "GIF")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .frame(height: 16)
                            .background(MessagesStyle.badge, in: Capsule())
                            .padding(5)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: MessagesStyle.radius, style: .continuous))
                .overlay { if model.marked == cutling.id { InsertedMark() } }
        }
        .buttonStyle(MessagesPressStyle())
        .opacity(missing ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(cutling.shownName))
        .accessibilityValue(model.isGIF(cutling) ? Text(verbatim: "GIF") : Text("Image"))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Nothing saved

private struct MessagesEmpty: View {
    let model: MessagesModel

    var body: some View {
        ContentUnavailableView {
            Label("No Cutlings Yet", systemImage: "tray")
        } actions: {
            Menu {
                Button { model.create(.text) } label: { Label("Text Cutling", systemImage: "doc.text") }
                Button { model.create(.image) } label: { Label("Image Cutling", systemImage: "photo") }
            } label: {
                Label("Create Cutling", systemImage: "plus")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(MessagesStyle.onGreen)
            }
            .menuStyle(.button)
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(MessagesStyle.green)
        }
    }
}

// MARK: - Toast

private struct MessagesToastView: View {
    let toast: MessagesToast

    var body: some View {
        Label {
            Text(verbatim: toast.text)
        } icon: {
            Image(systemName: toast.icon)
        }
        .font(.system(size: 15, weight: .semibold))
        .padding(.horizontal, 14)
        .frame(height: MessagesStyle.rowA)
        .background(.regularMaterial, in: Capsule())
        .accessibilityHidden(true)
    }
}
