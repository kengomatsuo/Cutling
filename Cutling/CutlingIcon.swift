//
//  CutlingIcon.swift
//  Cutling
//
//  A cutling's icon: an SF Symbol, or `picture:<file>` (a photo or an App Store app's icon in the App Group's Images
//  folder), so the stored `icon` string decodes as before and the picture draws offline in every target.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import CloudKit
import CryptoKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
typealias IconPlatformImage = UIImage
#else
import AppKit
typealias IconPlatformImage = NSImage
#endif

enum CutlingIcon: Hashable, Sendable {
    case symbol(String)
    /// A file in the Images folder.
    case picture(String)

    nonisolated static let prefix = "picture:"

    /// What Cutling 2.0 and older show for a picture icon, and what shows here while its file has not arrived: those builds
    /// draw every icon as an SF Symbol and would draw a `picture:` name as an empty tile, so CloudKit's `icon` field carries
    /// this symbol and the picture travels in fields they never read.
    nonisolated static let pictureFallback = "photo.fill"

    nonisolated init(_ stored: String) {
        if stored.hasPrefix(Self.prefix) {
            self = .picture(String(stored.dropFirst(Self.prefix.count)))
        } else {
            self = .symbol(stored)
        }
    }

    nonisolated var stored: String {
        switch self {
        case .symbol(let name): name
        case .picture(let file): Self.prefix + file
        }
    }

    /// The symbol where only a symbol can go (a Spotlight keyword, a system menu's image).
    nonisolated var symbol: String {
        switch self {
        case .symbol(let name): name
        case .picture: Self.pictureFallback
        }
    }

    /// A picture's file name as Cutling makes it (`icon-<hash>.jpg`); anything else from a record is refused, so a record
    /// can never name a path outside the Images folder.
    nonisolated static func isPictureFile(_ name: String) -> Bool {
        name.hasPrefix("icon-") && name.hasSuffix(".jpg") && name.dropFirst(5).dropLast(4).allSatisfy(\.isHexDigit)
    }
}

// MARK: - Making a picture icon

extension CutlingIcon {
    /// 288 px a side: the largest place an icon is drawn is Choose Icon's 89.5 pt preview, at 3x.
    nonisolated static let pictureSide = 288

    /// A picture icon from image data (a photo, an app's artwork): its centre square at 288 px, as a JPEG of a few tens of
    /// kilobytes (small enough to go up with every save of its card, see `write`), named by its bytes so one picture is
    /// one file on every device. Returns the `icon` string, or nil when the data is no picture.
    @MainActor static func makePicture(from data: Data) async -> String? {
        let directory = CutlingStore.shared.imagesDirectory
        return await Task.detached(priority: .userInitiated) { picture(from: data, in: directory) }.value
    }

    nonisolated private static func picture(from data: Data, in directory: URL) -> String? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              var width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              var height = properties[kCGImagePropertyPixelHeight] as? CGFloat, min(width, height) > 0 else { return nil }
        // Orientations 5 to 8 turn the picture a quarter, so its short side is the other one.
        if let orientation = properties[kCGImagePropertyOrientation] as? Int, orientation >= 5 { swap(&width, &height) }
        let side = CGFloat(pictureSide)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: min(4096, ceil(max(width, height) * side / min(width, height))),
        ]
        guard let scaled = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let context = CGContext(data: nil, width: pictureSide, height: pictureSide, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        // A transparent picture sits on white, as an app icon does on the Home Screen.
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        let scale = side / CGFloat(min(scaled.width, scaled.height))
        let drawn = CGSize(width: CGFloat(scaled.width) * scale, height: CGFloat(scaled.height) * scale)
        context.interpolationQuality = .high
        context.draw(scaled, in: CGRect(x: (side - drawn.width) / 2, y: (side - drawn.height) / 2, width: drawn.width, height: drawn.height))
        guard let square = context.makeImage() else { return nil }
        let jpeg = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(jpeg, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, square, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        let bytes = jpeg as Data
        let name = "icon-" + SHA256.hash(data: bytes).prefix(16).map { String(format: "%02x", $0) }.joined() + ".jpg"
        let url = directory.appendingPathComponent(name)
        if !FileManager.default.fileExists(atPath: url.path) {
            do { try bytes.write(to: url, options: .atomic) } catch { return nil }
        }
        return prefix + name
    }

    /// Deletes the picture icons no cutling uses any more (a picture chosen and then replaced, or chosen in an editor that
    /// was cancelled). Only files a day old: one just chosen in an open editor is not saved on any cutling yet.
    @MainActor static func removeUnusedPictures(from store: CutlingStore) {
        var used = Set((store.cutlings + store.historyCutlings).map(\.icon) + store.folders.map(\.icon))
        #if MAIN_APP
        used.formUnion(store.recentlyDeleted.map(\.cutling.icon))
        used.formUnion(PendingCutlings.read()?.items.map(\.icon) ?? [])
        #endif
        let directory = store.imagesDirectory
        Task.detached(priority: .background) {
            let dayAgo = Date().addingTimeInterval(-86_400)
            let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
            for url in files where isPictureFile(url.lastPathComponent) && !used.contains(prefix + url.lastPathComponent) {
                guard let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, date < dayAgo else { continue }
                try? FileManager.default.removeItem(at: url)
            }
        }
    }
}

