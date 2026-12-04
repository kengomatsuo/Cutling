//
//  GlobeDemo.swift
//  Cutling
//
//  Switch to Cutling's picture (REL-65c): a corner of a keyboard with the globe key held, the list of keyboards opening, a
//  touch mark sliding to Cutling and the keys changing to Cutling's. Drawn by the app, for every person's keyboard list
//  and letters differ: it shows bars for the other keyboards and blank keys, and the only word is the keyboard's own name.
//  It takes no touch and VoiceOver skips it (the line above it says the same). docs/plans/release-2.0/keyboard-setup.md.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

struct GlobeDemo: View {
    /// The globe is the second key of the bottom row (iPhones with a home button, iPads), not the corner.
    var globeInRow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var state: GlobeDemoState

    /// The design size, in points on an iPhone 17; the picture shrinks from it and never grows.
    static let size = CGSize(width: 326, height: 180)
    /// The keyboard's own name, as iOS lists it under the globe.
    private static let name = SettingsMiniatureContent.current().keyboardName

    init(globeInRow: Bool = false) {
        self.globeInRow = globeInRow
        _state = State(initialValue: UIAccessibility.isReduceMotionEnabled ? GlobeDemoScript.state(at: GlobeDemoScript.stillAt) : GlobeDemoState())
    }

    private var globeCenter: CGPoint { CGPoint(x: globeInRow ? 80 : 31, y: 151) }
    private var listOrigin: CGPoint { CGPoint(x: globeInRow ? 56 : 8, y: 4) }
    private var nameCenter: CGPoint { CGPoint(x: listOrigin.x + 196 - 40, y: listOrigin.y + 8 + 32 + 32 + 22) }

    var body: some View {
        picture
            .frame(width: Self.size.width, height: Self.size.height)
            .opacity(state.dissolved ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: reduceMotion) { await run() }
    }

    private var picture: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(.systemGray5))
            keys
            Image(systemName: "globe").font(.system(size: 26))
                .position(globeCenter)
            Image(systemName: "mic").font(.system(size: 22))
                .position(x: Self.size.width - 20 - 11, y: 151)
            if state.listOpen { list.transition(.scale(scale: 0.9, anchor: .bottomLeading).combined(with: .opacity)) }
            if state.markVisible {
                touchMark
                    .position(state.markOnName ? nameCenter : globeCenter)
                    .transition(.opacity)
            }
        }
        .foregroundStyle(.primary)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(.separator), lineWidth: 1))
    }

    private var keyFill: Color { colorScheme == .dark ? Color(red: 108 / 255, green: 108 / 255, blue: 112 / 255) : .white }

    /// Eight blank keys on two rows, replaced by one of Cutling's once the choice is made.
    private var keys: some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<2, id: \.self) { row in
                ForEach(0..<8, id: \.self) { column in
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(keyFill)
                        .frame(width: 32, height: 38)
                        .offset(x: 14 + CGFloat(column) * 38, y: row == 0 ? 12 : 60)
                }
            }
            .opacity(state.cutlingKeys ? 0 : 1)
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(keyFill)
                .frame(width: 150, height: 56)
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 7) {
                        Image(systemName: "hand.wave.fill").font(.system(size: 15)).foregroundStyle(Color.brandGreen)
                        bar(width: 96)
                        bar(width: 64)
                    }
                    .padding(10)
                }
                .offset(x: 14, y: 14)
                .opacity(state.cutlingKeys ? 1 : 0)
        }
    }

    /// The list of keyboards: two other keyboards as bars, then Cutling.
    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            bar(width: 118).frame(height: 32, alignment: .center).padding(.leading, 14)
            bar(width: 84).frame(height: 32, alignment: .center).padding(.leading, 14)
            Text(Self.name)
                .font(.body)
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(state.rowLit ? Color(.systemGray4).opacity(0.7) : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(8)
        .frame(width: 196, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 2)
        .offset(x: listOrigin.x, y: listOrigin.y)
    }

    private func bar(width: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color(.systemFill)).frame(width: width, height: 10)
    }

    private var touchMark: some View {
        let dark = colorScheme == .dark
        return Circle()
            .fill(dark ? Color(red: 200 / 255, green: 200 / 255, blue: 208 / 255).opacity(0.3) : Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.3))
            .overlay(Circle().strokeBorder(dark ? Color.white.opacity(0.75) : Color(red: 60 / 255, green: 60 / 255, blue: 67 / 255).opacity(0.45), lineWidth: 2))
            .frame(width: 44, height: 44)
            .scaleEffect(state.pressed ? 0.86 : 1)
    }

    // MARK: Loop

    private func run() async {
        guard !reduceMotion else {
            state = GlobeDemoScript.state(at: GlobeDemoScript.stillAt)
            return
        }
        let clock = ContinuousClock()
        while !Task.isCancelled {
            let start = clock.now
            for (at, event) in GlobeDemoScript.steps {
                do { try await clock.sleep(until: start + .seconds(at)) } catch { return }
                if event == .dissolve {
                    withAnimation(.easeOut(duration: 0.2)) { state.dissolved = true }
                    do { try await clock.sleep(until: start + .seconds(at + 0.2)) } catch { return }
                    var first = GlobeDemoState()
                    first.dissolved = true
                    var plain = Transaction(); plain.disablesAnimations = true
                    withTransaction(plain) { state = first }
                    withAnimation(.easeIn(duration: 0.2)) { state.dissolved = false }
                } else {
                    var next = GlobeDemoScript.state(at: at)
                    // The mark glides back unseen: it is moved with its fade, so its position never jumps.
                    if event == .glideBack { next.markVisible = false }
                    withAnimation(Self.animation(for: event)) { state = next }
                }
            }
            do { try await clock.sleep(until: start + .seconds(GlobeDemoScript.period)) } catch { return }
        }
    }

    private static func animation(for event: GlobeDemoEvent) -> Animation {
        switch event {
        case .markOn: .easeOut(duration: 0.2)
        case .press: .easeOut(duration: 0.1)
        case .openList: .easeOut(duration: 0.25)
        // The mark's slide eases in and out like the mock's quintic smoothstep.
        case .slideToName: .timingCurve(0.5, 0, 0.5, 1, duration: 0.6)
        case .lightRow: .easeOut(duration: 0.15)
        case .release: .easeOut(duration: 0.3)
        case .glideBack: .timingCurve(0.5, 0, 0.5, 1, duration: 0.6)
        case .dissolve: .easeOut(duration: 0.2)
        }
    }
}

/// A picture designed at one size, shrunk to fit the room it is given, keeping its shape, at its leading edge.
struct GlobeDemoFitted: View {
    var globeInRow = false
    let room: CGSize

    var body: some View {
        let scale = min(1, room.width / GlobeDemo.size.width, room.height / GlobeDemo.size.height)
        GlobeDemo(globeInRow: globeInRow)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: GlobeDemo.size.width * scale, height: GlobeDemo.size.height * scale, alignment: .topLeading)
    }
}
#endif
