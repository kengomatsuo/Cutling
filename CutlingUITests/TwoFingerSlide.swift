//
//  TwoFingerSlide.swift
//  CutlingUITests
//
//  Two fingers sliding together across the screen: the gesture that selects a range of cards in Select mode, as in
//  Photos, Files and Mail. XCUITest has no multi-touch drag, so the touches are built with XCTest's own event
//  classes (XCPointerEventPath, XCSynthesizedEventRecord), reached through the runtime because they are not in its headers.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest
import ObjectiveC

enum TwoFingerSlide {
    private typealias InitPath = @convention(c) (AnyObject, Selector, CGPoint, TimeInterval) -> AnyObject
    private typealias MoveTo = @convention(c) (AnyObject, Selector, CGPoint, TimeInterval) -> Void
    private typealias LiftUp = @convention(c) (AnyObject, Selector, TimeInterval) -> Void
    private typealias InitRecord = @convention(c) (AnyObject, Selector, NSString, Int) -> AnyObject
    private typealias AddPath = @convention(c) (AnyObject, Selector, AnyObject) -> Void
    private typealias Synthesize = @convention(c) (AnyObject, Selector, UnsafeMutablePointer<NSError?>?) -> Bool

    private static func call<T>(_ type: T.Type, on cls: AnyClass, _ name: String) -> T {
        unsafeBitCast(class_getMethodImplementation(cls, NSSelectorFromString(name)), to: type)
    }

    /// Slides two fingers `gap` points apart from `start` to `end` over `duration` seconds; false when the runtime lacks the classes.
    @MainActor @discardableResult
    static func slide(from start: CGPoint, to end: CGPoint, gap: CGFloat = 40, duration: TimeInterval = 1.2, steps: Int = 30) -> Bool {
        guard let pathClass = NSClassFromString("XCPointerEventPath"),
              let recordClass = NSClassFromString("XCSynthesizedEventRecord") else { return false }

        func path(offset: CGFloat) -> AnyObject {
            let allocated = (pathClass as AnyObject).perform(NSSelectorFromString("alloc"))!.takeUnretainedValue()
            let begin = start.applying(CGAffineTransform(translationX: offset, y: 0))
            let made = call(InitPath.self, on: pathClass, "initForTouchAtPoint:offset:")(allocated, NSSelectorFromString("initForTouchAtPoint:offset:"), begin, 0)
            let move = call(MoveTo.self, on: pathClass, "moveToPoint:atOffset:")
            for step in 1...steps {
                let t = CGFloat(step) / CGFloat(steps)
                let point = CGPoint(x: begin.x + (end.x - start.x) * t, y: begin.y + (end.y - start.y) * t)
                move(made, NSSelectorFromString("moveToPoint:atOffset:"), point, duration * TimeInterval(t))
            }
            call(LiftUp.self, on: pathClass, "liftUpAtOffset:")(made, NSSelectorFromString("liftUpAtOffset:"), duration + 0.05)
            return made
        }

        let allocated = (recordClass as AnyObject).perform(NSSelectorFromString("alloc"))!.takeUnretainedValue()
        let record = call(InitRecord.self, on: recordClass, "initWithName:interfaceOrientation:")(allocated, NSSelectorFromString("initWithName:interfaceOrientation:"), "two-finger slide", 1)
        let add = call(AddPath.self, on: recordClass, "addPointerEventPath:")
        add(record, NSSelectorFromString("addPointerEventPath:"), path(offset: -gap / 2))
        add(record, NSSelectorFromString("addPointerEventPath:"), path(offset: gap / 2))
        var error: NSError?
        let ok = call(Synthesize.self, on: recordClass, "synthesizeWithError:")(record, NSSelectorFromString("synthesizeWithError:"), &error)
        if let error { print("TWOFINGER error \(error)") }
        return ok
    }
}
