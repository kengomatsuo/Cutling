---
name: Cutling extension targets — keyboard, share, action, widgets, messages
description: Architecture and features of the extension targets (CutlingKeyboard, CutlingShare, CutlingAction, CutlingWidgetsExtension, CutlingMessages)
type: project
originSessionId: 7b3b13ec-cea4-497f-8624-63751b64c94b
---
## CutlingKeyboard (Keyboard Extension)

**Files:** `CutlingKeyboard/`

**Architecture:**
- `KeyboardViewController` (UIInputViewController) hosts SwiftUI `KeyboardView` via UIHostingController
- `KeyboardState` (Observable) bridges UIKit ↔ SwiftUI (return key type, full access, keyboard/content type)

**Layout (3 parts):**
1. Top row — only while it has something to say: a fill-in's bar, the unlock bar at the free limit, or the Full Access line
2. Cutling grid — a UICollectionView that reuses its cells (`CutlingKeyGrid.swift`), filtered by input type
3. Bottom row — backspace (with repeat), the globe where iOS asks for one, the add key (a menu: Add from Clipboard, Open Cutling), space, return

**Text vs Image handling:**
- Text: `textDocumentProxy.insertText()` (instant)
- Image: `UIPasteboard.general.setData(...)` with the file's own bytes, never a decoded `UIImage`, which runs the extension out of memory (requires full access, shows lock icon otherwise)

**Special features:**
- InstantPress modifier (lights on touch-down, read from UIKit in `KeyTouchSurface.swift`)
- BackspaceRepeat (500ms delay → char-by-char 100ms → word-by-word after 2.0s)
- Key click through `UIDevice.playInputClick()` + haptics
- Input type awareness — suggests cutlings matching active keyboard type
- Memory-constrained: thumbnails only (200px), NSCache eviction
- Lightweight CloudKit sync via `KeyboardSyncHelper` (direct CKRecord saves, no CKSyncEngine)

**Sizing:** `KeyStyle.keyHeight`; grid height scales with size class.

## CutlingShare (Share Extension)

**Files:** `CutlingShare/`

**ShareViewController:** UIViewController hosting SwiftUI ShareView via UIHostingController. Passes `extensionContext` and dismiss callback.

**ShareView (SwiftUI Form):**
- Extracts shared content from `NSExtensionContext.inputItems` via `NSItemProvider`
- Supports 3 types: `.text(String)`, `.url(URL)`, `.image(Data)`
- Priority order: Cutling's own type → image → URL → RTF → the iOS 17 fallback (`SharedFallback`) → plain text
- Full editing: name, icon picker, color palette, input type suggestions (for text/URL), expiration
- Limit enforcement via `store.canAdd()`, duplicate image detection
- Image data conversion: URL → Data, UIImage → pngData, raw Data

**Info.plist activation rules:** text, 25 images max, 25 URLs max (dictionary form, not TRUEPREDICATE).

## CutlingAction (Action Extension)

**Files:** `CutlingAction/`

Shows `FillACutlingView`: reads the shared text or screenshot on the device and lists the cutlings whose blanks the found values fill, each with Copy. Appears in the "Actions" row of the share sheet instead of the "Share" row. Same `NSExtensionActivationRule` configuration.

## CutlingWidgetsExtension (Widget Extension)

**Files:** `CutlingWidgetsBundle.swift`, `AddFromClipboardControl.swift`, `NewTextCutlingControl.swift`, `NewImageCutlingControl.swift`

**3 ControlWidget structs (iOS 18+):**
1. `AddFromClipboardControl` — `ControlWidgetButton` + `OpenCutlingIntent(target: .addFromClipboard)` (opens app)
2. `NewTextCutlingControl` — `ControlWidgetButton` + `OpenCutlingIntent(target: .newText)` (opens app)
3. `NewImageCutlingControl` — `ControlWidgetButton` + `OpenCutlingIntent(target: .newImage)` (opens app)

**AppIntents (shared with main app):**
- `AddFromClipboardIntent: AppIntent` — opens the app and sets `pendingControlAction` to `addFromClipboard`; `MainContentView` reads the clipboard
- `OpenCutlingIntent: OpenIntent` — sets `pendingControlAction` in group UserDefaults, main app reads on foreground
- `CutlingScreen: AppEnum` — `.newText`, `.newImage`, `.addFromClipboard` (target parameter for OpenCutlingIntent)

**Communication:** Widget → App via `pendingControlAction` key in shared UserDefaults. App reads and clears in `handlePendingControlAction()`, `MainContentView` for `addFromClipboard`.

## CutlingMessages (iMessage Extension)

**Files:** `MessagesViewController.swift`, `MessagesPage.swift`, `MessagesModel.swift`, `MessagesFill.swift`
