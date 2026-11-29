<!--
{
  "availability" : [
    "iOS: 10.0.0 -",
    "iPadOS: 10.0.0 -",
    "macCatalyst: 13.1.0 -"
  ],
  "documentType" : "symbol",
  "framework" : "Messages",
  "identifier" : "/documentation/Messages/MSMessagesAppViewController",
  "metadataVersion" : "0.1.0",
  "role" : "Class",
  "symbol" : {
    "kind" : "Class",
    "modules" : [
      "Messages"
    ],
    "preciseIdentifier" : "c:objc(cs)MSMessagesAppViewController"
  },
  "title" : "MSMessagesAppViewController"
}
-->

# MSMessagesAppViewController

The principal view controller for iMessage apps.

```
class MSMessagesAppViewController
```

## Overview

Use this class to manage your extension. For more information on app extensions, see [App Extension Programming Guide](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/index.html#//apple_ref/doc/uid/TP40014214).

## Topics

### Managing the Extension’s State

[`var activeConversation: MSConversation?`](/documentation/Messages/MSMessagesAppViewController/activeConversation)

The conversation currently displayed in the transcript.

[`func dismiss()`](/documentation/Messages/MSMessagesAppViewController/dismiss())

Dismisses the extension and marks it for termination.

[`func willBecomeActive(with: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/willBecomeActive(with:))

Invoked just before the Messages extension becomes active.

[`func didBecomeActive(with: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didBecomeActive(with:))

Invoked after the Messages extension becomes active.

[`func willResignActive(with: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/willResignActive(with:))

Invoked just before the message resigns its active status.

[`func didResignActive(with: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didResignActive(with:))

Invoked after the message resigns its active status.

### Tracking Messages

[`func willSelect(MSMessage, conversation: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/willSelect(_:conversation:))

Invoked in response to the user selecting a message object in the transcript, before the system updates the conversation’s [`selectedMessage`](/documentation/Messages/MSConversation/selectedMessage) property.

[`func didSelect(MSMessage, conversation: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didSelect(_:conversation:))

Invoked in response to the user selecting a message object in the transcript, after the system updates the conversation’s [`selectedMessage`](/documentation/Messages/MSConversation/selectedMessage) property.

[`func didReceive(MSMessage, conversation: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didReceive(_:conversation:))

Invoked when the iMessage app receives a new message object.

[`func didStartSending(MSMessage, conversation: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didStartSending(_:conversation:))

Invoked when the user sends a message object.

[`func didCancelSending(MSMessage, conversation: MSConversation)`](/documentation/Messages/MSMessagesAppViewController/didCancelSending(_:conversation:))

Invoked when the user deletes a message object from the Messages app’s input field.

### Working with Presentation Styles and Contexts

[`var presentationStyle: MSMessagesAppPresentationStyle`](/documentation/Messages/MSMessagesAppViewController/presentationStyle)

The extension’s current presentation style.

[`func requestPresentationStyle(MSMessagesAppPresentationStyle)`](/documentation/Messages/MSMessagesAppViewController/requestPresentationStyle(_:))

Asks the extension’s user interface to transition to the provided style.

[`func willTransition(to: MSMessagesAppPresentationStyle)`](/documentation/Messages/MSMessagesAppViewController/willTransition(to:))

Tells the view controller that the extension is about to transition to a new presentation style.

[`func didTransition(to: MSMessagesAppPresentationStyle)`](/documentation/Messages/MSMessagesAppViewController/didTransition(to:))

Tells the view controller that the extension has transitioned to a new presentation style.

[`enum MSMessagesAppPresentationStyle`](/documentation/Messages/MSMessagesAppPresentationStyle)

Presentation styles that describe your iMessage app’s appearance.

[`var presentationContext: MSMessagesAppPresentationContext`](/documentation/Messages/MSMessagesAppViewController/presentationContext)

The context describing where your iMessage app is presented.

[`enum MSMessagesAppPresentationContext`](/documentation/Messages/MSMessagesAppPresentationContext)

Presentation contexts describing where your iMessage app appears.

## Relationships

### Conforms To

[`Hashable`](/documentation/Swift/Hashable)

[`Sendable`](/documentation/Swift/Sendable)

[`Equatable`](/documentation/Swift/Equatable)

[`NSObjectProtocol`](/documentation/ObjectiveC/NSObjectProtocol)

[`CVarArg`](/documentation/Swift/CVarArg)

[`UIUserActivityRestoring`](/documentation/UIKit/UIUserActivityRestoring)

[`UITraitEnvironment`](/documentation/UIKit/UITraitEnvironment)

[`UIActivityItemsConfigurationProviding`](/documentation/UIKit/UIActivityItemsConfigurationProviding)

[`NSCoding`](/documentation/Foundation/NSCoding)

[`CustomDebugStringConvertible`](/documentation/Swift/CustomDebugStringConvertible)

[`UIStateRestoring`](/documentation/UIKit/UIStateRestoring)

[`NSExtensionRequestHandling`](/documentation/Foundation/NSExtensionRequestHandling)

[`UIFocusEnvironment`](/documentation/UIKit/UIFocusEnvironment)

[`UIAppearanceContainer`](/documentation/UIKit/UIAppearanceContainer)

[`UIPasteConfigurationSupporting`](/documentation/UIKit/UIPasteConfigurationSupporting)

[`UITraitChangeObservable-67e94`](/documentation/UIKit/UITraitChangeObservable-67e94)

[`SendableMetatype`](/documentation/Swift/SendableMetatype)

[`NSTouchBarProvider`](/documentation/AppKit/NSTouchBarProvider)

[`UIResponderStandardEditActions`](/documentation/UIKit/UIResponderStandardEditActions)

[`CustomStringConvertible`](/documentation/Swift/CustomStringConvertible)

[`MSMessagesAppTranscriptPresentation`](/documentation/Messages/MSMessagesAppTranscriptPresentation)

[`UIContentContainer`](/documentation/UIKit/UIContentContainer)

### Inherits From

[`UIViewController`](/documentation/UIKit/UIViewController)

---

Copyright &copy; 2026 Apple Inc. All rights reserved. | [Terms of Use](https://www.apple.com/legal/internet-services/terms/site.html) | [Privacy Policy](https://www.apple.com/privacy/privacy-policy)