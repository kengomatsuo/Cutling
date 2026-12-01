//
//  SymbolLabelsUITests.swift
//  CutlingUITests
//
//  Every SF Symbol the simulator's iOS has, with the name VoiceOver gives it, written as symbol-labels.tsv to
//  $FORMAT_TEST_SHOTS. Shortcuts' Choose Icon names its symbols only by those spoken names, so this table turns its
//  walk into symbol names Cutling can show.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest
import UIKit

final class SymbolLabelsUITests: XCTestCase {
    func testWriteSymbolLabels() throws {
        let order = "/System/Library/PrivateFrameworks/SFSymbols.framework/CoreGlyphs.bundle/symbol_order.plist"
        guard let names = NSArray(contentsOfFile: order) as? [String] else { throw XCTSkip("No symbol_order.plist at \(order)") }
        var lines: [String] = []
        for name in names {
            guard let image = UIImage(systemName: name) else { continue }
            lines.append("\(name)\t\(image.accessibilityLabel ?? "")")
        }
        print("SYMBOLLABELS \(lines.count) of \(names.count), with a label: \(lines.filter { !$0.hasSuffix("\t") }.count)")
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try lines.joined(separator: "\n").write(toFile: dir + "/symbol-labels.tsv", atomically: true, encoding: .utf8)
        }
    }
}
