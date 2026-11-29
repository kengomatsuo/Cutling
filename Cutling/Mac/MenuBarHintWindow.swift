//
//  MenuBarHintWindow.swift
//  Cutling: a floating callout pinned just below the Cutling menu bar
//  icon on first launch, with an upward arrow pointing at it.
//
//  Why a custom panel rather than a TipKit popoverTip: SwiftUI's
//  MenuBarExtra hides its underlying NSStatusItem, so there is no
//  SwiftUI anchor view we can attach `.popoverTip(_:)` to. We locate
//  the status item's hosting NSWindow at runtime by scanning
//  NSApp.windows for the `NSStatusBarWindow` private class name — a
//  long-standing community pattern used by every menu-bar utility that
//  needs to position auxiliary UI relative to its icon, since Apple has
//  never shipped a public API for it. Falls back to the trailing-edge
//  position if the status window isn't yet attached when we look.
//

#if os(macOS)
import AppKit
import SwiftUI

@MainActor
final class MenuBarHintController {
    static let shared = MenuBarHintController()

    private var panel: NSPanel?
    private var autoDismissTask: Task<Void, Never>?
    private let appStorageKey = "hasSeenMenuBarHint"

    private init() {}

    /// Show the hint if the user has never seen it AND has never opened
    /// the menu bar popover. Idempotent: a second call while the panel is
    /// already visible is a no-op.
    ///
    /// SwiftUI does not install the MenuBarExtra's NSStatusItem
    /// synchronously, so a call right after `WelcomeView.finish()`
    /// dismisses its window will see a nil status frame even though the
    /// icon is enabled. We poll for up to ~2 seconds before concluding
    /// the icon is genuinely hidden (System Settings → Control Center,
    /// or our own toggle). Only then do we fall back to summoning the
    /// floating picker panel so the TipKit tour can still run.
    func showIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: appStorageKey) else { return }
        guard panel == nil || panel?.isVisible == false else { return }
        Task { @MainActor in
            for _ in 0..<20 {
                if let frame = validStatusItemFrame() {
                    show(statusItemFrame: frame)
                    return
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
            // Icon never materialised. Mark the hint as seen so we don't
            // retry on every launch, and route the tour through the
            // picker panel instead.
            defaults.set(true, forKey: appStorageKey)
            CutlingPickerController.shared.show()
        }
    }

    /// Dismiss the hint and mark it permanently seen, so it never shows
    /// again on this user's machine. Call from the picker view's
    /// `onAppear` so opening the menu bar dismisses the hint.
    func dismissPermanently() {
        UserDefaults.standard.set(true, forKey: appStorageKey)
        autoDismissTask?.cancel()
        autoDismissTask = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func show(statusItemFrame: NSRect) {
        let p = HintPanel()
        let beakX = Self.beakX(statusItemFrame: statusItemFrame)
        let host = NSHostingView(
            rootView: MenuBarHintView(
                keys: GlobalHotkey.shared.combo.keys,
                beakX: beakX,
                onActivate: { [weak self] in
                    Task { @MainActor [weak self] in
                        // Tap the hint → open the menu-bar popover the
                        // hint was pointing at, then retire the hint.
                        AppActivationManager.shared.openMenuBarPopover()
                        self?.dismissPermanently()
                    }
                },
                onDismiss: { [weak self] in
                    Task { @MainActor [weak self] in self?.dismissPermanently() }
                }
            )
        )
        host.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView(frame: .zero)
        container.addSubview(host)
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            host.topAnchor.constraint(equalTo: container.topAnchor),
            host.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        p.contentView = container
        let size = host.fittingSize
        p.setContentSize(size)
        positionBelowStatusItem(p, contentSize: size, statusItemFrame: statusItemFrame)
        p.orderFrontRegardless()
        panel = p

        // Auto-dismiss after 10s so a forgotten hint doesn't linger.
        autoDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            dismissPermanently()
        }
    }

    /// Frame of the NSStatusItem's hosting window in screen coordinates,
    /// if and only if the window has non-zero size and sits inside a real
    /// screen. When the user has disabled the menu-bar icon (in System
    /// Settings → Control Center, or our own toggle while the app was
    /// running), the NSStatusBarWindow may still exist with a degenerate
    /// frame; returning nil for those cases stops us from anchoring the
    /// hint to a non-existent icon.
    ///
    /// IMPORTANT: We check against `screen.frame`, not `visibleFrame`.
    /// `visibleFrame` excludes the menu bar, but the status item lives
    /// *inside* the menu bar — so they would never intersect.
    private func validStatusItemFrame() -> NSRect? {
        // The popover controller knows its status item's button window; the class-name scan is the fallback.
        if let frame = MenuBarPopoverController.shared.statusItemFrame, frame.width > 0, frame.height > 0 { return frame }
        let candidates = NSApp.windows.filter { $0.className == "NSStatusBarWindow" }
        #if DEBUG
        print("Cutling/MenuBarHint: scanning \(candidates.count) NSStatusBarWindow(s); screens=\(NSScreen.screens.map { $0.frame })")
        for w in candidates {
            print("  • frame=\(w.frame) visible=\(w.isVisible)")
        }
        #endif
        for window in candidates {
            let frame = window.frame
            guard frame.width > 0, frame.height > 0 else { continue }
            guard NSScreen.screens.contains(where: { $0.frame.intersects(frame) }) else { continue }
            return frame
        }
        return nil
    }

    /// The panel's left edge: the beak sits under the icon's middle, and the card stays 8 pt inside the screen.
    private static func panelX(statusItemFrame item: NSRect, visible: NSRect, width: CGFloat) -> CGFloat {
        let desiredX = item.midX - MenuBarHintView.arrowCenterX
        return min(max(desiredX, visible.minX + 8), visible.maxX - width - 8)
    }

    /// Where the beak's tip sits from the card's leading edge: 26 pt, or wherever the icon is when the card is held back.
    private static func beakX(statusItemFrame item: NSRect) -> CGFloat {
        let screen = NSScreen.screens.first(where: { $0.visibleFrame.intersects(item) }) ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return MenuBarHintView.arrowCenterX }
        let x = panelX(statusItemFrame: item, visible: visible, width: MenuBarHintView.width)
        return min(max(item.midX - x, 24), MenuBarHintView.width - 24)
    }

    private func positionBelowStatusItem(_ panel: NSPanel, contentSize: NSSize, statusItemFrame item: NSRect) {
        let screen = NSScreen.screens.first(where: { $0.visibleFrame.intersects(item) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        guard let visible = screen?.visibleFrame else {
            panel.center()
            return
        }
        // Align the arrow glyph (sitting at MenuBarHintView.arrowCenterX
        // from the panel's leading edge) under the icon's midX, so the
        // visual indicator actually points at the Cutling icon. Clamp
        // horizontally so the panel never spills off-screen, even if
        // that means the arrow drifts off the icon by a few pixels on
        // a status item very close to a screen edge.
        let x = Self.panelX(statusItemFrame: item, visible: visible, width: contentSize.width)
        let y = visible.maxY - contentSize.height - 8
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}

private final class HintPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 304, height: 110),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        hasShadow = true
        backgroundColor = .clear
        isOpaque = false
        ignoresMouseEvents = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// The card with a beak on its top edge: a rounded rectangle and a triangle whose tip is `beakX` from the leading edge.
private struct HintShape: Shape {
    let beakX: CGFloat
    let beak: CGFloat
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let card = CGRect(x: rect.minX, y: rect.minY + beak, width: rect.width, height: rect.height - beak)
        var path = Path(roundedRect: card, cornerRadius: radius, style: .continuous)
        path.move(to: CGPoint(x: beakX - beak, y: card.minY + 0.5))
        path.addLine(to: CGPoint(x: beakX, y: rect.minY))
        path.addLine(to: CGPoint(x: beakX + beak, y: card.minY + 0.5))
        path.closeSubpath()
        return path
    }
}

