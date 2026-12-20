//
//  GridColumns.swift
//  Cutling
//
//  How many cards fit in a row of the main grid and how wide each is: the maths SwiftUI's adaptive grid column did
//  before the grid became a collection view, so the cards keep their size on every phone and iPad. Pure, so
//  Tests/GridColumns checks it without a simulator.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import CoreGraphics

enum GridColumns {
    /// The columns of a row `width` points wide whose cards are at least `minimum` wide with `spacing` between them (at least one).
    static func count(width: CGFloat, minimum: CGFloat, spacing: CGFloat) -> Int {
        max(1, Int(((width + spacing) / (minimum + spacing)).rounded(.down)))
    }

    /// One card's width when `count` of them share a row `width` points wide, never wider than `maximum`. In whole pixels, rounded down:
    /// UIKit rounds a part pixel up, and the row's last card then no longer fits and wraps (half-open iPhone Duo: one column, half empty).
    static func itemWidth(width: CGFloat, count: Int, maximum: CGFloat, spacing: CGFloat, scale: CGFloat) -> CGFloat {
        min(maximum, ((width - spacing * CGFloat(count - 1)) / CGFloat(count) * scale).rounded(.down) / scale)
    }
}
