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

extension MainContentView {
    var cardActions: GridCardActions {
        GridCardActions(
            tap: copyCard,
            copy: copyCard,
            share: shareCard,
            togglePin: { store.setPinned(!$0.isPinned, for: [$0.id]) },
            copyPlain: copyCardAsPlainText,
            edit: { selectedItem = $0 },
            editInNewWindow: { openWindow(id: "editCutling", value: $0.id) },
            duplicate: duplicateCard,
            rename: { item in renameDraft = item.name; renameItem = item },
            chooseIcon: { iconItem = $0 },
            info: { infoItem = $0 },
            moveToFolder: { folderSheet = .move([$0.id]) },
            delete: { item in withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) { store.delete(item) } }
        )
    }

    var folderActions: GridFolderActions {
        GridFolderActions(
            open: { openFolderID = $0.id },
            rename: { folder in folderNameDraft = folder.name; folderPrompt = .rename(folder) },
            chooseIcon: { folderSheet = .icon($0) },
            delete: { folderPrompt = .delete($0) },
            moveInto: { cutling, folder in store.move([cutling], to: folder) },
            reorder: { store.setFolderOrder($0) }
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
        // Filling a blank here is Fill a Blank done.
        LessonProgress.shared.complete(.fill)
        didCopy(request.item)
    }

    private func didCopy(_ item: Cutling) {
        copiedID = item.id
        unsafe UIAccessibility.post(notification: .announcement, argument: String(localized: "Copied"))
        Task {
            // No longer copied (VoiceOver hears Copy again) once the card's check, which the card times itself, goes out.
            try? await Task.sleep(for: CopyTiming.copied)
            if copiedID == item.id { copiedID = nil }
        }
    }

    /// Duplicate at the free limit asks to unlock with the copy waiting; the original stays as it is until then.
    private func duplicateCard(_ item: Cutling) {
        guard store.needsUnlock else { duplicateOrSayWhy(item); return }
        unlockWaiting = UnlockWaiting(icon: item.icon, onUnlocked: { duplicateOrSayWhy(item) })
    }

    /// A copy the store refuses says why: a count or character cap ("Limit Reached"), or a picture whose file is gone.
    private func duplicateOrSayWhy(_ item: Cutling) {
        guard !store.duplicate(item) else { return }
        if let reason = store.canAdd(item).reason {
            limitAlertMessage = reason
        } else {
            dropNotice = DropNotice(title: "Couldn't Read Image",
                                    message: String(localized: "The picture for this cutling is missing, so nothing was copied."))
        }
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
