//
//  MacPickerPreview.swift
//  Cutling: the preview that opens beside a row (the eye, ⌘Y, or Preview in the row's menu).
//
//  A text cutling shows its whole text, selectable, with its length and date; a picture shows fitted, with its pixel
//  size, its date and Save as File…. The popover's chrome is the system's.
//

#if os(macOS)
import SwiftUI
import AppKit
import ImageIO

struct MacPickerPreview: View {
    let cutling: Cutling
    /// The picture's file. Its size is read from the header at once, so the popover is the right height before the picture
    /// loads (a popover does not grow afterwards).
    let imageURL: URL?
    let onSaveToDisk: () -> Void
    @State private var image: NSImage?
    @State private var pixelSize: CGSize?
    @State private var loaded = false

    init(cutling: Cutling, imageURL: URL?, onSaveToDisk: @escaping () -> Void) {
        self.cutling = cutling
        self.imageURL = imageURL
        self.onSaveToDisk = onSaveToDisk
        _pixelSize = State(initialValue: imageURL.flatMap(Self.pixelDimensions))
    }

    private var pictureHeight: CGFloat {
        guard let size = pixelSize, size.width > 0 else { return 120 }
        return min(280, (Style.w - Style.pad * 2) * size.height / size.width)
    }

    private typealias Style = MacPickerStyle.Peek

    var body: some View {
        VStack(alignment: .leading, spacing: Style.gap) {
            Text(verbatim: cutling.name)
                .font(.system(size: MacPickerStyle.Row.title, weight: .semibold))
                .lineLimit(1)
            if cutling.kind == .image { picture } else { text }
            HStack(alignment: .bottom, spacing: MacPickerStyle.Search.gap) {
                facts
                Spacer(minLength: 0)
                if cutling.kind == .image, image != nil { saveButton }
            }
        }
        .padding(Style.pad)
        .frame(width: Style.w)
        .task(id: imageURL) { await loadPicture() }
    }

    private var text: some View {
        ScrollView {
            TextPreviewView(text: cutling.value, format: cutling.textFormat, size: Style.font, maxLines: 0, selectable: true, hidesCursor: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: 280)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var picture: some View {
        if let image {
            // Fitted to the popover's width (a wide picture keeps its proportions, a tall one stops at 280 pt).
            let shape = RoundedRectangle(cornerRadius: Style.imageRadius, style: .continuous)
            Image(nsImage: image)
                .resizable()
                .aspectRatio(pixelSize.map { $0.width / max($0.height, 1) } ?? image.size.width / max(image.size.height, 1), contentMode: .fit)
                .background(MacPickerStyle.Palette.paper)
                .clipShape(shape)
                .overlay(shape.strokeBorder(MacPickerStyle.Palette.separator, lineWidth: MacPickerStyle.hairline))
                .frame(maxWidth: .infinity, minHeight: pictureHeight, maxHeight: 280)
        } else if loaded {
            // The file is missing: the photo symbol, and no facts.
            Image(systemName: "photo")
                .font(.system(size: MacPickerStyle.Empty.icon))
                .foregroundStyle(MacPickerStyle.Palette.tertiary)
                .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            ProgressView().frame(maxWidth: .infinity, minHeight: pictureHeight)
        }
    }

    @ViewBuilder
    private var facts: some View {
        if cutling.kind == .image, pixelSize == nil {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 0) {
                if let size = pixelSize {
                    Text(verbatim: "\(Int(size.width)) × \(Int(size.height)) px").foregroundStyle(MacPickerStyle.Palette.secondary)
                } else {
                    Text("\(cutling.plainValue.count) chars").foregroundStyle(MacPickerStyle.Palette.secondary)
                }
                Text(cutling.createdDate.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(MacPickerStyle.Palette.tertiary)
            }
            .font(.system(size: Style.meta).monospacedDigit())
        }
    }

    private var saveButton: some View {
        Button(action: onSaveToDisk) {
            Label("Save as File\u{2026}", systemImage: "square.and.arrow.down")
                .labelStyle(.titleAndIcon)
                .font(.system(size: MacPickerStyle.Bar.buttonFont, weight: .medium))
                .padding(.horizontal, MacPickerStyle.Choice.padX)
                .frame(height: Style.button)
                .background(MacPickerStyle.Palette.control, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    /// A preview-sized picture (at most 640 pt on the long edge) through ImageIO, so a 4K screenshot is never
    /// read in whole; the pixel size comes from the file's metadata without decoding it.
    private func loadPicture() async {
        guard cutling.kind == .image, let url = imageURL else { return }
        let result = await Task.detached { () -> (NSImage?, CGSize?) in
            (Self.loadPreview(url: url, maxDimension: 640), Self.pixelDimensions(url: url))
        }.value
        image = result.0
        pixelSize = result.1
        loaded = true
    }

    nonisolated static func loadPreview(url: URL, maxDimension: CGFloat) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension * 2,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    nonisolated static func pixelDimensions(url: URL) -> CGSize? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Int,
              let height = props[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return CGSize(width: width, height: height)
    }
}
#endif
