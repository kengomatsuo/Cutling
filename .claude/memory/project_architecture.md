---
name: Cutling project architecture and targets
description: Complete project structure — 8 targets, shared code strategy, compilation conditions, bundle IDs, entitlements, app group
type: project
originSessionId: 7b3b13ec-cea4-497f-8624-63751b64c94b
---
## What is Cutling

Cutling is a clipboard/snippet manager for iOS and macOS. Users save text and images as "cutlings" and access them via a custom keyboard, share extension, action extension, or Control Center widgets. iCloud sync keeps cutlings in sync across devices.

**Developer:** Kenneth Johannes Fang (kennethfang1000@gmail.com)
**Team ID:** PM3K35YS39
**App Group:** `group.com.matsuokengo.Cutling`

## Targets (8 total)

| Target | Type | Bundle ID | Compilation Flag |
|--------|------|-----------|------------------|
| Cutling | Main App | `com.matsuokengo.Cutling` | `MAIN_APP` |
| Cutling (Direct) | Mac app with Sparkle | `com.matsuokengo.Cutling` | `MAIN_APP DIRECT_BUILD` |
| CutlingKeyboard | Keyboard Extension | `com.matsuokengo.Cutling.CutlingKeyboard` | `KEYBOARD_EXTENSION` |
| CutlingShare | Share Extension | `com.matsuokengo.Cutling.CutlingShare` | `SHARE_EXTENSION` |
| CutlingAction | Action Extension | `com.matsuokengo.Cutling.CutlingAction` | `ACTION_EXTENSION` |
| CutlingWidgetsExtension | Widget Extension | `com.matsuokengo.Cutling.CutlingWidgets` | `WIDGET_EXTENSION` |
| CutlingMessages | iMessage Extension | `com.matsuokengo.Cutling.CutlingMessagesExtension` | `MESSAGES_EXTENSION` |
| CutlingUITests | UI Tests | `com.matsuokengo.CutlingUITests` | — |

## Shared Code (Target Membership)

| File | Main | Keyboard | Share | Action | Widgets | Messages |
|------|------|----------|-------|--------|---------|----------|
| `Cutling.swift` | Yes | Yes | Yes | Yes | Yes | Yes |
| `CutlingStore.swift` | Yes | Yes | Yes | Yes | Yes | Yes |
| `AddFromClipboardIntent.swift` | Yes | — | — | — | Yes | — |
| `OpenCutlingIntent.swift` | Yes | — | — | — | Yes | — |
| `ShareView.swift` | — | — | Yes | Yes | — | — |
| `ColorPaletteSection.swift` | Yes | — | Yes | Yes | — | — |
| `ExpirationPicker.swift` | Yes | — | Yes | Yes | — | — |
| `IconPickerView.swift` | Yes | — | Yes | Yes | — | — |
| `InputTypePickerSection.swift` | Yes | — | Yes | Yes | — | — |
| `ShortcutsSymbolCatalog.swift` | Yes | — | Yes | Yes | — | — |

## Conditional Compilation Pattern

Main-app-only code (iCloud sync, recently deleted, background tasks) is gated with `#if MAIN_APP`. Platform-specific code uses `#if os(iOS)` / `#if os(macOS)`.

## Entitlements

- **Main app:** CloudKit, iCloud Key-Value Store, App Groups, APS (push)
- **Keyboard / Share / Action:** CloudKit, App Groups, iCloud container
- **Widgets / Messages:** App Groups only

## Project Structure (Xcode 16 filesystem-synced groups)

Uses `fileSystemSynchronizedGroups` — .lproj directories and new files are auto-discovered by Xcode from the filesystem. No manual "Add Files" needed.

## No External Dependencies

Built entirely with Apple frameworks: SwiftUI, UIKit, CloudKit, WidgetKit, AppIntents, CryptoKit, NaturalLanguage, UniformTypeIdentifiers.
