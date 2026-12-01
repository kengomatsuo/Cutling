SOURCE: https://raw.githubusercontent.com/KeyboardKit/KeyboardKit/master/Tests/KeyboardKitTests/Mocks/MockKeyboardInputViewController.swift (fetched 2026-11-30)
//
//  MockKeyboardInputViewController.swift
//  KeyboardKit
//
//  Created by Daniel Saidi on 2019-05-28.
//  Copyright © 2021-2025 Daniel Saidi. All rights reserved.
//

#if os(iOS) || os(tvOS)
import KeyboardKit
import UIKit

class MockKeyboardInputViewController: KeyboardInputViewController, Mockable {
    
    lazy var dismissKeyboardRef = MockReference(dismissKeyboard)
    lazy var performAutocompleteRef = MockReference(performAutocomplete)
    
    let mock = Mock()
    
    var textDocumentProxyReplacement: UITextDocumentProxy?
    
    override var textDocumentProxy: UITextDocumentProxy { textDocumentProxyReplacement ?? super.textDocumentProxy }
    
    override func dismissKeyboard() {
        call(dismissKeyboardRef, args: ())
    }
    
    override func performAutocomplete() {
        call(performAutocompleteRef, args: ())
    }
}
#endif
