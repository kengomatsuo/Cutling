//
//  OnWillDisappear.swift
//  Cutling
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


#if os(iOS)
import SwiftUI
import UIKit

/// A SwiftUI modifier that fires a callback when the hosting view controller's
/// `viewWillDisappear` is called — i.e. at the *start* of a navigation transition,
/// not after the animation completes (which is when SwiftUI's `.onDisappear` fires).
private struct WillDisappearViewController: UIViewControllerRepresentable {
    var onWillDisappear: (() -> Void)?
    var onPopped: (() -> Void)?

    func makeUIViewController(context: Context) -> WillDisappearUIViewController {
        WillDisappearUIViewController(onWillDisappear: onWillDisappear, onPopped: onPopped)
    }

    func updateUIViewController(_ uiViewController: WillDisappearUIViewController, context: Context) {
        uiViewController.onWillDisappear = onWillDisappear
        uiViewController.onPopped = onPopped
    }

    class WillDisappearUIViewController: UIViewController {
        var onWillDisappear: (() -> Void)?
        var onPopped: (() -> Void)?

        init(onWillDisappear: (() -> Void)?, onPopped: (() -> Void)?) {
            self.onWillDisappear = onWillDisappear
            self.onPopped = onPopped
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            onWillDisappear?()
        }

        /// The page this view sits in: the ancestor the navigation controller holds.
        private var page: UIViewController {
            var page: UIViewController = self
            while let parent = page.parent, !(parent is UINavigationController) { page = parent }
            return page
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            // Gone for good: popped off the stack (Back, a finished swipe), or its sheet dismissed. A page pushed on top,
            // or a swipe back the person let go of, leaves both false.
            let page = page
            if page.isMovingFromParent || page.isBeingDismissed || page.navigationController?.isBeingDismissed == true {
                onPopped?()
            }
        }
    }
}

extension View {
    /// Calls the given closure when the view's hosting view controller is about to disappear
    /// (at the start of the transition, not after the animation).
    func onWillDisappear(_ perform: @escaping () -> Void) -> some View {
        background(WillDisappearViewController(onWillDisappear: perform))
    }

    /// Calls the given closure once the view's page has really left: popped off its navigation stack or its sheet
    /// dismissed. Never for a page pushed on top of it or a swipe back that was cancelled, which `onWillDisappear` sees.
    func onPopped(_ perform: @escaping () -> Void) -> some View {
        background(WillDisappearViewController(onPopped: perform))
    }
}
#endif
