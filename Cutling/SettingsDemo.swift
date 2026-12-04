//
//  SettingsDemo.swift
//  Cutling
//
//  Settings itself in miniature (REL-67a): a real NavigationStack (its bar and push), a real grouped List with its rows,
//  chevron and Toggle switches, laid out at Settings' own 390-point width and scaled down to the page's content width, so it
//  is what Settings > Apps > Cutling > Keyboards draws at that scale, in light and dark, on every iOS the app runs on. The
//  words are iOS's own for the person's language (SettingsWords); a touch mark taps it by itself on the loops of
//  SettingsDemoScript. It takes no touch and VoiceOver skips it. docs/plans/release-2.0/keyboard-setup.md.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

struct SettingsDemo: View {
    let mode: SettingsDemoMode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var state: SettingsDemoState
    @State private var path: [SettingsDemoPage]

    /// The width Settings lays itself out at on a phone; the picture is this wide and scaled to the page.
    private static let designWidth: CGFloat = 390
    private static let designHeight: [SettingsDemoMode: CGFloat] = [.add: 262, .fullAccess: 196]

    private static let words = SettingsWords.current

    init(mode: SettingsDemoMode) {
        self.mode = mode
        let first = UIAccessibility.isReduceMotionEnabled ? SettingsDemoScript.still(mode) : SettingsDemoScript.initial(mode)
        _state = State(initialValue: first)
        _path = State(initialValue: first.page == .keyboards ? [.keyboards] : [])
        #if DEBUG
        if !Self.words.isComplete { print("SettingsDemo: a sentence has no bold run, so a row has no label: \(Self.words)") }
        #endif
    }

    private var height: CGFloat { Self.designHeight[mode] ?? 262 }

