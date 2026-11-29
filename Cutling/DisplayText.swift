//
//  DisplayText.swift
//  Cutling
//
//  What a read-only line (a card, a row, a key) draws of a stored string. Foundation only, so every target and the tests
//  share it. The stored text is never changed: the editor and a paste carry it whole.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

extension String {
    /// Keeps at most `limit` combining marks on a letter. Zalgo text stacks dozens, which a line draws far above and below
    /// itself, over its neighbours; real scripts stack at most a few (Tibetan's tallest syllables take five).
    nonisolated func limitingCombiningMarks(to limit: Int = 6) -> String {
        guard !utf8.allSatisfy({ $0 < 0x80 }) else { return self }
        var run = 0
        var kept = String.UnicodeScalarView()
        for scalar in unicodeScalars {
            switch scalar.properties.generalCategory {
            case .nonspacingMark, .enclosingMark:
                run += 1
                if run <= limit { kept.append(scalar) }
            default:
                run = 0
                kept.append(scalar)
            }
        }
        return String(kept)
    }

    /// The text with each line break (and paragraph separator) a space, for a name drawn on one line.
    nonisolated var onOneLine: String {
        guard contains(where: \.isNewline) else { return self }
        return split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).joined(separator: " ")
    }

    /// The text without its control characters (NUL, escape, delete), which a line draws as boxes; tabs and line breaks stay.
    nonisolated var droppingControlCharacters: String {
        guard unicodeScalars.contains(where: { $0.properties.generalCategory == .control && $0 != "\t" && $0 != "\n" && $0 != "\r" }) else { return self }
        var kept = String.UnicodeScalarView()
        for scalar in unicodeScalars where scalar.properties.generalCategory != .control || scalar == "\t" || scalar == "\n" || scalar == "\r" {
            kept.append(scalar)
        }
        return String(kept)
    }
}
