//
//  HotkeyRecorderView.swift
//  Cutling: the field that records the global hotkey, and the Reset button before it.
//
//  A click on the field starts recording: an NSEvent local monitor takes the next key-down chord that has ⌘, ⌥ or ⌃
//  and saves it to GlobalHotkey. Esc or the x cancels. A chord another app owns leaves the old one and says so for four seconds.
//

#if os(macOS)
import SwiftUI
import AppKit
import Carbon.HIToolbox

/// The row's state, shared by the field and the sentence under the row's name.
@MainActor @Observable
final class HotkeyRecorderModel {
    var combo: HotkeyCombo = GlobalHotkey.shared.combo
    var isRecording = false
    /// The shortcut another app refused, for four seconds.
    var refusedKept: HotkeyCombo?
    private var monitor: Any?
    private var refusedTask: Task<Void, Never>?

    init() {
        #if DEBUG
        // `-SNAPSHOT_SHORTCUT_REFUSED`: the refused row, held, for a capture.
        if CutlingStore.isMacSnapshotMode, ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_SHORTCUT_REFUSED") { refusedKept = combo }
        // `-SNAPSHOT_SHORTCUT_CUSTOM`: ⌃⌥Space shown in the field (not registered).
        if CutlingStore.isMacSnapshotMode, ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_SHORTCUT_CUSTOM") {
            combo = HotkeyCombo(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey))
        }
        #endif
    }

    func start() {
        guard !isRecording else { return }
        isRecording = true
        refusedKept = nil
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == kVK_Escape {
                self.stop()
                return nil
            }
            let mods = HotkeyCombo.carbonModifiers(from: event.modifierFlags)
            // Require at least one non-shift modifier so simple keystrokes don't become global hotkeys.
            let nonShift = mods & (UInt32(cmdKey) | UInt32(optionKey) | UInt32(controlKey))
            guard nonShift != 0 else { return nil }
            let new = HotkeyCombo(keyCode: UInt32(event.keyCode), modifiers: mods)
            if GlobalHotkey.shared.set(new) {
                self.combo = new
            } else {
                // Another app already owns this chord: keep the one that works, beep, and say so.
                self.combo = GlobalHotkey.shared.combo
                NSSound.beep()
                self.refusedKept = self.combo
                self.refusedTask?.cancel()
                self.refusedTask = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled { self?.refusedKept = nil }
                }
            }
            self.stop()
            return nil
        }
    }

    func stop() {
        isRecording = false
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    func reset() {
        let d = HotkeyCombo.default
        combo = d
        GlobalHotkey.shared.set(d)
    }
}

struct HotkeyRecorderView: View {
    @Bindable var model: HotkeyRecorderModel

    var body: some View {
        HStack(spacing: 8) {
            if model.combo != .default, !model.isRecording {
                Button("Reset") { model.reset() }
            }
            field
        }
        .onDisappear { model.stop() }
    }

    private var field: some View {
        Button { model.isRecording ? model.stop() : model.start() } label: {
            HStack(spacing: 6) {
                if model.isRecording {
                    Text("Press a key combination…").font(.system(size: 13)).foregroundStyle(MacPickerStyle.Palette.secondary)
                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(MacPickerStyle.Palette.secondary)
                        .frame(width: 14, height: 14)
                } else {
                    MacKeycaps(keys: model.combo.keys)
                }
            }
            .padding(.horizontal, 8)
            .fixedSize()
            .frame(minWidth: 132, minHeight: 30)
            .background(MacDesign.Palette.keycap.opacity(0.0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .background(MacPickerStyle.Palette.control, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay {
                if model.isRecording {
                    RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(MacDesign.Palette.focus, lineWidth: 3)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show Cutling")
        .accessibilityValue(model.combo.displayString)
    }
}
#endif
