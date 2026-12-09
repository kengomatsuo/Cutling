---
paths:
  - "Cutling/CloudKitSyncManager.swift"
  - "CutlingKeyboard/KeyboardSyncHelper.swift"
  - "CutlingShare/ShareView.swift"
  - "Cutling/Cutling.swift"
---

- A new synced field is written by all three record builders (`CloudKitSyncManager.record(for:)`, `KeyboardSyncHelper.buildRecord`, `ShareView.buildRecord`), read in `CloudKitSyncManager.cutling(from:)` and merged in `Cutling.merging(remote:onto:)`, since a record from an older build lacks it.
- A release build writes a new field only after the field is deployed to the CloudKit Console's production schema and its switch in `CloudKitSchema` is flipped: production rejects a save carrying a field it does not know.
