//
//  CutlingTips.swift
//  Cutling: TipKit definitions for the macOS picker's guided tour.
//
//  Two tips, for what a person would otherwise miss: that a copy in History can
//  be kept with +, and that a deleted cutling stays 30 days. The rest of the
//  picker names its own controls. Each is `MaxDisplayCount(1)`.
//

#if os(macOS)
import TipKit
import SwiftUI

/// A copy in History can be kept with + (or ⌘S, or its menu): the one thing the History list does not show.
struct HistoryTabTip: Tip {
    var title: Text { Text("Press + on a copy to keep it") }
    var image: Image? { Image(systemName: "plus.circle") }
    var options: [Option] { MaxDisplayCount(1) }
}

struct RecentlyDeletedButtonTip: Tip {
    /// True only when the store actually has a deleted item available to
    /// recover. Just-in-time education: pointing at an empty list makes
    /// the tip feel like an instruction manual rather than a useful hint.
    @Parameter static var hasDeletedCutlings: Bool = false

    var title: Text { Text("Undo deletes") }
    var message: Text? {
        Text("Deleted cutlings stay here for 30 days.")
    }
    var image: Image? { Image(systemName: "arrow.uturn.backward") }

    var rules: [Rule] {
        #Rule(Self.$hasDeletedCutlings) { $0 == true }
    }
    var options: [Option] { MaxDisplayCount(1) }
}

#endif
