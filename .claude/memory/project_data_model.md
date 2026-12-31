---
name: Cutling data model, CutlingStore, and persistence
description: Core data model (Cutling, CutlingKind, InputTypeCategory, DeletedCutling), CutlingStore API, limits, image handling, Darwin notifications, app group storage
type: project
originSessionId: 7b3b13ec-cea4-497f-8624-63751b64c94b
---
## Core Models (Cutling.swift)

**CutlingKind:** `.text` | `.image`

**`Cutling` and `CutlingFolder`** (Codable, Identifiable, Hashable): the stored fields are in the structs themselves
- An image cutling's `value` is empty; `imageFilename` is a UUID.png in the shared Images directory
- A cutling names its folder by id (`folder`); deleting a folder moves its cutlings to the top
- `tintColor` defaults to brand teal #00BE86

**DeletedCutling** (soft-delete, 30-day retention):
- `cutling: Cutling`, `deletedAt: Date`
- `isPermanentlyExpired`, `daysRemaining`, `permanentDeletionDate`

**InputTypeCategory** (5 categories with NSDataDetector + NLTagger auto-detection): each one's content and keyboard types are in its `triggerKeys`

**Color palette:** the fifteen colors in `IconPickerView`; the Mac editor offers the twelve named in `Cutling.paletteKeys` (`Cutling/Mac/MacEditorParts.swift`)

## CutlingStore (@MainActor, ObservableObject)

**Limits (nonisolated static let):**
- `maxTextCutlings = 5000`, `maxImageCutlings = 500`, `maxTotalCutlings = 5500`
- `maxTextLength = 10_000` characters, `maxTotalTextCharacters = 5_000_000` across every text cutling
- `maxHistoryCutlings = 50`

**Persistence:**
- JSON files in the app group's `Lists/`: `cutlings.json`, `recently-deleted.json`, `history.json`, `folders.json`
- Settings in `UserDefaults(suiteName: "group.com.matsuokengo.Cutling")`
- Images directory in app group container (`containerURL/.../Images/`)

**Public API:**
- `load()`, `save()`, `add()`, `update()`, `delete()`, `duplicate()`
- `canAdd(CutlingKind) -> (allowed: Bool, reason: String?)`
- `sortCutlings(by:)`, `reverseCutlings()`, `moveCutlings(fromOffsets:toOffset:)`
- `purgeExpired()`, `schedulePurgeTimer()`
- `saveImageData(_:for:) -> String?`, `loadImageData(named:)`, `loadThumbnail(named:)`
- `findDuplicateImage(data:) -> Cutling?` (SHA256 hash comparison)
- `isTextTooLong(_:) -> Bool`

**#if MAIN_APP only:**
- `@Published var isSyncing`, `@Published var recentlyDeleted`
- `var syncManager: CloudKitSyncManager?`
- `restore()`, `permanentlyDelete()`, `emptyRecentlyDeleted()`, `purgeExpiredDeletions()`

**Darwin Notifications:**
- `"com.matsuokengo.Cutling.cutlingsChanged"` — posted on every `save()`, observed by all targets
- Enables cross-process sync between main app and keyboard extension

**Image Thumbnails (memory-efficient):**
- `loadThumbnail()` only reads the thumbnail file already made (NSCache, 30 items / 10MB); until it exists the result is nil and a placeholder shows
- `makeThumbnail()` and `writeThumbnail()` make it, 200px max, when the picture is stored
- Critical for keyboard extension memory limits

## App Group Storage Map

UserDefaults keys:
- `iCloudSyncEnabled`, `autoDetectInputTypes` (mirrored from Settings.bundle)
- `hasFullAccess` (keyboard), `keyboardPasteCount` (keyboard)
- `pendingControlAction` (widget intents → main app)

File system:
- `Lists/` — the cutling lists as JSON
- `Images/` — UUID-named .png files
- `CloudKitSync/SyncEngineState.json`, `RecordMetadata.json` (main app only)
