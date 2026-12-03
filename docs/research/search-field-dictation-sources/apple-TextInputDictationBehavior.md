<!--
{
  "availability" : [
    "iOS: 17.0.0 -",
    "iPadOS: 17.0.0 -",
    "macCatalyst: 17.0.0 -",
    "visionOS: 1.0.0 -"
  ],
  "documentType" : "symbol",
  "framework" : "SwiftUI",
  "identifier" : "/documentation/SwiftUI/TextInputDictationBehavior",
  "metadataVersion" : "0.1.0",
  "role" : "Structure",
  "symbol" : {
    "kind" : "Structure",
    "modules" : [
      "SwiftUI"
    ],
    "preciseIdentifier" : "s:7SwiftUI26TextInputDictationBehaviorV"
  },
  "title" : "TextInputDictationBehavior"
}
-->

# TextInputDictationBehavior

A behavior that determines whether a search field offers dictation, and
what starts it.

```
struct TextInputDictationBehavior
```

## Overview

Pass a value of this type to the [`searchDictationBehavior(_:)`](/documentation/SwiftUI/View/searchDictationBehavior(_:))
modifier. Search fields use [`automatic`](/documentation/SwiftUI/TextInputDictationBehavior/automatic) unless
you choose otherwise.

The following example keeps the dictation microphone in the search field,
but waits for someone to select it before listening:

```
NavigationStack {
    RecipeList(matching: query)
}
.searchable(text: $query)
.searchDictationBehavior(.inline(activation: .onSelect))
```

On visionOS you can remove the microphone from the field entirely with
[`preventDictation`](/documentation/SwiftUI/TextInputDictationBehavior/preventDictation).

## Topics

### Getting behavior values

[`static let automatic: TextInputDictationBehavior`](/documentation/SwiftUI/TextInputDictationBehavior/automatic)

A platform-appropriate default text input dictation behavior.

[`static func inline(activation: TextInputDictationActivation) -> TextInputDictationBehavior`](/documentation/SwiftUI/TextInputDictationBehavior/inline(activation:))

Adds a dictation microphone in the search bar.

[`static let preventDictation: TextInputDictationBehavior`](/documentation/SwiftUI/TextInputDictationBehavior/preventDictation)

Prevents the search bar from having a dictation microphone.

## Relationships

### Conforms To

[`Equatable`](/documentation/Swift/Equatable)

[`SendableMetatype`](/documentation/Swift/SendableMetatype)

[`Sendable`](/documentation/Swift/Sendable)

---

Copyright &copy; 2026 Apple Inc. All rights reserved. | [Terms of Use](https://www.apple.com/legal/internet-services/terms/site.html) | [Privacy Policy](https://www.apple.com/privacy/privacy-policy)