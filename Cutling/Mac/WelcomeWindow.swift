//
//  WelcomeWindow.swift
//  Cutling: first-launch welcome for the macOS app, in two pages.
//
//    1. What Cutling is and how to open it: it lives in the menu bar, the person's own shortcut opens it, what it keeps.
//    2. The choices on one card: iCloud Sync, Launch at login, Accessibility access (and Automatic updates in the
//       direct-download build).
//
//  Gated by @AppStorage("hasOnboarded"). Geometry from docs/plans/mac-windows/mocks/spec.json (`wel`).
//

#if os(macOS)
import SwiftUI
import AppKit

private enum Wel {
    static let w: CGFloat = 480, h: CGFloat = 600, titleBar: CGFloat = 32, padTop: CGFloat = 54 - 32, padX: CGFloat = 44, padBottom: CGFloat = 28
    static let icon: CGFloat = 88, title: CGFloat = 27, titleTop: CGFloat = 18, lead: CGFloat = 14, leadTop: CGFloat = 6
    static let featsTop: CGFloat = 30, featGap: CGFloat = 20, featInner: CGFloat = 14, glyph: CGFloat = 28
    static let featTitle: CGFloat = 14, featBody: CGFloat = 13, featLine: CGFloat = 18
    static let cta: CGFloat = 38, ctaFont: CGFloat = 14, ctaGap: CGFloat = 10, backW: CGFloat = 96
    static let setTop: CGFloat = 26, setTitle: CGFloat = 22, setIcon: CGFloat = 56
}

struct WelcomeView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @State private var step: Int = 0
    @State private var goingForward = true
    @State private var isTrusted: Bool = PasteService.shared.isTrusted
    @State private var pollTimer: Timer?
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    #if DEBUG
    /// Screenshot runs: `-SNAPSHOT_WELCOME_STEP n` opens the window on page n.
    init() { _step = State(initialValue: min(UserDefaults.standard.integer(forKey: "SNAPSHOT_WELCOME_STEP"), 1)) }
    #endif

    private var transition: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .move(edge: goingForward ? .trailing : .leading),
            removal: .move(edge: goingForward ? .leading : .trailing)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if step == 0 {
                    WelcomePageOne().transition(transition)
                } else {
                    WelcomePageTwo(isTrusted: isTrusted).transition(transition)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            HStack(spacing: Wel.ctaGap) {
                if step == 1 {
                    Button { go(to: 0) } label: { Text("Back").frame(width: Wel.backW) }
                        .buttonStyle(WelcomeButtonStyle(prominent: false))
                        .keyboardShortcut(.leftArrow, modifiers: [])
                }
                Button { step == 0 ? go(to: 1) : finish() } label: {
                    Text(step == 0 ? "Continue" : "Get Started").frame(maxWidth: .infinity)
                }
                .buttonStyle(WelcomeButtonStyle(prominent: true))
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, Wel.padX)
            .padding(.bottom, Wel.padBottom)
        }
        // The window is 480 by 600 with its hidden title bar's 32 pt, which the layout treats as a safe area.
        .frame(width: Wel.w, height: Wel.h - Wel.titleBar)
        .macGlassWindow()
        .onAppear {
            isTrusted = PasteService.shared.isTrusted
            pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { _ in
                Task { @MainActor in isTrusted = PasteService.shared.isTrusted }
            }
        }
        .onDisappear { pollTimer?.invalidate(); pollTimer = nil }
    }

    private func go(to page: Int) {
        goingForward = page > step
        withAnimation(reduceMotion ? .easeInOut(duration: 0.12) : .spring(response: 0.26, dampingFraction: 0.88)) { step = page }
    }

    private func finish() {
        hasOnboarded = true
        dismissWindow(id: WelcomeWindow.id)
        // Hand off to the menu-bar hint so the person immediately sees where Cutling actually lives.
        MenuBarHintController.shared.showIfNeeded()
    }
}

enum WelcomeWindow {
    static let id = "onboarding"
}

private struct WelcomeButtonStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Wel.ctaFont, weight: prominent ? .semibold : .medium))
            .foregroundStyle(prominent ? MacPickerStyle.Palette.onAccent : MacPickerStyle.Palette.label)
            .frame(height: Wel.cta)
            .background(prominent ? MacPickerStyle.Palette.accent : MacDesign.Palette.button, in: Capsule())
            .opacity(configuration.isPressed ? MacPickerStyle.pressedOpacity : 1)
            .contentShape(Capsule())
    }
}

/// The app icon at the running app's own artwork, so Debug and Release both draw the right one.
private struct AppIconView: View {
    let size: CGFloat

    var body: some View {
        if let icon = NSImage(named: NSImage.applicationIconName) {
            Image(nsImage: icon).resizable().interpolation(.high).frame(width: size, height: size)
        }
    }
}

// MARK: Page one

