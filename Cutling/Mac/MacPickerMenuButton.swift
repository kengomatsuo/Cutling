//
//  MacPickerMenuButton.swift
//  Cutling: the picker's round New and More buttons.
//

#if os(macOS)
import SwiftUI
import AppKit

private typealias Style = MacPickerStyle

/// One line of a round button's menu: an action with its shortcut shown, a greyed note, or a separator.
struct MacPickerMenuItem {
    enum Kind { case action(() -> Void), note, separator }
    var title = ""
    var key = ""
    var modifiers: NSEvent.ModifierFlags = []
    var enabled = true
    var kind: Kind

    static func action(_ title: String, key: String = "", modifiers: NSEvent.ModifierFlags = [], enabled: Bool = true,
                       _ run: @escaping () -> Void) -> Self {
        Self(title: title, key: key, modifiers: modifiers, enabled: enabled, kind: .action(run))
    }
    static func note(_ title: String) -> Self { Self(title: title, enabled: false, kind: .note) }
    static let separator = Self(kind: .separator)
}

/// A round button that opens the system menu (`NSMenu`). It is a `Button`, not a SwiftUI `Menu`, because a `Menu` takes the
/// mouse-down for its own tracking and the label's interactive glass never sees the press (measured: +1.5% brightness under a
/// `Menu`, the full glow and swell under a `Button`). The items are built at the click, so a disabled state is current.
/// The shortcuts shown are labels: the picker's key monitor (`MacPickerModel`) handles the keys themselves.
struct MacPickerMenuButton: View {
    let symbol: String
    let items: () -> [MacPickerMenuItem]
    @State private var anchor = MenuAnchor()

    var body: some View {
        Button { anchor.popUp(items()) } label: {
            Image(systemName: symbol)
                .font(.system(size: Style.Circle.icon, weight: .medium))
                .frame(width: Style.Circle.size, height: Style.Circle.size)
                .modifier(RoundSurface())
                // Glass takes no clicks: without the shape only the glyph's own pixels press the button.
                .contentShape(Circle())
                .background(MenuAnchorView(anchor: anchor))
        }
        .buttonStyle(.plain)
        .fixedSize()
    }
}

/// The circle's surface: interactive Liquid Glass on macOS 26 and later, a tinted disc below.
private struct RoundSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: .circle)
        } else {
            content
                .foregroundStyle(Style.Palette.label)
                .background(Style.Palette.control, in: Circle())
        }
    }
}

/// Holds the AppKit view the menu hangs from, which `MenuAnchorView` puts behind the circle.
@MainActor
private final class MenuAnchor {
    weak var view: NSView?

    func popUp(_ items: [MacPickerMenuItem]) {
        guard let view else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false
        for item in items { menu.addItem(ClosureMenuItem.make(item)) }
        // A pull-down's place: under the button, its leading edge on the button's.
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: -6), in: view)
    }
}

private struct MenuAnchorView: NSViewRepresentable {
    let anchor: MenuAnchor

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        anchor.view = view
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) { anchor.view = nsView }
}

private final class ClosureMenuItem: NSMenuItem {
    private var run: (() -> Void)?

    static func make(_ item: MacPickerMenuItem) -> NSMenuItem {
        switch item.kind {
        case .separator: return .separator()
        case .note, .action:
            let menuItem = ClosureMenuItem(title: item.title, action: #selector(fire), keyEquivalent: item.key)
            menuItem.keyEquivalentModifierMask = item.modifiers
            menuItem.isEnabled = item.enabled
            if case .action(let run) = item.kind { menuItem.run = run; menuItem.target = menuItem }
            return menuItem
        }
    }

    @objc private func fire() { run?() }
}
#endif
