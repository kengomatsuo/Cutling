//
//  GridReorder.swift
//  Cutling
//
//  The order rules of dragging a card to a new place in the grid: where the others slide to while it is held,
//  and which cutlings' sortOrder change when it lands. Pure, so Tests/GridReorder checks it without a simulator.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

enum GridReorder {
    /// `ids` with `moving` placed where `target` is: dragged forward it lands after the cards it passes,
    /// dragged back it lands before them, so entering a neighbour swaps with it.
    static func moved(_ ids: [UUID], moving: UUID, over target: UUID) -> [UUID] {
        guard moving != target,
              let from = ids.firstIndex(of: moving),
              let to = ids.firstIndex(of: target) else { return ids }
        var result = ids
        result.remove(at: from)
        result.insert(moving, at: to)
        return result
    }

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

    /// `items` in the live order of a drag, only when that order is exactly this group's cards.
    static func shown<Item: Identifiable>(_ items: [Item], by order: [UUID]?) -> [Item] where Item.ID == UUID {
        guard let order, order.count == items.count else { return items }
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let result = order.compactMap { byID[$0] }
        return result.count == items.count ? result : items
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
