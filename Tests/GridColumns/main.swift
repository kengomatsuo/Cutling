import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

// The cards' adaptive columns (minimum 160, spacing 12), as SwiftUI's LazyVGrid counted them before the grid became a collection view.
// iPhone 17/18 width classes with a 16 pt margin each side.
check(GridColumns.count(width: 358, minimum: 160, spacing: 12) == 2, "390 pt phone: two columns")
check(GridColumns.count(width: 408, minimum: 160, spacing: 12) == 2, "440 pt phone: two columns")
check(GridColumns.count(width: 1148, minimum: 160, spacing: 12) == 6, "1180 pt iPad: six columns")
check(GridColumns.count(width: 172, minimum: 160, spacing: 12) == 1, "one column just fits")
check(GridColumns.count(width: 343, minimum: 160, spacing: 12) == 2, "343 pt fits two cards of 160 and the gap")
check(GridColumns.count(width: 100, minimum: 160, spacing: 12) == 1, "narrower than a card: still one")
check(GridColumns.count(width: 0, minimum: 160, spacing: 12) == 1, "no width: one")
// Accessibility sizes: minimum 320.
check(GridColumns.count(width: 358, minimum: 320, spacing: 12) == 1, "accessibility phone: one column")
check(GridColumns.count(width: 1148, minimum: 320, spacing: 12) == 3, "accessibility iPad: three columns")

// A card's width: the row shared out, never wider than the maximum.
check(GridColumns.itemWidth(width: 358, count: 2, maximum: 240, spacing: 12, scale: 3) == 173, "phone card width")
check(GridColumns.itemWidth(width: 1000, count: 2, maximum: 240, spacing: 12, scale: 3) == 240, "capped at the maximum")
// Every width a window can have, in pixels: the row's cards and gaps never come out wider than the row once drawn in whole pixels.
for pixels in 600...4200 {
    let width = CGFloat(pixels) / 3, count = GridColumns.count(width: width, minimum: 160, spacing: 12)
    let card = (GridColumns.itemWidth(width: width, count: count, maximum: 240, spacing: 12, scale: 3) * 3).rounded(.up)
    check(card * CGFloat(count) + 36 * CGFloat(count - 1) <= CGFloat(pixels), "\(pixels) px: \(count) cards wrap")
}

if failures == 0 { print("GridColumns: all pass") }
exit(failures == 0 ? 0 : 1)