private struct MenuBarHintView: View {
    static let width: CGFloat = 304
    static let beak: CGFloat = 7
    /// Distance from the card's leading edge to the beak's tip when the card is not held at the screen's edge.
    static let arrowCenterX: CGFloat = 26

    let keys: [String]
    @Environment(\.colorScheme) private var scheme
    /// Where the beak's tip sits, from the card's leading edge.
    let beakX: CGFloat
    /// Tap on the body → open the menu-bar popover the hint pointed at.
    let onActivate: () -> Void
    /// Tap on the explicit x → dismiss the hint without opening anything.
    let onDismiss: () -> Void
    @State private var settled = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var keycaps: Text { macKeycapsText(keys, scheme: scheme) }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image("cutling.fill")
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MacPickerStyle.Palette.onTile)
                .frame(width: 26, height: 26)
                .background(Color.brandGreen, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("Cutling is up here")
                    .font(.system(size: 13, weight: .semibold))
                Text("Click the Cutling icon, or press \(keycaps) from any app to open the picker.")
                    .font(.system(size: 12))
                    .foregroundStyle(MacPickerStyle.Palette.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(MacPickerStyle.Palette.secondary)
                    .frame(width: 22, height: 22)
                    .background(MacPickerStyle.Palette.control, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .padding(.top, Self.beak)
        .frame(width: Self.width)
        .background { surface }
        .contentShape(HintShape(beakX: beakX, beak: Self.beak, radius: 18))
        .offset(y: settled || reduceMotion ? 0 : -8)
        .opacity(settled ? 1 : 0)
        .onAppear { withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) { settled = true } }
        .onTapGesture { onActivate() }
    }

    @ViewBuilder
    private var surface: some View {
        let shape = HintShape(beakX: beakX, beak: Self.beak, radius: 18)
        if #available(macOS 26.0, *) {
            Color.clear.glassEffect(.regular, in: shape)
        } else {
            shape.fill(.regularMaterial)
        }
    }
}
#endif
