//
//  MainContentView+Cards.swift
//  Cutling
//
//  What the cards of the main grid do: copy, share, pin, duplicate, edit, show info, delete. The grid's collection view
//  (CutlingGrid.swift) calls these from a tap and from the card's menu.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI
import UIKit

/// A cutling with blanks asks for them before it is copied; `plainOnly` copies without formatting.
struct FillRequest: Identifiable {
    let item: Cutling
    let plainOnly: Bool
    var id: UUID { item.id }
}

/// The card the editor zooms out of, and where it sat in the grid when the editor opened.
struct ZoomSource {
    let id: UUID
    let frame: CGRect
}

extension MainContentView {
    var cardActions: GridCardActions {
        GridCardActions(
            tap: copyCard,
            copy: copyCard,
            share: shareCard,
            togglePin: { store.setPinned(!$0.isPinned, for: [$0.id]) },
            copyPlain: copyCardAsPlainText,
            edit: { item, frame in
                zoomSource = ZoomSource(id: item.id, frame: frame)
                selectedItem = item
            },
            duplicate: duplicateCard,
            info: { infoItem = $0 },
            delete: { item in withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) { store.delete(item) } }
        )
    }

    private func copyCard(_ item: Cutling) {
        switch item.kind {
        case .text:
            guard item.fillInFields.isEmpty else {
                fillRequest = FillRequest(item: item, plainOnly: false)
                return
            }
            CutlingPasteboard.copyFilled(item)
        case .image:
            if let filename = item.imageFilename,
               let data = store.loadImageData(named: filename),
               let image = UIImage(data: data) {
                UIPasteboard.general.image = image
            }
        }
        didCopy(item)
    }

    private func copyCardAsPlainText(_ item: Cutling) {
        if item.fillInFields.isEmpty {
            CutlingPasteboard.copyFilled(item, plainOnly: true)
        } else {
            fillRequest = FillRequest(item: item, plainOnly: true)
        }
    }

    /// The fill-in sheet's Copy: the values are in, the cutling goes to the pasteboard.
    func copyFilled(_ request: FillRequest, values: [String: String]) {
        fillRequest = nil
        CutlingPasteboard.copyFilled(request.item, values: values, plainOnly: request.plainOnly)
        didCopy(request.item)
    }

    private func didCopy(_ item: Cutling) {
        copiedID = item.id
        unsafe UIAccessibility.post(notification: .announcement, argument: String(localized: "Copied"))
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if copiedID == item.id { copiedID = nil }
        }
    }

    /// Duplicate at the free limit asks to unlock with the copy waiting; the original stays as it is until then.
    private func duplicateCard(_ item: Cutling) {
        guard store.needsUnlock else { store.duplicate(item); return }
        let cutlings = store
        unlockWaiting = UnlockWaiting(icon: item.icon, onUnlocked: { cutlings.duplicate(item) })
    }

    private func shareCard(_ item: Cutling) {
        switch item.kind {
        case .text:
            let trimmed = item.plainValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let url = URL(string: trimmed),
               let scheme = url.scheme,
               ["http", "https", "ftp"].contains(scheme.lowercased()) {
                Task { @MainActor in
                    let metadata = await CutlingActivityItemSource.fetchLinkMetadata(for: url)
                    hostWindow.presentShareSheet(items: [CutlingActivityItemSource(cutling: item, linkMetadata: metadata)])
                }
            } else {
                hostWindow.presentShareSheet(items: [CutlingActivityItemSource(cutling: item)])
            }
        case .image:
            guard let filename = item.imageFilename,
                  let data = store.loadImageData(named: filename) else { return }
            hostWindow.presentShareSheet(items: [CutlingActivityItemSource(cutling: item, imageData: data)])
        }
    }
}
#endif
