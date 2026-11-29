<!--
{
  "availability" : [
    "iOS: 10.0.0 -",
    "iPadOS: 10.0.0 -",
    "macCatalyst: 13.1.0 -"
  ],
  "documentType" : "symbol",
  "framework" : "Messages",
  "identifier" : "/documentation/Messages/MSConversation",
  "metadataVersion" : "0.1.0",
  "role" : "Class",
  "symbol" : {
    "kind" : "Class",
    "modules" : [
      "Messages"
    ],
    "preciseIdentifier" : "c:objc(cs)MSConversation"
  },
  "title" : "MSConversation"
}
-->

# MSConversation

An object that represents a conversation in the Messages app.

```
class MSConversation
```

## Overview

The [`MSConversation`](/documentation/Messages/MSConversation) class represents a conversation in the Messages app. Use conversation objects to access information about the currently selected message or the conversation participants, or to send text, stickers, attachments, or message objects.

## Topics

### Accessing the Selected Message

[`var selectedMessage: MSMessage?`](/documentation/Messages/MSConversation/selectedMessage)

The message that the user selected in the conversation transcript.

### Accessing Participants

[`var localParticipantIdentifier: UUID`](/documentation/Messages/MSConversation/localParticipantIdentifier)

A UUID that identifies the user on this device.

[`var remoteParticipantIdentifiers: [UUID]`](/documentation/Messages/MSConversation/remoteParticipantIdentifiers)

An array of UUIDs representing the remote participants in this conversation.

### Inserting Content into the Input Field

[`func insertAttachment(URL, withAlternateFilename: String?, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/insertAttachment(_:withAlternateFilename:completionHandler:))

Inserts an attachment into the current context.

[`func insert(MSMessage, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/insert(_:completionHandler:)-3g248)

Inserts a message object into the Messages app’s input field.

[`func insert(MSSticker, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/insert(_:completionHandler:)-7fpdd)

Inserts a sticker into the current context.

[`func insertText(String, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/insertText(_:completionHandler:))

Inserts text into the Messages app’s input field.

### Directly Sending a Message

[`func sendAttachment(URL, withAlternateFilename: String?, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/sendAttachment(_:withAlternateFilename:completionHandler:))

Sends the media file specified by the given URL.

[`func send(MSMessage, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/send(_:completionHandler:)-9krz)

Sends a message object.

[`func send(MSSticker, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/send(_:completionHandler:)-4kje0)

Sends a sticker.

[`func sendText(String, completionHandler: (((any Error)?) -> Void)?)`](/documentation/Messages/MSConversation/sendText(_:completionHandler:))

Sends a text message.

## Relationships

### Conforms To

[`CVarArg`](/documentation/Swift/CVarArg)

[`Hashable`](/documentation/Swift/Hashable)

[`CustomDebugStringConvertible`](/documentation/Swift/CustomDebugStringConvertible)

[`CustomStringConvertible`](/documentation/Swift/CustomStringConvertible)

[`Equatable`](/documentation/Swift/Equatable)

[`NSObjectProtocol`](/documentation/ObjectiveC/NSObjectProtocol)

### Inherits From

[`NSObject-swift.class`](/documentation/ObjectiveC/NSObject-swift.class)

---

Copyright &copy; 2026 Apple Inc. All rights reserved. | [Terms of Use](https://www.apple.com/legal/internet-services/terms/site.html) | [Privacy Policy](https://www.apple.com/privacy/privacy-policy)