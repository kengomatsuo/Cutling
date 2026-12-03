//
//  NewCutlingSheet.swift
//  Cutling
//
//  What the new-cutling sheet does around either editor (TextDetailView, ImageDetailView) on iPhone and iPad, built once:
//  the X (and Esc) asks before it throws away what the sheet holds, as Reminders and Calendar ask with Discard Changes;
//  a swipe down asks too on iOS 27 (SwiftUI's dismissalConfirmationDialog) and is held on earlier systems; ⌘S and
//  ⌘Return save, as the check does; and a sheet left in the background keeps its draft, which opens again on the next
//  launch if iOS ends Cutling meanwhile.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

/// The X of the new-cutling sheet. With nothing typed it closes at once; otherwise it asks Discard Changes or Keep
/// Editing, anchored to itself so the iPad shows the choice as a popover from the X. Esc presses it.
struct NewCutlingCloseButton: View {
    /// Whether closing would throw something away.
    let holdsInput: Bool
    /// Runs first; returning true means it handled the tap (the walkthrough asks whether to leave).
    var intercept: (() -> Bool)?
    let close: () -> Void
    @State private var asking = false

    var body: some View {
        Button {
            if intercept?() == true { return }
            if holdsInput { asking = true } else { close() }
        } label: {
            if #available(iOS 26, *) {
                Image(systemName: "xmark")
            } else {
                Text("Cancel")
            }
        }
        .keyboardShortcut(.cancelAction)
        .confirmationDialog(Text("Discard Changes"), isPresented: $asking, titleVisibility: .hidden) {
            Button("Discard Changes", role: .destructive, action: close)
                .accessibilityIdentifier("discardChanges")
            Button("Keep Editing", role: .cancel) {}
        }
    }
}

/// The sheet-wide half: the swipe guard, the save keys and the kept draft.
private struct NewCutlingSheetGuard: ViewModifier {
    let holdsInput: Bool
    /// Something else holds the sheet still (the walkthrough, the Text page): no swipe at all.
    let holdsStill: Bool
    let canSave: Bool
    let save: () -> Void
    let draft: () -> NewCutlingDraft
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        guarded(content)
            // ⌘S as every editor saves, ⌘Return as Mail sends; both show in the list a held ⌘ brings up.
            .background {
                Group {
                    Button("Save", action: save).keyboardShortcut("s", modifiers: .command)
                    Button("Save", action: save).keyboardShortcut(.return, modifiers: .command)
                }
                .opacity(0).frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(true)
                .disabled(!canSave)
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .background where holdsInput: UnsentNewCutling.keep(draft())
                case .active: UnsentNewCutling.clear()
                default: break
                }
            }
            // Saved or discarded: nothing waits for the next launch.
            .onDisappear { UnsentNewCutling.clear() }
    }

    @ViewBuilder private func guarded(_ content: Content) -> some View {
        if #available(iOS 27, *) {
            content
                .interactiveDismissDisabled(holdsStill)
                .dismissalConfirmationDialog(Text("Discard Changes"), shouldPresent: holdsInput && !holdsStill) {
                    Button("Discard Changes", role: .destructive) {}
                        .accessibilityIdentifier("discardChanges")
                    Button("Keep Editing", role: .cancel) {}
                }
        } else {
            // No way to ask on a swipe before iOS 27: the sheet holds, and the X asks.
            content.interactiveDismissDisabled(holdsStill || holdsInput)
        }
    }
}

extension View {
    /// The new-cutling sheet's guard: apply inside its NavigationStack, around the form.
    func newCutlingSheetGuard(holdsInput: Bool, holdsStill: Bool = false, canSave: Bool,
                              save: @escaping () -> Void, draft: @escaping () -> NewCutlingDraft) -> some View {
        modifier(NewCutlingSheetGuard(holdsInput: holdsInput, holdsStill: holdsStill, canSave: canSave, save: save, draft: draft))
    }
}

/// A new cutling that was open when Cutling went to the background, kept until the sheet comes back or closes, so a
/// draft iOS ends with the app opens again on the next launch. The text and settings sit in UserDefaults, a picture
/// in Caches beside them.
enum UnsentNewCutling {
    private static let key = "unsentNewCutling"

    private struct Stored: Codable {
        var kind: String
        var name: String
        var text: String
        var icon: String?
        var color: String?
        var inputTypeTriggers: [String]?
        var expiresAt: Date?
        var format: TextFormat?
    }

    private static var imageURL: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("UnsentNewCutling")
    }

    static func keep(_ draft: NewCutlingDraft) {
        // A card number, key or seed phrase is never written outside the store: such a draft is not kept.
        guard SensitiveContentType.detect(in: RichText.plainText(draft.text)).isEmpty else { clear(); return }
        let stored = Stored(kind: draft.kind.rawValue, name: draft.name, text: draft.text, icon: draft.icon, color: draft.color,
                            inputTypeTriggers: draft.inputTypeTriggers, expiresAt: draft.expiresAt, format: draft.format)
        guard let data = try? JSONEncoder().encode(stored) else { return }
        if let imageURL {
            // Readable only while the device is unlocked, as the person's own photos are.
            if let image = draft.imageData { try? image.write(to: imageURL, options: [.atomic, .completeFileProtection]) }
            else { try? FileManager.default.removeItem(at: imageURL) }
        }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func clear() {
        guard UserDefaults.standard.object(forKey: key) != nil else { return }
        UserDefaults.standard.removeObject(forKey: key)
        if let imageURL { try? FileManager.default.removeItem(at: imageURL) }
    }

    /// The kept draft, removed as it is read.
    static func take() -> NewCutlingDraft? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let stored = try? JSONDecoder().decode(Stored.self, from: data),
              let kind = CutlingKind(rawValue: stored.kind) else { clear(); return nil }
        let image = imageURL.flatMap { try? Data(contentsOf: $0) }
        clear()
        if kind == .image, image == nil, stored.name.isEmpty { return nil }
        return NewCutlingDraft(kind: kind, name: stored.name, text: stored.text, imageData: image, icon: stored.icon,
                               color: stored.color, inputTypeTriggers: stored.inputTypeTriggers, expiresAt: stored.expiresAt,
                               format: stored.format)
    }
}
#endif
