import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

let a = UUID(), b = UUID(), c = UUID(), d = UUID(), e = UUID()

// A drop reports the cards that moved and "before this card" or "at the end" once, on release.
check(GridReorder.moved([a, b, c, d], sources: [a], before: c) == [b, a, c, d], "a before c lands just before c")
check(GridReorder.moved([a, b, c, d], sources: [d], before: b) == [a, d, b, c], "d before b")
check(GridReorder.moved([a, b, c, d], sources: [a], before: nil) == [b, c, d, a], "end appends")
check(GridReorder.moved([a, b, c, d], sources: [a, b], before: d) == [c, a, b, d], "several sources keep their order")
check(GridReorder.moved([a, b, c], sources: [b], before: b) == [a, b, c], "dropped on its own place")
check(GridReorder.moved([a, b, c], sources: [e], before: a) == nil, "a source outside the group is refused")
check(GridReorder.moved([a, b, c], sources: [a], before: e) == nil, "a target outside the group is refused")

// A drop reports the place the card takes once it is out of its old one.
check(GridReorder.before([a, b, c, d], moving: a, atIndex: 1) == c, "a to index 1 lands before c: b stays first")
check(GridReorder.before([a, b, c, d], moving: a, atIndex: 0) == b, "a to index 0 stays first, before b")
check(GridReorder.before([a, b, c, d], moving: d, atIndex: 1) == b, "d to index 1 lands before b")
check(GridReorder.before([a, b, c, d], moving: a, atIndex: 3) == nil, "past the others is the end")
check(GridReorder.before([a, b, c, d], moving: a, atIndex: 99) == nil, "far past is the end")
check(GridReorder.before([a, b, c, d], moving: a, atIndex: -1) == nil, "below zero is the end")
check(GridReorder.moved([a, b, c, d], sources: [a], before: GridReorder.before([a, b, c, d], moving: a, atIndex: 1)) == [b, a, c, d], "across a row: a trades with b")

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