    var body: some View {
        Color.clear
            .aspectRatio(Self.designWidth / height, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    settings
                        .frame(width: Self.designWidth, height: height)
                        .scaleEffect(geo.size.width / Self.designWidth, anchor: .topLeading)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                }
            }
            .background(Color(.systemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(.separator), lineWidth: 1))
            .environment(\.dynamicTypeSize, .large)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: reduceMotion) { await run() }
    }

    // MARK: Settings

    private var settings: some View {
        NavigationStack(path: $path) {
            appPage
                .navigationDestination(for: SettingsDemoPage.self) { _ in keyboardsPage }
        }
        .opacity(state.dissolved ? 0 : 1)
    }

    /// Settings' page for Cutling: two rows of other settings (drawn as the grey bars Settings' own words cannot be), then Keyboards.
    private var appPage: some View {
        List {
            Section {
                placeholderRow(width: 132)
                placeholderRow(width: 96)
                NavigationLink(value: SettingsDemoPage.keyboards) {
                    Label { Text(Self.words.keyboards) } icon: { settingsIcon }
                }
                .listRowBackground(state.rowPressed ? Color(.systemGray4) : Color(.secondarySystemGroupedBackground))
                .overlay(alignment: .leading) { mark(.keyboards, leadingFraction: 0.72) }
            }
        }
        .scrollDisabled(true)
        .navigationTitle(Self.appName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var keyboardsPage: some View {
        List {
            Section {
                Toggle(Self.words.appName, isOn: .constant(state.cutlingOn))
                    .overlay(alignment: .trailing) { mark(.cutlingSwitch) }
                if state.fullAccessShown {
                    Toggle(Self.words.allowFullAccess, isOn: .constant(state.fullAccessOn))
                        .overlay(alignment: .trailing) { mark(.fullAccessSwitch) }
                }
            }
        }
        .scrollDisabled(true)
        .navigationTitle(Self.words.keyboards)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The name Settings titles Cutling's page with: the app's own, in the person's language.
    private static var appName: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? words.appName
    }

    private var settingsIcon: some View {
        Image(systemName: "keyboard")
            .font(.system(size: 15))
            .foregroundStyle(.white)
            .frame(width: 29, height: 29)
            .background(Color(.systemGray), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private func placeholderRow(width: CGFloat) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color(.systemFill)).frame(width: 29, height: 29)
            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color(.systemFill)).frame(width: width, height: 10)
        }
    }

    // MARK: Touch mark

    @ViewBuilder private func mark(_ target: SettingsDemoMark, leadingFraction: CGFloat? = nil) -> some View {
        if state.mark == target {
            Group {
                if let leadingFraction {
                    GeometryReader { geo in
                        TouchMark(pressed: state.markPressed, dark: colorScheme == .dark)
                            .position(x: geo.size.width * leadingFraction, y: geo.size.height / 2)
                    }
                } else {
                    // The switch is 51 wide at the row's trailing margin of 20: its centre is 45.5 in from the edge.
                    TouchMark(pressed: state.markPressed, dark: colorScheme == .dark).padding(.trailing, 45.5 - 22)
                }
            }
            .transition(.scale(scale: 0.7).combined(with: .opacity))
        }
    }

    // MARK: Loop

    /// Plays the loop of SettingsDemoScript, or holds its still frame with Reduce Motion on.
    private func run() async {
        guard !reduceMotion else {
            apply(SettingsDemoScript.still(mode), animation: nil)
            return
        }
        let clock = ContinuousClock()
        while !Task.isCancelled {
            let start = clock.now
            for (at, event) in SettingsDemoScript.steps(mode) {
                do { try await clock.sleep(until: start + .seconds(at)) } catch { return }
                let next = SettingsDemoScript.state(mode, at: at)
                if event == .dissolve {
                    withAnimation(.easeOut(duration: 0.2)) { state.dissolved = true }
                    do { try await clock.sleep(until: start + .seconds(at + 0.2)) } catch { return }
                    var first = SettingsDemoScript.initial(mode)
                    first.dissolved = true
                    apply(first, animation: nil)
                    withAnimation(.easeIn(duration: 0.2)) { state.dissolved = false }
                } else {
                    apply(next, animation: Self.animation(for: event))
                }
            }
            do { try await clock.sleep(until: start + .seconds(SettingsDemoScript.period(mode))) } catch { return }
        }
    }

    private static func animation(for event: SettingsDemoEvent) -> Animation? {
        switch event {
        case .markOn: .easeOut(duration: 0.2)
        case .pressKeyboardsRow, .pressCutlingSwitch, .pressFullAccessSwitch, .release: .easeOut(duration: 0.1)
        case .pushKeyboards: .default
        case .growFullAccess: .easeOut(duration: 0.3)
        case .dissolve: nil
        }
    }

    private func apply(_ next: SettingsDemoState, animation: Animation?) {
        let wantedPath: [SettingsDemoPage] = next.page == .keyboards ? [.keyboards] : []
        var transaction = Transaction(animation: animation)
        transaction.disablesAnimations = animation == nil
        withTransaction(transaction) {
            state = next
            if path != wantedPath { path = wantedPath }
        }
    }
}

/// The circle that shows where a finger touches: 44 across, a 2-point ring, resting at full size and pressing to 0.86.
private struct TouchMark: View {
    let pressed: Bool
    let dark: Bool

    var body: some View {
        Circle()
            .fill(dark ? Color(red: 200 / 255, green: 200 / 255, blue: 208 / 255).opacity(0.3) : Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.3))
            .overlay(Circle().strokeBorder(dark ? Color.white.opacity(0.75) : Color(red: 60 / 255, green: 60 / 255, blue: 67 / 255).opacity(0.45), lineWidth: 2))
            .frame(width: 44, height: 44)
            .scaleEffect(pressed ? 0.86 : 1)
    }
}
extension SettingsWords {
    /// In the person's language: read from the two sentences the guide shows beside the picture.
    static let current = SettingsWords(
        keyboardsSentence: String(localized: "Tap **Keyboards** and enable **Cutling**."),
        fullAccessSentence: String(localized: "Turn on **Allow Full Access** so the keyboard can copy images to your clipboard."))
}

#Preview("Add") {
    VStack(spacing: 16) { SettingsDemo(mode: .add); SettingsDemo(mode: .fullAccess) }.padding(38)
}
#Preview("Add, dark") {
    VStack(spacing: 16) { SettingsDemo(mode: .add); SettingsDemo(mode: .fullAccess) }.padding(38).preferredColorScheme(.dark)
}
#endif
