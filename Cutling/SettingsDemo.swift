//
//  SettingsDemo.swift
//  Cutling
//
//  Settings itself in miniature (REL-67a): Cutling's page in Settings and its Keyboards page as iOS builds them
//  (SettingsMiniature.swift), laid out at the width Settings has on this device and scaled down to the page's content
//  width, so the picture is what Settings > Apps > Cutling > Keyboards draws at that scale, in light and dark, on every iOS
//  the app runs on. Its height is measured on those pages. A touch mark taps it by itself on the loops of
//  SettingsDemoScript. It takes no touch and VoiceOver skips it. docs/plans/release-2.0/keyboard-setup.md.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

struct SettingsDemo: View {
    let mode: SettingsDemoMode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var state: SettingsDemoState
    /// Read once, as the picture is made: what Settings says and shows on this device.
    @State private var content = SettingsMiniatureContent.current()

    init(mode: SettingsDemoMode) {
        self.mode = mode
        _state = State(initialValue: Self.holdsStill(UIAccessibility.isReduceMotionEnabled) ? SettingsDemoScript.still(mode) : SettingsDemoScript.initial(mode))
    }

    /// The width Settings lays itself out at on this device: the screen's, upright. An iPad's Settings is a column
    /// beside its list, so there the picture is a phone's Settings.
    static var designWidth: CGFloat {
        guard UIDevice.current.userInterfaceIdiom == .phone,
              let screen = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first?.screen else { return 402 }
        return min(screen.bounds.width, screen.bounds.height)
    }

    var body: some View {
        let width = Self.designWidth
        let height = SettingsMiniatureController.designHeight(mode: mode, width: width, content: content)
        Color.clear
            .aspectRatio(width / height, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    SettingsMiniature(mode: mode, content: content, state: state)
                        .frame(width: width, height: height)
                        .scaleEffect(geo.size.width / width, anchor: .topLeading)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                }
            }
            .background(Color(.systemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(.separator), lineWidth: 1))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: reduceMotion) { await run() }
    }

    /// Whether the picture holds its still frame: Reduce Motion, or `-SETTINGS_DEMO_STILL` for a screenshot.
    private static func holdsStill(_ reduceMotion: Bool) -> Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SETTINGS_DEMO_STILL") { return true }
        #endif
        return reduceMotion
    }

    // MARK: Loop

    /// Plays the loop of SettingsDemoScript, or holds its still frame with Reduce Motion on.
    private func run() async {
        guard !Self.holdsStill(reduceMotion) else {
            apply(SettingsDemoScript.still(mode), animated: false)
            return
        }
        let clock = ContinuousClock()
        while !Task.isCancelled {
            let start = clock.now
            for (at, event) in SettingsDemoScript.steps(mode) {
                do { try await clock.sleep(until: start + .seconds(at)) } catch { return }
                apply(SettingsDemoScript.state(mode, at: at), animated: true)
                if event == .dissolve {
                    // Unseen, back to the start; then it shows again.
                    do { try await clock.sleep(until: start + .seconds(at + 0.2)) } catch { return }
                    var first = SettingsDemoScript.initial(mode)
                    first.dissolved = true
                    apply(first, animated: false)
                    first.dissolved = false
                    apply(first, animated: true)
                }
            }
            do { try await clock.sleep(until: start + .seconds(SettingsDemoScript.period(mode))) } catch { return }
        }
    }

    private func apply(_ next: SettingsDemoState, animated: Bool) {
        var transaction = Transaction()
        transaction.disablesAnimations = !animated
        withTransaction(transaction) { state = next }
    }
}

/// Settings' two pages (SettingsMiniature.swift) at one moment of the loop.
struct SettingsMiniature: UIViewControllerRepresentable {
    let mode: SettingsDemoMode
    let content: SettingsMiniatureContent
    let state: SettingsDemoState

    func makeUIViewController(context: Context) -> SettingsMiniatureController {
        SettingsMiniatureController(mode: mode, content: content, state: state)
    }

    func updateUIViewController(_ controller: SettingsMiniatureController, context: Context) {
        controller.show(state, animated: !context.transaction.disablesAnimations)
    }
}

#if DEBUG
/// `-SETTINGS_DEMO_GALLERY`: the picture at Settings' own size, its bar where Settings' bar is, one still moment at a
/// time (a tap shows the next), so a screenshot of it lies over a screenshot of Settings point for point.
struct SettingsDemoGallery: View {
    private static let moments: [(name: String, mode: SettingsDemoMode, state: SettingsDemoState)] = [
        ("app", .add, SettingsDemoState()),
        ("keyboards-off", .add, SettingsDemoState(page: .keyboards)),
        ("keyboards-on", .add, SettingsDemoState(page: .keyboards, cutlingOn: true, fullAccessShown: true)),
        ("full-access-on", .add, SettingsDemoState(page: .keyboards, cutlingOn: true, fullAccessShown: true, fullAccessOn: true)),
        ("app-pressed", .add, SettingsDemoState(page: .app, rowPressed: true, mark: .keyboards, markPressed: true)),
        ("mark-on-switch", .fullAccess, SettingsDemoState(page: .keyboards, cutlingOn: true, fullAccessShown: true, mark: .fullAccessSwitch)),
    ]
    @State private var index: Int
    @State private var content = SettingsMiniatureContent.current()

    init(start: Int = 0, build: SettingsMiniatureBuild? = nil) {
        if let build { SettingsMiniatureBuild.forced = build }
        _index = State(initialValue: start)
    }

    var body: some View {
        let moment = Self.moments[index]
        let width = SettingsDemo.designWidth
        let add = SettingsMiniatureController.designHeight(mode: .add, width: width, content: content)
        let fullAccess = SettingsMiniatureController.designHeight(mode: .fullAccess, width: width, content: content)
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground).ignoresSafeArea()
            SettingsMiniature(mode: moment.mode, content: content, state: moment.state)
                .id(index)
                .frame(width: width, height: 420)
            Text(verbatim: "\(moment.name) · add \(Int(add)) · fullAccess \(Int(fullAccess)) · width \(Int(width))")
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .accessibilityIdentifier("settingsDemoGalleryMoment")
        }
        .contentShape(Rectangle())
        .onTapGesture { index = (index + 1) % Self.moments.count }
        .accessibilityIdentifier("settingsDemoGallery")
    }
}

#Preview("Pictures") {
    VStack(spacing: 16) { SettingsDemo(mode: .add); SettingsDemo(mode: .fullAccess) }.padding(38)
}
#Preview("Pictures, dark") {
    VStack(spacing: 16) { SettingsDemo(mode: .add); SettingsDemo(mode: .fullAccess) }.padding(38).preferredColorScheme(.dark)
}
#Preview("Gallery") { SettingsDemoGallery() }
#Preview("Gallery, keyboards") { SettingsDemoGallery(start: 2) }
#Preview("Gallery, configured") { SettingsDemoGallery(build: .configured) }
#Preview("Gallery, configured, keyboards") { SettingsDemoGallery(start: 2, build: .configured) }
#Preview("Gallery, list") { SettingsDemoGallery(build: .list) }
#Preview("Gallery, list, keyboards") { SettingsDemoGallery(start: 2, build: .list) }
#endif
#endif
