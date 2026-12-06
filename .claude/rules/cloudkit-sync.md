---
paths:
  - "Cutling/CloudKitSyncManager.swift"
  - "CutlingKeyboard/KeyboardSyncHelper.swift"
  - "CutlingShare/ShareView.swift"
  - "Cutling/Cutling.swift"
---

# CloudKit sync

- A new synced field is written by three record builders (`CloudKitSyncManager.record(for:)`, `KeyboardSyncHelper.buildRecord`, `ShareView.buildRecord`), read in `CloudKitSyncManager.cutling(from:)`, and merged through `Cutling.merging(remote:onto:)`, because a remote change replaces the whole struct and a record from an older build lacks the field. A release build writes a new field only once its switch in `CloudKitSchema` is flipped, after the field is deployed in the CloudKit Console's production schema, since production rejects a save carrying a field it does not know. Full account: [docs/formatting-plan.md](../../docs/formatting-plan.md)
