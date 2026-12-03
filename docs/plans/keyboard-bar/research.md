# Where keyboards put an occasional action (looked at 2026-11-29)

Read for the keyboard-bar design in [README.md](README.md). Each row says what the product does, why it sits
there, how Cutling's keyboard differs today, and what the mocks take from it. Nothing was downloaded (a download
needs the owner's yes), so a row names its page or its file already in this repo; Mobbin rows link the screen.

| # | Reference | What it does | Why there | Cutling today | Taken into the mocks |
|---|---|---|---|---|---|
| R1 | Apple's keyboard, iOS 27 paste suggestion. `docs/research/fill-ins-press-feedback/macrumors_ios27_paste.html`, `paste_ios27_keyboard_paste.html` | "Paste from Safari" shows in the bar above the keys only after something was copied; otherwise the bar holds word suggestions. | The top bar is for what fits this moment. It is never a fixed button. | The top row holds one fixed button, shown whether or not anything was copied. | The top row shows only when it has something to say (hand-off, Full Access needed, a fill-in). A clip offer on every copy was rejected: people copy all day, and a row that comes and goes moves every key under the thumb. |
| R2 | Apple's keyboard, bottom row: 123, emoji, space, return (every system-keyboard screen on Mobbin, for example [Notion](https://mobbin.com/screens/e1f4852b-5b5c-4f70-858d-bb024afd4dc2), [Craft](https://mobbin.com/screens/785f23a5-1f7f-4928-a4c3-2f50baed5452)) | Two small keys, a space bar, a wide return. The small keys are the ones used now and then. | Fixed keys live at the bottom, in the thumb's reach, and never move. | Delete, space, return: one small key. | The Add key is a second small key beside delete, so the row has Apple's own outline. |
| R3 | Apple's emoji keyboard, Add Stickers. [Apple Support: Add emoji, Memoji, and stickers](https://support.apple.com/guide/iphone/add-emoji-memoji-and-stickers-iph69df21ec5/ios) | "Switch to the emoji keyboard, open the Stickers menu, and tap the Add Stickers button": the add control sits inside the collection it adds to. | Adding is rare next to sending; it does not earn a row of its own. | Add from Clipboard has the widest target on the keyboard. | Alternative A: the add key as the grid's first key. |
| R4 | Apple Messages, the + beside the field (in `docs/plans/pinning/mocks/base/phone-keyboard.png`); [ChatGPT's +](https://mobbin.com/screens/7c2617c6-d57b-4d95-ac9b-ad89041bf114) | A + opens a short list of labelled things to add. | One glyph cannot name several actions; the list names them, and a tap on + alone changes nothing. | A tap on the bar saves at once. | The Add key opens a two-line menu, so a first, curious tap saves nothing. |
| R5 | Apple Maps, Pinned (iOS 26). [Mobbin](https://mobbin.com/screens/87abb936-af75-4a64-8e0e-5185f23ad7ef) | Add and Edit are two small glyph buttons at the bottom of the list. | The list is the screen; its tools stay small and out of it. | The tool is larger than any item. | Same weight for the Add key: a 20 pt light glyph, like delete. |
| R6 | Raycast keyboard, Secondary Mode (a keyboard with no letter keys). `docs/research/fill-ins-keyboard-apis-sources/raycast_ios_keyboard.md`; picture `ios-secondary-mode.png` on manual.raycast.com | Space, delete and return in one bottom row; features are small round buttons beside the recent items; Create Snippet is inside Snippets and Search, one level down. In landscape its action row folds into a "Keyboard Actions" menu. | Recent items get the room; creating is one level away. | Cutling gives its one create action the top row. | A menu on a key is what the best keyboard of this shape already does. |
| R7 | Raycast keyboard, Full Access (same file, lines 39 to 41) | "When you tap one of these without Full Access, the keyboard explains why and shows Open Settings." | The permission is explained when the person reaches for what needs it. | "Enable Full Access for Clipboard" shows all the time for a permission the setup guide calls optional. | The line shows in the Add key's menu, and as the top row after an image cutling is tapped with Full Access off. |
| R8 | Gboard on Android. `docs/research/fill-ins-press-feedback/gboard_clipboard_help.html`; [9to5Google, 2020](https://9to5google.com/2020/05/20/gboard-android-clipboard-suggestions/) | The copied item appears above the keys "when you copy something" and replaces the shortcut buttons only then; the clipboard panel opens from a small glyph; touch and hold, then Pin, keeps an item. | Same as R1. Saving is a hold on the item, never a row. | iOS lets no keyboard see a copy until it is opened, so Cutling cannot list clips by itself. | The keyboard still saves only on a tap; it never reads the clipboard to preview it. |
| R9 | SwiftKey. [Microsoft Support](https://support.microsoft.com/en-us/swiftkey-keyboard/how-does-the-clipboard-work-with-microsoft-swiftkey-keyboard) | Clipboard opens from a toolbar glyph; "+ to add a new clip" is inside that panel. | As R6. | As R6. | As R6. |
| R10 | Paste Keyboard. [Paste Help](https://pasteapp.io/help/enable-and-use-paste-keyboard) (text only; the browser pane refused the site, so its pictures were not seen) | History and pinboards fill the keyboard; other actions are in a touch-and-hold menu on an item. Without Full Access it "shows its own Full Access instructions instead of your items". | Paste needs Full Access for everything. | Cutling types every text cutling without Full Access. | Cutling keeps typing with Full Access off and spends no row asking for it. |
| R11 | WhatsApp's GIF and sticker panel. [Mobbin](https://mobbin.com/screens/ca6c1964-0430-4786-bd17-ae692d67e532) | A panel that replaces the keyboard: grid on top, a strip of small glyphs along the bottom. | Same outline as Apple's emoji keyboard. | n/a | Supports R2. |

## What the market expects, and where the mocks go past it

A buyer of a snippet or clipboard keyboard expects the items to fill the keyboard and the tools to be small
glyphs or a hold on an item (R6, R8, R9, R10). Cutling's fixed top row is the odd one out. The mocks go past the
rivals in one place: with Full Access off, Paste shows instructions in place of the items and Raycast greys
features out; Cutling keeps every text cutling typing and asks only at the moment an image or the clipboard
needs it.

## Not proved here

- A menu opened by a tap on a key inside a keyboard extension. The keyboard already ships a touch-and-hold menu
  on Formatted keys (`CutlingKeyView.contextMenu`, since 1.6.0), which uses the same system menu, but no source
  found says a tap-opened menu presents correctly in a keyboard's window. The first card proves it on a device
  before anything else is built, and names the fallback.
- No usage numbers exist for either control. Nothing here says how often Add from Clipboard is tapped.
