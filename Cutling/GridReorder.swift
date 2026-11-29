//
//  GridReorder.swift
//  Cutling
//
//  The order rules of dragging a card to a new place in the grid: where a dropped card lands in its group,
//  and which cutlings' sortOrder change when it lands. Pure, so Tests/GridReorder checks it without a simulator.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

enum GridReorder {
    /// `ids` with `sources` taken out and put, in their own order, just before `before` (at the end when nil): what the system's
    /// reorder container reports on release. Nil when a source or the target is not one of `ids`, the group the drag was in.
    static func moved(_ ids: [UUID], sources: [UUID], before: UUID?) -> [UUID]? {
        let moving = Set(sources)
        guard !sources.isEmpty, moving.isSubset(of: ids), before.map({ ids.contains($0) }) ?? true else { return nil }
        guard before.map({ !moving.contains($0) }) ?? true else { return ids }
        var rest = ids.filter { !moving.contains($0) }
        rest.insert(contentsOf: sources, at: before.flatMap { rest.firstIndex(of: $0) } ?? rest.endIndex)
        return rest
    }

    /// The card `moving` lands before when a drop reports `index`, the place it takes once it is out of its old one
    /// (UIKit's destination for a reorder inside one section); nil is the end. An index past the group is the end.
    static func before(_ ids: [UUID], moving: UUID, atIndex index: Int) -> UUID? {
        let others = ids.filter { $0 != moving }
        return index >= 0 && index < others.count ? others[index] : nil
    }

    /// The sortOrder values to write when one group (pinned or not) is put in the order `group`:
    /// the group's members take its own places in the whole list, the others stay, and only values that
    /// differ are returned, so a move uploads only the cutlings it touched. `all` is in store order;
    /// equal sortOrders keep that order, as `Cutling.pinnedFirst` reads them.
    static func sortOrders(all: [(id: UUID, sortOrder: Int)], group: [UUID]) -> [UUID: Int] {
        let current = all.enumerated()
            .sorted { ($0.element.sortOrder, $0.offset) < ($1.element.sortOrder, $1.offset) }
            .map(\.element.id)
        let members = Set(group)
        var next = group.makeIterator()
        let placed = current.map { members.contains($0) ? (next.next() ?? $0) : $0 }
        let old = Dictionary(all.map { ($0.id, $0.sortOrder) }, uniquingKeysWith: { first, _ in first })
        var changed: [UUID: Int] = [:]
        for (index, id) in placed.enumerated() where old[id] != index { changed[id] = index }
        return changed
    }
}
