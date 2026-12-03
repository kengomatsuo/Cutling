//
//  CopyCutlingIntent.swift
//  Cutling
//
//  Silent copy: just writes the cutling's contents to the system pasteboard
//  and returns. Unlike OpenCutlingByIDIntent (which is an OpenIntent and
//  foregrounds the app), this one is used by interactive snippet view
//  buttons where we don't want the jarring app launch on every tap.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import AppIntents
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
#if os(iOS)
import UIKit
#endif
#if os(macOS)
import AppKit
#endif

struct CopyCutlingIntent: AppIntent {
    static var title: LocalizedStringResource = "Copy Cutling"
    static var description = IntentDescription("Copy a cutling's contents to the clipboard.")

    @Parameter(title: "Cutling")
    var target: CutlingAppEntity

    init() {}

    init(target: CutlingAppEntity) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try CutlingIntentCopy.copy(id: target.id)
        return .result(dialog: IntentDialog(stringLiteral: String(localized: "Copied")))
    }
}

/// What a Shortcut or Siri action could not do, said in the person's words. Thrown, not returned, so a shortcut stops at the
/// action instead of carrying on with nothing (Siri and Shortcuts show a thrown error's message only when it conforms to
/// CustomLocalizedStringResourceConvertible).
enum CutlingIntentError: Error, CustomLocalizedStringResourceConvertible {
    /// The cutling was deleted or reached its Auto-Delete date.
    case notFound
    /// An image cutling whose picture file is gone.
    case pictureMissing
    /// Text was asked of an image cutling.
    case notText
    /// The library holds no cutlings.
    case empty
    /// The library holds only image cutlings.
    case noText
    /// Update Cutling Value was handed nothing.
    case emptyValue
    /// Update Cutling Value could not write the value.
    case notKept

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notFound: "Cutling not found"
        case .pictureMissing: "The picture for this cutling is missing, so nothing was copied."
        case .notText: "That cutling is a picture, not text."
        case .empty: "No Cutlings Yet"
        case .noText: "No text cutlings yet."
        case .emptyValue: "The value is empty, so nothing was kept."
        case .notKept: "The value couldn't be kept. Try again."
        }
    }
}

/// The copy every Shortcut and Siri action makes: Copy Cutling, and Copy and Open Cutling (Spotlight, "Copy X from Cutling").
/// Text is finished as Siri types it (stamps dated, Shortcut results at their latest value, blanks as written, the clipboard
/// read in where the cutling asks); a picture is copied as its file's bytes. Throws when nothing could be copied.
enum CutlingIntentCopy {
    @MainActor
    static func copy(id: UUID) throws {
        let store = CutlingStore.shared
        store.reloadIfChangedOnDisk()
        guard let cutling = store.cutlings.first(where: { $0.id == id }), !cutling.isExpired else {
            throw CutlingIntentError.notFound
        }
        switch cutling.kind {
        case .text:
            var context = Placeholders.Context.withLatestShortcutResults(for: cutling)
            if cutling.placeholders?.usesClipboard == true { context.clipboard = currentClipboardText() ?? "" }
            CutlingPasteboard.copy(cutling.filled(context).cutling)
            FillInCounters.advance(after: cutling)
        case .image:
            guard let filename = cutling.imageFilename, let data = store.loadImageData(named: filename) else {
                throw CutlingIntentError.pictureMissing
            }
            copyImage(data)
        }
    }

    @MainActor
    private static func currentClipboardText() -> String? {
        #if os(iOS)
        UIPasteboard.general.string
        #else
        NSPasteboard.general.string(forType: .string)
        #endif
    }

    /// The picture's own type, read from its header without decoding the bitmap (the memory spike that hit the keyboard).
    @MainActor
    private static func copyImage(_ data: Data) {
        let uti: String
        if let source = CGImageSourceCreateWithData(data as CFData, nil),
           let type = CGImageSourceGetType(source) {
            uti = type as String
        } else {
            uti = UTType.png.identifier
        }

        #if os(iOS)
        UIPasteboard.general.setData(data, forPasteboardType: uti)
        #endif
        #if os(macOS)
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(data, forType: NSPasteboard.PasteboardType(uti))
        #endif
    }
}
