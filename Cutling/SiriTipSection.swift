//
//  SiriTipSection.swift
//  Cutling
//
//  REL-66: Apple's SiriTipView with its caption under it, as one Form section. iOS decides whether the tip draws:
//  SiriTipView is an empty view when its intent is no registered App Shortcut (Apple's docs for SiriTipView), and iOS 27
//  logs "Siri language unavailable, hiding tip" (com.apple.appintents, category View) when no Siri language is set up.
//  The view has no callback for either, so the section measures the height iOS gave the tip and shows the caption, and
//  counts the tip as shown, only when that height is more than zero. A caption never sits under nothing.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI
import AppIntents

/// The height iOS gave the tip: 0 when it drew nothing.
private struct SiriTipHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// A Form section holding a tip and, as its footer, the caption, which only shows while the tip has height.
struct SiriTipSection<Tip: View>: View {
    let caption: LocalizedStringKey
    /// The tip's accessibility identifier; the caption's is this plus "Caption".
    let identifier: String
    /// Called once each time the tip goes from drawing nothing to drawing something.
    var onDrawn: () -> Void = {}
    @ViewBuilder let tip: () -> Tip

    @State private var drawn = false

    /// Whether iOS drew the tip, from the height it was given.
    static func isDrawn(height: CGFloat) -> Bool { height > 0 }

    var body: some View {
        Section {
            tip()
                .background(GeometryReader { Color.clear.preference(key: SiriTipHeightKey.self, value: $0.size.height) })
                .onPreferenceChange(SiriTipHeightKey.self) { height in
                    let nowDrawn = Self.isDrawn(height: height)
                    guard nowDrawn != drawn else { return }
                    withAnimation(.smooth) { drawn = nowDrawn }
                    if nowDrawn { onDrawn() }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .accessibilityIdentifier(identifier)
        } footer: {
            if drawn {
                Text(caption).accessibilityIdentifier(identifier + "Caption")
            }
        }
    }
}

/// Apple's tip for an intent, closed by its own button into `dismissed`.
///
/// DEBUG only: the launch argument `-SIRI_TIP_STANDIN YES` swaps in a plain view of a tip's height, so a test can prove
/// what Cutling does around a tip that iOS draws. The simulators' iOS never draws one (iOS 17.2 registers no App
/// Shortcut for the build; iOS 27.2 has no Siri language), so only a device shows Apple's own drawing.
struct DismissibleSiriTip<Intent: AppIntent>: View {
    let intent: Intent
    @Binding var dismissed: Bool

    var body: some View {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "SIRI_TIP_STANDIN") {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.accentColor.opacity(0.15))
                .frame(height: 76)
                .overlay(Text("Siri tip stand-in").foregroundStyle(.secondary))
        } else {
            real
        }
        #else
        real
        #endif
    }

    private var real: some View {
        SiriTipView(intent: intent, isVisible: Binding(
            get: { !dismissed },
            set: { if !$0 { dismissed = true } }
        ))
    }
}
#endif

#if os(iOS) && DEBUG
#Preview("iOS draws nothing: no caption, no gap") {
    Form {
        Section("Text") { Text("Code 4815, then push twice") }
        SiriTipSection(caption: "Or swipe down on the Home Screen and type Cutling.", identifier: "saveSiriTip") { EmptyView() }
        Section("Keywords") { Text("Add Keyword") }
    }
}

#Preview("iOS draws the tip: caption under it") {
    Form {
        Section("Text") { Text("Code 4815, then push twice") }
        SiriTipSection(caption: "Or swipe down on the Home Screen and type Cutling.", identifier: "saveSiriTip") {
            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.accentColor.opacity(0.15)).frame(height: 76)
        }
        Section("Keywords") { Text("Add Keyword") }
    }
}
#endif
