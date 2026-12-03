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
  "identifier" : "/documentation/SwiftUI/View/searchDictationBehavior(_:)",
  "metadataVersion" : "0.1.0",
  "role" : "Instance Method",
  "symbol" : {
    "kind" : "Instance Method",
    "modules" : [
      "SwiftUI"
    ],
    "preciseIdentifier" : "s:7SwiftUI4ViewPAAE23searchDictationBehavioryQrAA09TextInputeF0VF"
  },
  "title" : "searchDictationBehavior(_:)"
}
-->

# searchDictationBehavior(_:)

Configures the dictation behavior for any search fields configured
by the searchable modifier.

```
nonisolated func searchDictationBehavior(_ dictationBehavior: TextInputDictationBehavior) -> some View
```

## Discussion

By default, search fields on visionOS will automatically start
dictation when looking at the dictation button in the search field.
You can change this behavior by providing a value of
[`preventDictation`](/documentation/SwiftUI/TextInputDictationBehavior/preventDictation) to this modifier.

See the [`TextInputDictationBehavior`](/documentation/SwiftUI/TextInputDictationBehavior) type for more information
on the available dictation behaviors.

---

Copyright &copy; 2026 Apple Inc. All rights reserved. | [Terms of Use](https://www.apple.com/legal/internet-services/terms/site.html) | [Privacy Policy](https://www.apple.com/privacy/privacy-policy)