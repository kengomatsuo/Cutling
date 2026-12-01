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
    /// The card as it looked, so the zoom morphs out of the card itself and back into it.
    let picture: UIImage?
}

extension MainContentView {
    var cardActions: GridCardActions {
        GridCardActions(
            tap: copyCard,
            copy: copyCard,
            share: shareCard,
            togglePin: { store.setPinned(!$0.isPinned, for: [$0.id]) },
            copyPlain: copyCardAsPlainText,
            edit: { item, frame, picture in
                // The source joins the view tree first and the editor opens on the next turn of the run loop: set in
                // one update, the push started before the source existed and fell back to a plain slide.
                zoomSource = ZoomSource(id: item.id, frame: frame, picture: picture)
                DispatchQueue.main.async { selectedItem = item }
            },
            zoomPicture: { id, frame, picture in
                if zoomSource?.id == id { zoomSource = ZoomSource(id: id, frame: frame, picture: picture) }
            },
            editInNewWindow: { openWindow(id: "editCutling", value: $0.id) },
            duplicate: duplicateCard,
            rename: { item in renameDraft = item.name; renameItem = item },
            chooseIcon: { iconItem = $0 },
            info: { infoItem = $0 },
            delete: { item in withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) { store.delete(item) } }
        )
    }

    /// The card menu's Choose Icon sheet and Rename alert, carried by an empty view so the screen's own chain of
    /// modifiers stays small enough for the type checker.
    var cardMenuPresenters: some View {
        Color.clear
            .sheet(item: $iconItem) { item in
                IconPickerView(selectedIcon: cardBinding(item, \.icon), color: Binding(
                    get: { store.cutlings.first { $0.id == item.id }?.tintColor ?? item.tintColor },
                    set: { color in updateCard(item) { $0.color = Cutling.hexString(from: color) } }))
            }
            .alert("Rename", isPresented: Binding(get: { renameItem != nil }, set: { if !$0 { renameItem = nil } })) {
                TextField("Name", text: $renameDraft)
                Button("Cancel", role: .cancel) { renameItem = nil }
                Button("Done") {
                    let name = renameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let item = renameItem, !name.isEmpty { updateCard(item) { $0.name = name } }
                    renameItem = nil
                }
            }
    }

    /// Changes a card in the store as it stands now, not as the menu saw it.
    func updateCard(_ item: Cutling, _ change: (inout Cutling) -> Void) {
        guard var current = store.cutlings.first(where: { $0.id == item.id }) else { return }
        change(&current)
        store.update(current)
    }

    /// A binding to one of a card's values in the store, for a sheet that edits it in place.
    func cardBinding<Value>(_ item: Cutling, _ key: WritableKeyPath<Cutling, Value>) -> Binding<Value> {
        Binding(get: { (store.cutlings.first { $0.id == item.id } ?? item)[keyPath: key] },
                set: { value in updateCard(item) { $0[keyPath: key] = value } })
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
