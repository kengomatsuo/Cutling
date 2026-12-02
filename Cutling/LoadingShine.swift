//
//  LoadingShine.swift
//  Cutling
//
//  A band of light that sweeps across grey text while something loads, as Apple Intelligence shows while it works. No
//  public API draws it (iOS 27.2 SDK), so it is a gradient moving across the text and drawn only on its letters, after SwiftUI-Shimmer
//  (github.com/markiv/SwiftUI-Shimmer, MIT, Shimmer.swift), mirrored for right-to-left. With Reduce Motion on it is the
//  system's own pending pulse instead (`invalidatableContent` under the `invalidated` redaction).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI

private struct LoadingShine: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var direction
    @State private var swept = false

    func body(content: Content) -> some View {
        if reduceMotion {
            content.invalidatableContent().redacted(reason: .invalidated)
        } else {
            // The text keeps its own colour (secondary grey reads 4.3:1 on white); a band of light passes over its letters only.
            content
                .overlay {
                    LinearGradient(colors: [.clear, .white.opacity(0.85), .clear], startPoint: start, endPoint: end)
                        .mask(content)
                        .allowsHitTesting(false)
                }
                .animation(.linear(duration: 1.5).delay(0.25).repeatForever(autoreverses: false), value: swept)
                .onAppear { DispatchQueue.main.async { swept = true } }
        }
    }

    private var start: UnitPoint {
        direction == .rightToLeft ? (swept ? UnitPoint(x: 0, y: 1) : UnitPoint(x: 1.3, y: -0.3))
                                  : (swept ? UnitPoint(x: 1, y: 1) : UnitPoint(x: -0.3, y: -0.3))
    }

    private var end: UnitPoint {
        direction == .rightToLeft ? (swept ? UnitPoint(x: -0.3, y: 1.3) : UnitPoint(x: 1, y: 0))
                                  : (swept ? UnitPoint(x: 1.3, y: 1.3) : UnitPoint(x: 0, y: 0))
    }
}

extension View {
    /// Sweeps a band of light across this view while `active`, as Apple Intelligence's text does while it works.
    @ViewBuilder func loadingShine(_ active: Bool = true) -> some View {
        if active { modifier(LoadingShine()) } else { self }
    }
}

#if DEBUG
#Preview("Loading shine") {
    Text("Finding keywords…")
        .font(.title3.weight(.semibold))
        .foregroundStyle(.secondary)
        .loadingShine()
        .padding(24)
}
#endif