private struct WelcomePageOne: View {
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.colorScheme) private var scheme
    private var keys: [String] { GlobalHotkey.shared.combo.keys }

    var body: some View {
        VStack(spacing: 0) {
            AppIconView(size: Wel.icon)
                .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.92)
                .opacity(appeared ? 1 : 0)
                .padding(.top, Wel.padTop)
            Text("Welcome to Cutling")
                .font(.system(size: Wel.title, weight: .bold))
                .tracking(-0.3)
                .padding(.top, Wel.titleTop)
            Text("Your clipboard, organised.")
                .font(.system(size: Wel.lead))
                .foregroundStyle(MacPickerStyle.Palette.secondary)
                .padding(.top, Wel.leadTop)

            VStack(alignment: .leading, spacing: Wel.featGap) {
                feature(glyph: Image("cutling.fill").symbolRenderingMode(.hierarchical)) {
                    Text("It lives in your menu bar")
                } body: {
                    Text("The Cutling icon at the top of your screen opens Cutling any time. Click it to see your saved cutlings and recent clipboard history.")
                }
                feature(glyph: Image(systemName: "command")) {
                    Text("Press \(keysText) from any app")
                } body: {
                    Text("Cutling opens beside the pointer. Pick a cutling and it is ready to paste.")
                }
                feature(glyph: Image(systemName: "tray.and.arrow.down.fill")) {
                    Text("Save what you reuse")
                } body: {
                    Text("Save the snippets, images, and links you reuse. Capture everything you copy. Paste anywhere with one shortcut.")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Wel.padX)
            .padding(.top, Wel.featsTop)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 6)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .onAppear { withAnimation(.easeOut(duration: 0.32)) { appeared = true } }
    }

    /// The shortcut as text for the row's name; the keycaps are drawn over it so the sentence keeps its grammar.
    private var keysText: Text { macKeycapsText(keys, scheme: scheme) }

    private func feature<T: View, B: View>(glyph: Image, @ViewBuilder title: () -> T, @ViewBuilder body: () -> B) -> some View {
        HStack(alignment: .top, spacing: Wel.featInner) {
            glyph.font(.system(size: 22, weight: .regular))
                .foregroundStyle(MacDesign.Palette.accentIcon)
                .frame(width: Wel.glyph, height: Wel.glyph)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                title().font(.system(size: Wel.featTitle, weight: .semibold)).frame(minHeight: Wel.featLine, alignment: .leading)
                body().font(.system(size: Wel.featBody)).foregroundStyle(MacPickerStyle.Palette.secondary)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: Page two

private struct WelcomePageTwo: View {
    let isTrusted: Bool
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @State private var launchAtLogin: Bool = LaunchAtLoginService.shared.isEnabled
    #if canImport(Sparkle)
    @State private var autoUpdate: Bool = UpdaterController.shared.automaticallyChecksForUpdates
    #endif

    private var granted: Bool { pasteDirectly && isTrusted }

    var body: some View {
        VStack(spacing: 0) {
            AppIconView(size: Wel.setIcon).padding(.top, Wel.padTop)
            Text(granted ? "You're all set" : "Almost there")
                .font(.system(size: Wel.setTitle, weight: .bold))
                .contentTransition(.opacity)
                .padding(.top, 12)
            Text("A few quick settings so Cutling can work the way you'd expect. You can change any of these later in Settings.")
                .font(.system(size: Wel.lead))
                .foregroundStyle(MacPickerStyle.Palette.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, Wel.padX)
                .padding(.top, 6)

            ScrollView {
                SettingsCard {
                    SettingsRow(tile: ("icloud.fill", Color(nsColor: .systemBlue)), title: "Enable iCloud Sync",
                                desc: Text("Turn on iCloud Sync to keep your cutlings up to date on every device signed in to your Apple Account.")) {
                        Toggle("", isOn: $iCloudSyncEnabled).labelsHidden().toggleStyle(.switch)
                    }
                    .onChange(of: iCloudSyncEnabled) { _, enabled in
                        // Start or stop the sync engine live: this window lives outside the main scene tree.
                        if enabled { CutlingStore.shared.startCloudSyncIfNeeded() } else { CutlingStore.shared.stopCloudSync() }
                    }
                    SettingsRow(tile: ("power", Color.brandGreen), title: "Launch at login",
                                desc: Text("Open Cutling automatically when you sign in.")) {
                        Toggle("", isOn: $launchAtLogin).labelsHidden().toggleStyle(.switch)
                    }
                    .onChange(of: launchAtLogin) { _, newValue in
                        _ = LaunchAtLoginService.shared.setEnabled(newValue)
                        // Read the live status back: SMAppService can refuse, and the switch should tell the truth.
                        launchAtLogin = LaunchAtLoginService.shared.isEnabled
                    }
                    SettingsRow(tile: (granted ? "checkmark" : "hand.raised.fill", Color.brandGreen), title: "Accessibility access",
                                desc: granted ? Text("Granted. Cutling can paste directly into other apps.")
                                              : Text("Lets Cutling paste a cutling straight into the app you were using.")) {
                        if granted {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(MacDesign.Palette.ok)
                        } else {
                            Button("Grant") {
                                pasteDirectly = true
                                PasteService.shared.requestTrustIfNeeded()
                                PasteService.shared.openAccessibilitySettings()
                            }
                            .buttonStyle(MacCapsuleButtonStyle(prominent: true))
                        }
                    }
                    // Direct-download build only: the choice here replaces Sparkle's own second-launch prompt.
                    #if canImport(Sparkle)
                    SettingsRow(tile: ("arrow.down.circle.fill", Color(nsColor: .systemTeal)), title: "Automatic updates",
                                desc: Text("Let Cutling check for and install new versions on its own.")) {
                        Toggle("", isOn: $autoUpdate).labelsHidden().toggleStyle(.switch)
                    }
                    .onChange(of: autoUpdate) { _, newValue in UpdaterController.shared.automaticallyChecksForUpdates = newValue }
                    #endif
                }
                .padding(.horizontal, Wel.padX)
                .padding(.top, Wel.setTop)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .animation(.snappy, value: granted)
        .onAppear { launchAtLogin = LaunchAtLoginService.shared.isEnabled }
    }
}
#endif
