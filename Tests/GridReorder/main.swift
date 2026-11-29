import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

let a = UUID(), b = UUID(), c = UUID(), d = UUID(), e = UUID()

// A card dragged forward takes the place of the card it enters; the ones between slide back.
check(GridReorder.moved([a, b, c, d], moving: a, over: c) == [b, c, a, d], "forward over c")
// Dragged backward it takes that place; the ones between slide forward.
check(GridReorder.moved([a, b, c, d], moving: d, over: b) == [a, d, b, c], "backward over b")
// Entering a neighbour swaps with it.
check(GridReorder.moved([a, b, c], moving: a, over: b) == [b, a, c], "next neighbour swaps")
// Over itself, or over a card outside the group, or an unknown moving card: nothing changes.
check(GridReorder.moved([a, b, c], moving: b, over: b) == [a, b, c], "over itself")
check(GridReorder.moved([a, b, c], moving: a, over: e) == [a, b, c], "over a stranger")
check(GridReorder.moved([a, b, c], moving: e, over: a) == [a, b, c], "unknown mover")

// The system's reorder reports sources and "before this card" or "at the end" once, on release.
check(GridReorder.moved([a, b, c, d], sources: [a], before: c) == [b, a, c, d], "a before c lands just before c")
check(GridReorder.moved([a, b, c, d], sources: [d], before: b) == [a, d, b, c], "d before b")
check(GridReorder.moved([a, b, c, d], sources: [a], before: nil) == [b, c, d, a], "end appends")
check(GridReorder.moved([a, b, c, d], sources: [a, b], before: d) == [c, a, b, d], "several sources keep their order")
check(GridReorder.moved([a, b, c], sources: [b], before: b) == [a, b, c], "dropped on its own place")
check(GridReorder.moved([a, b, c], sources: [e], before: a) == nil, "a source outside the group is refused")
check(GridReorder.moved([a, b, c], sources: [a], before: e) == nil, "a target outside the group is refused")

// A live order is shown only on the group it describes.
struct Item: Identifiable { let id: UUID }
let items = [a, b, c].map(Item.init)
check(GridReorder.shown(items, by: [c, a, b]).map(\.id) == [c, a, b], "live order applies")
check(GridReorder.shown(items, by: nil).map(\.id) == [a, b, c], "no live order")
check(GridReorder.shown(items, by: [d, e]).map(\.id) == [a, b, c], "another group's order is ignored")
check(GridReorder.shown(items, by: [a, b]).map(\.id) == [a, b, c], "a partial order is ignored")

// Writing back: ids a..e at sortOrder 0..4, the group {a, c, e} (pinned, say) reordered to [e, a, c].
let all: [(id: UUID, sortOrder: Int)] = [(a, 0), (b, 1), (c, 2), (d, 3), (e, 4)]
let wrote = GridReorder.sortOrders(all: all, group: [e, a, c])
// The group's slots 0, 2, 4 go to e, a, c; b and d keep theirs and are not rewritten.
check(wrote == [e: 0, a: 2, c: 4], "group takes its own slots: \(wrote)")
// Only the cards between source and target change in a one-step move.
check(GridReorder.sortOrders(all: all, group: [b, a, c, d, e]) == [a: 1, b: 0], "one swap writes two")
// No move writes nothing.
check(GridReorder.sortOrders(all: all, group: [a, b, c, d, e]).isEmpty, "no move writes nothing")
// Cutlings saved without a sortOrder (all 0) keep their array order, then get distinct numbers.
let flat: [(id: UUID, sortOrder: Int)] = [(a, 0), (b, 0), (c, 0)]
check(GridReorder.sortOrders(all: flat, group: [c, b, a]) == [a: 2, b: 1], "ties are numbered")

if failures == 0 { print("GridReorder: all passed") } else { print("\(failures) failed"); exit(1) }
