//
//  JourneyHooks.swift
//  Cutling
//
//  Debug-only hooks for the UI journeys (CutlingUITests/LibraryJourneyUITests, EditorsJourneyUITests): the cutlings their
//  launch arguments add to a seed, and the text size the running app switches to when the test posts a Darwin notification
//  (no relaunch, as a person turns Larger Text on in Settings).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if DEBUG && os(iOS)
import UIKit

extension CutlingStore {
    /// `-LIBRARY_JOURNEY`: after the promo seed's eleven, six hostile names and enough short ones that the grid scrolls on every
    /// iPad (the edge scroll needs a grid longer than the screen).
    func addLibraryJourneyCutlings() {
        let hostile = Self.stressTexts.filter { ["Mixed bidi", "ZWJ and flags", "Zalgo", "Right-to-left override"].contains($0.name)
            || $0.name.hasPrefix("A very long name") || $0.name.hasPrefix("NoSpaces") }
        for text in hostile {
            cutlings.append(Cutling(name: text.name, value: String(text.value.prefix(600)), icon: "doc.text", sortOrder: cutlings.count))
        }
        for number in 1...40 {
            cutlings.append(Cutling(name: "Snippet \(number)", value: "Short text number \(number)", icon: "doc.text", sortOrder: cutlings.count))
        }
        save()
    }

    /// `-EDITORS_JOURNEY`: after the fill-in seed, one cutling per format and a picture, for the editors' format chip, the image editor
    /// and the page's tools.
    func addEditorsJourneyCutlings() {
        cutlings += Self.formatTestCutlings
        if let photo = PictureSeed.all.first(where: { $0.0 == "Coffee" })?.1 {
            let id = UUID()
            if let filename = saveImageData(photo, for: id) {
                cutlings.append(Cutling(id: id, name: "Coffee", value: "", icon: "photo", kind: .image, imageFilename: filename, sortOrder: 0))
            }
        }
        for index in cutlings.indices { cutlings[index].sortOrder = index }
        save()
    }
}

/// The test posts `com.matsuokengo.Cutling.test.textSize.<default|accessibilityL|accessibilityXXXL>`; every window takes that size.
enum JourneyTextSize {
    private static let sizes: [(String, UIContentSizeCategory?)] = [
        ("default", nil), ("accessibilityL", .accessibilityLarge), ("accessibilityXXXL", .accessibilityExtraExtraExtraLarge),
    ]

    static func observe() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        for (suffix, _) in sizes {
            unsafe CFNotificationCenterAddObserver(center, nil, { _, _, name, _, _ in
                guard let raw = name?.rawValue as String? else { return }
                let suffix = raw.replacingOccurrences(of: "com.matsuokengo.Cutling.test.textSize.", with: "")
                DispatchQueue.main.async { JourneyTextSize.apply(suffix) }
            }, "com.matsuokengo.Cutling.test.textSize.\(suffix)" as CFString, nil, .deliverImmediately)
        }
    }

    fileprivate static func apply(_ suffix: String) {
        guard let entry = sizes.first(where: { $0.0 == suffix }) else { return }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                if let category = entry.1 { window.traitOverrides.preferredContentSizeCategory = category }
                else { window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self) }
            }
        }
    }
}
#endif