// MARK: - CloudKit

extension CutlingIcon {
    /// `icon` always holds a symbol, so Cutling 2.0 shows `pictureFallback`. Known records keep only system fields, so the
    /// small JPEG goes up with every save of its card rather than guessing whether the server has it.
    nonisolated static func write(_ stored: String, into record: CKRecord, imagesDirectory: URL) {
        let icon = CutlingIcon(stored)
        record["icon"] = icon.symbol as CKRecordValue
        guard CloudKitSchema.writesIconPictureFields else { return }
        switch icon {
        case .symbol:
            record["iconPictureName"] = nil
            record["iconPicture"] = nil
        case .picture(let name):
            let url = imagesDirectory.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            record["iconPictureName"] = name as CKRecordValue
            record["iconPicture"] = CKAsset(fileURL: url)
        }
    }

    /// A record's icon as this build stores it: its picture where the record carries one and `icon` still holds the
    /// fallback (Cutling 2.0 writes only `icon`, so a symbol it chose since replaces the picture), else the symbol.
    nonisolated static func read(from record: CKRecord, symbol: String, imagesDirectory: URL) -> String {
        guard symbol == pictureFallback, let name = record["iconPictureName"] as? String, isPictureFile(name) else { return symbol }
        let url = imagesDirectory.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: url.path) { return prefix + name }
        guard let source = (record["iconPicture"] as? CKAsset)?.fileURL,
              (try? FileManager.default.copyItem(at: source, to: url)) != nil else { return symbol }
        return prefix + name
    }
}

// MARK: - Drawing

/// The pictures drawn, decoded once each off the main thread and kept while memory allows (the keyboard has 77 MB; a
/// picture icon is 288 px, 330 KB decoded).
@MainActor private enum PictureIcons {
    static let cache: NSCache<NSString, IconPlatformImage> = {
        let cache = NSCache<NSString, IconPlatformImage>()
        cache.countLimit = 60
        return cache
    }()

    /// The picture, or nil when its file is missing.
    static func load(_ name: String) async -> IconPlatformImage? {
        if let image = cache.object(forKey: name as NSString) { return image }
        let url = CutlingStore.shared.imagesDirectory.appendingPathComponent(name)
        let decoded = await Task.detached(priority: .userInitiated) { () -> CGImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        }.value
        guard let decoded else { return nil }
        #if canImport(UIKit)
        let image = UIImage(cgImage: decoded)
        #else
        let image = NSImage(cgImage: decoded, size: NSSize(width: decoded.width, height: decoded.height))
        #endif
        cache.setObject(image, forKey: name as NSString)
        return image
    }
}

/// A cutling's icon wherever one is drawn: a picture takes a symbol's size at the caller's font, or fills a tile
/// (`fillsTile`), and its place is held from the first frame so nothing moves when it decodes.
struct CutlingIconImage: View {
    let icon: String
    var fillsTile = false

    @State private var loaded: Loaded = .waiting

    private enum Loaded {
        case waiting
        case shown(IconPlatformImage)
        case missing
    }

    init(_ icon: String, fillsTile: Bool = false) {
        self.icon = icon
        self.fillsTile = fillsTile
    }

    var body: some View {
        switch CutlingIcon(icon) {
        case .symbol(let name):
            Image(systemName: name)
        case .picture(let name):
            picture
                .task(id: name) {
                    loaded = await PictureIcons.load(name).map(Loaded.shown) ?? .missing
                }
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var picture: some View {
        if case .missing = loaded {
            Image(systemName: CutlingIcon.pictureFallback)
        } else if fillsTile {
            content.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
        } else {
            // The square a symbol takes at this font, so a picture icon lines up with the words beside it as a symbol does.
            Image(systemName: "app.fill").hidden()
                .overlay { content.clipShape(IconSquircle()) }
        }
    }

    @ViewBuilder private var content: some View {
        switch loaded {
        case .shown(let image):
            #if canImport(UIKit)
            Image(uiImage: image).resizable().scaledToFill()
            #else
            Image(nsImage: image).resizable().scaledToFill()
            #endif
        default:
            Rectangle().fill(.quaternary)
        }
    }
}

/// An app icon's rounded square: continuous corners of 22.5 % of the side, as iOS draws app icons.
struct IconSquircle: Shape {
    func path(in rect: CGRect) -> Path {
        RoundedRectangle(cornerRadius: min(rect.width, rect.height) * 0.225, style: .continuous).path(in: rect)
    }
}
