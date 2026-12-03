<!--
{
  "availability" : [
    "iOS: 13.0.0 -",
    "iPadOS: 13.0.0 -",
    "macCatalyst: 13.1.0 -",
    "visionOS: 1.0.0 -"
  ],
  "documentType" : "symbol",
  "framework" : "UIKit",
  "identifier" : "/documentation/UIKit/UISearchTextField",
  "metadataVersion" : "0.1.0",
  "role" : "Class",
  "symbol" : {
    "kind" : "Class",
    "modules" : [
      "UIKit"
    ],
    "preciseIdentifier" : "c:objc(cs)UISearchTextField"
  },
  "title" : "UISearchTextField"
}
-->

# UISearchTextField

A view for displaying and editing text and search tokens.

```
@MainActor class UISearchTextField
```

## Overview

Use a search text field to display search criteria represented as text and tokens, and allow the user to edit that criteria. Tokens are discrete representations of nontextual content that your app can create and use to represent filters that limit the search results. Tokens always occur contiguously before any text in the search field.

[`UISearchBar`](/documentation/UIKit/UISearchBar) hosts a search text field, but you may also use a search text field in other roles, such as the title view of a [`UINavigationItem`](/documentation/UIKit/UINavigationItem).

> Note:
> The search field assigns text positions (``doc://com.apple.uikit/documentation/UIKit/UITextPosition``) to tokens as well as text so that users can interact with tokens using selection gestures and keyboard input. If the current selection includes any tokens, ``doc://com.apple.uikit/documentation/UIKit/UITextInput/selectedTextRange`` includes their positions. Use the search field’s ``doc://com.apple.uikit/documentation/UIKit/UISearchTextField/textualRange`` property to access the range of just the text without the tokens.

Tokens can be programmatically selected by including their position in a range assigned to the [`selectedTextRange`](/documentation/UIKit/UITextInput/selectedTextRange) property.

## Topics

### Converting text into tokens

[`func replaceTextualPortion(of: UITextRange, with: UISearchToken, at: Int)`](/documentation/UIKit/UISearchTextField/replaceTextualPortion(of:with:at:))

Converts text in a search field into a search token.

[`var textualRange: UITextRange`](/documentation/UIKit/UISearchTextField/textualRange)

The range of the field’s text content.

### Supporting token interactions

[`var allowsDeletingTokens: Bool`](/documentation/UIKit/UISearchTextField/allowsDeletingTokens)

A Boolean that indicates whether the user can remove tokens from the search field.

[`var allowsCopyingTokens: Bool`](/documentation/UIKit/UISearchTextField/allowsCopyingTokens)

A Boolean that indicates whether the user can copy or drag tokens from the search field.

[`var delegate: (any UITextFieldDelegate)?`](/documentation/UIKit/UITextField/delegate)

The text field’s delegate.

[`protocol UISearchTextFieldDelegate`](/documentation/UIKit/UISearchTextFieldDelegate)

The interface for the delegate of a search field.

[`protocol UISearchTextFieldPasteItem`](/documentation/UIKit/UISearchTextFieldPasteItem)

A protocol that supports pasting tokens.

### Adding and removing tokens

[`var tokens: [UISearchToken]`](/documentation/UIKit/UISearchTextField/tokens)

The collection of tokens in the search text field.

[`func insertToken(UISearchToken, at: Int)`](/documentation/UIKit/UISearchTextField/insertToken(_:at:))

Adds a search token at a specific index.

[`func removeToken(at: Int)`](/documentation/UIKit/UISearchTextField/removeToken(at:))

Removes a particular search token from the search text field.

### Customizing token behavior

[`var tokenBackgroundColor: UIColor!`](/documentation/UIKit/UISearchTextField/tokenBackgroundColor)

The background color for all tokens in the search text field.

[`func tokens(in: UITextRange) -> [UISearchToken]`](/documentation/UIKit/UISearchTextField/tokens(in:))

Returns the search field’s tokens that are within a given range.

[`func positionOfToken(at: Int) -> UITextPosition`](/documentation/UIKit/UISearchTextField/positionOfToken(at:))

Converts a token index into a text position.

### Providing search suggestions

[`var searchSuggestions: [any UISearchSuggestion]?`](/documentation/UIKit/UISearchTextField/searchSuggestions)

A list of suggestions to offer as shortcuts below the search field.

## Relationships

### Inherits From

[`UITextField`](/documentation/UIKit/UITextField)

### Conforms To

[`UILetterformAwareAdjusting`](/documentation/UIKit/UILetterformAwareAdjusting)

[`UITraitEnvironment`](/documentation/UIKit/UITraitEnvironment)

[`UIResponderStandardEditActions`](/documentation/UIKit/UIResponderStandardEditActions)

[`UITextDroppable`](/documentation/UIKit/UITextDroppable)

[`UIPasteConfigurationSupporting`](/documentation/UIKit/UIPasteConfigurationSupporting)

[`UIActivityItemsConfigurationProviding`](/documentation/UIKit/UIActivityItemsConfigurationProviding)

[`UIFocusItemContainer`](/documentation/UIKit/UIFocusItemContainer)

[`UIContentSizeCategoryAdjusting`](/documentation/UIKit/UIContentSizeCategoryAdjusting)

[`UILargeContentViewerItem`](/documentation/UIKit/UILargeContentViewerItem)

[`UITextDraggable`](/documentation/UIKit/UITextDraggable)

[`UITraitChangeObservable-67e94`](/documentation/UIKit/UITraitChangeObservable-67e94)

[`UIContextMenuInteractionDelegate`](/documentation/UIKit/UIContextMenuInteractionDelegate)

[`UITextPasteConfigurationSupporting`](/documentation/UIKit/UITextPasteConfigurationSupporting)

[`CustomDebugStringConvertible`](/documentation/Swift/CustomDebugStringConvertible)

[`CALayerDelegate`](/documentation/QuartzCore/CALayerDelegate)

[`Equatable`](/documentation/Swift/Equatable)

[`CLBodyIdentifiable`](/documentation/CoreLocation/CLBodyIdentifiable)

[`NSCoding`](/documentation/Foundation/NSCoding)

[`UIDynamicItem`](/documentation/UIKit/UIDynamicItem)

[`UIAppearance`](/documentation/UIKit/UIAppearance)

[`UIAppearanceContainer`](/documentation/UIKit/UIAppearanceContainer)

[`UICoordinateSpace`](/documentation/UIKit/UICoordinateSpace)

[`UITextInputTraits`](/documentation/UIKit/UITextInputTraits)

[`Hashable`](/documentation/Swift/Hashable)

[`UIAccessibilityIdentification`](/documentation/UIKit/UIAccessibilityIdentification)

[`SendableMetatype`](/documentation/Swift/SendableMetatype)

[`CMBodyIdentifiable`](/documentation/CoreMotion/CMBodyIdentifiable)

[`CustomStringConvertible`](/documentation/Swift/CustomStringConvertible)

[`Sendable`](/documentation/Swift/Sendable)

[`UITextInput`](/documentation/UIKit/UITextInput)

[`UIKeyInput`](/documentation/UIKit/UIKeyInput)

[`CVarArg`](/documentation/Swift/CVarArg)

[`NSTouchBarProvider`](/documentation/AppKit/NSTouchBarProvider)

[`NSObjectProtocol`](/documentation/ObjectiveC/NSObjectProtocol)

[`UIUserActivityRestoring`](/documentation/UIKit/UIUserActivityRestoring)

[`UIPopoverPresentationControllerSourceItem`](/documentation/UIKit/UIPopoverPresentationControllerSourceItem)

[`UIFocusEnvironment`](/documentation/UIKit/UIFocusEnvironment)

[`UIFocusItem`](/documentation/UIKit/UIFocusItem)

---

Copyright &copy; 2026 Apple Inc. All rights reserved. | [Terms of Use](https://www.apple.com/legal/internet-services/terms/site.html) | [Privacy Policy](https://www.apple.com/privacy/privacy-policy)