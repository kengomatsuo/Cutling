import Foundation
import ObjectiveC
import XCTest

/// The test bundle's principal class: XCTest makes one when the bundle loads, before any test runs.
///
/// Before each event, XCUIAutomation waits for the app's main run loop to go idle and then for its animations to finish,
/// giving up on the second after 60 s. On iOS 27.2 an open context menu leaves UIKit's own animations running for as long
/// as the menu is up (a pacing animator and the menu's Liquid Glass match animations; the app is at 0% CPU, the screen
/// is still, and iOS 17.2 runs the same tests with no wait), so every press of a card's menu cost two minutes. This keeps
/// the run-loop wait and drops only the animation wait, as WebDriverAgent does in `XCUIApplicationProcess+FBQuiescence.m`;
/// tests that need an animation to end wait for its element, as they already do.
@objc(CutlingUITestsPrincipal)
final class CutlingUITestsPrincipal: NSObject {
    override init() {
        super.init()
        Self.skipAnimationWait()
    }

    private static func skipAnimationWait() {
        guard let process = NSClassFromString("XCUIApplicationProcess") else { return }

        typealias OneFlag = @convention(c) (AnyObject, Selector, Bool) -> Void
        let one = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:")
        if let method = unsafe class_getInstanceMethod(process, one) {
            let original = unsafe unsafeBitCast(method_getImplementation(method), to: OneFlag.self)
            let replacement: @convention(block) (AnyObject, Bool) -> Void = { process, _ in original(process, one, false) }
            unsafe method_setImplementation(method, imp_implementationWithBlock(replacement))
        }

        typealias TwoFlags = @convention(c) (AnyObject, Selector, Bool, Bool) -> Void
        let two = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")
        if let method = unsafe class_getInstanceMethod(process, two) {
            let original = unsafe unsafeBitCast(method_getImplementation(method), to: TwoFlags.self)
            let replacement: @convention(block) (AnyObject, Bool, Bool) -> Void = { process, _, preEvent in
                original(process, two, false, preEvent)
            }
            unsafe method_setImplementation(method, imp_implementationWithBlock(replacement))
        }

        typealias ThreeFlags = @convention(c) (AnyObject, Selector, Bool, Bool, Bool) -> Void
        let three = NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:usingActivity:isPreEvent:")
        if let method = unsafe class_getInstanceMethod(process, three) {
            let original = unsafe unsafeBitCast(method_getImplementation(method), to: ThreeFlags.self)
            let replacement: @convention(block) (AnyObject, Bool, Bool, Bool) -> Void = { process, _, activity, preEvent in
                original(process, three, false, activity, preEvent)
            }
            unsafe method_setImplementation(method, imp_implementationWithBlock(replacement))
        }
    }
}
