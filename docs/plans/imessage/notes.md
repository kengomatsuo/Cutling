# iMessage app research, source index (fetched 2026-11-29)

| # | URL | file | what to take |
|---|---|---|---|
| 1 | https://developer.apple.com/design/human-interface-guidelines/imessage-apps-and-stickers | sources/apple-hig-imessage.md | Compact for essentials, edit text only in expanded, icon sizes, 500 KB sticker limit. |
| 2 | https://developer.apple.com/documentation/messages | sources/apple-doc-messages.md | Framework capabilities, iOS 17 resizable-drawer gesture note, camera/mic usage keys. |
| 3 | https://developer.apple.com/documentation/messages/msconversation | sources/apple-doc-msconversation.md | insert* stage in the field, send* send directly. |
| 4 | https://developer.apple.com/documentation/messages/msconversation/insertattachment(_:withalternatefilename:completionhandler:) | sources/documentation_messages_msconversation_insertattachment___withalternatefilename_completionhandler__.txt | URL must be a file on the device, not sent until the user taps Send. |
| 5 | https://developer.apple.com/documentation/messages/msconversation/inserttext(_:completionhandler:) | sources/documentation_messages_msconversation_inserttext___completionhandler__.txt | insertText works only in the Messages context. |
| 6 | https://developer.apple.com/documentation/messages/adding-sticker-packs-and-imessage-apps-to-the-system-stickers-app-messages-camera-and-facetime | sources/apple-doc-adding-sticker-packs-and-imessage-apps-to-the-system-stickers-app-messages-camera-and-facetime.md | MSSupportedPresentationContexts values and what each context allows. |
| 7 | https://developer.apple.com/documentation/messages/msmessageerrorcode | sources/apple-doc-msmessageerrorcode.md | Error list incl. stickerFileImproperFileSize and apiUnavailableInPresentationContext. |
| 8 | https://developer.apple.com/documentation/messages/icecreambuilder-building-an-imessage-extension | sources/apple-doc-icecreambuilder.md | Compact replaces the keyboard; requestPresentationStyle(.expanded) from a button. |
| 9 | https://developer.apple.com/documentation/messages/msmessagesappviewcontroller | sources/apple-doc-msmessagesappviewcontroller.md | Lifecycle and presentation-style API surface. |
| 10 | https://developer.apple.com/app-store/imessage-app-submissions/ | sources/apple-imessage-app-submissions.txt | An iMessage extension ships inside an iOS app and lists with it. |
| 11 | https://developer.apple.com/forums/thread/50394 | sources/forum-50394-sticker-size.txt | 500 KB limit applies at runtime to insert(MSSticker), whole file. |
| 12 | https://developer.apple.com/forums/thread/49293 | sources/forum-49293-attach-audio.txt | insertAttachment accepts media types incl. audio. |
| 13 | https://medium.com/vishal-v-shekkar/imessage-app-sending-audio-files-81b2aabf09be | sources/medium-audio.txt | A file in the App Group container sent via insertAttachment; no app bubble. |
| 14 | https://developer.apple.com/forums/thread/52504 | sources/forum-52504-msmessage-size.txt | MSMessage URL length cap near 5114 chars. |
| 15 | https://developer.apple.com/forums/thread/61229 | sources/forum-61229-store-icon.txt | iMessage icon set required for archive validation. |
| 16 | https://developer.apple.com/forums/thread/739926 | sources/forum-739926-ios17-apps-vs-stickers.txt | iOS 17 shows Messages-context extensions behind More. |
| 17 | https://developer.apple.com/forums/thread/115259 | sources/forum-115259-ext-mem.txt | 120 MB EXC_RESOURCE example for an extension; no iMessage number. |
| 18 | https://developer.apple.com/forums/thread/775137 | sources/forum-775137-imessage-appgroup-prefs.txt | App Group defaults console warning is noise per DTS. |
| 19 | https://developer.apple.com/forums/thread/758827 | sources/forum-758827-sim-messages.txt | Erase simulator, open Messages once, new scheme, run. |
| 20 | https://developer.apple.com/forums/thread/748073 | sources/forum-748073-template-wont-load.txt | Run the container app scheme first. |
| 21 | https://developer.apple.com/forums/thread/797781 | sources/forum-797781-sim-ios186.txt | iOS 18.6 sim failure, FrontBoard unknown app. |
| 22 | https://developer.apple.com/forums/thread/740873 | sources/forum-740873-msmessage-sim-ios17.txt | Sending in the iOS 17 sim/device unreliable. |
| 23 | https://developer.apple.com/forums/thread/131382 | sources/forum-131382-debug.txt | Debugging iMessage apps on device is awkward. |
| 24 | https://support.apple.com/en-us/118278 | sources/apple-support-118278.txt | #images tap adds the GIF to the message, then Send. |
| 25 | https://apps.apple.com/us/app/giphy-the-gif-search-engine/id974748812 | sources/appstore-giphy.txt | GIPHY lists an iMessage extension; stickers are a separate app. |
| 26 | https://apps.apple.com/us/app/gif-keyboard/id917932200 | sources/appstore-gifkeyboard.txt | Tenor: hold to make sticker, double tap to favorite; mixes keyboard text. |
| 27 | https://apps.apple.com/us/app/gif-keyboard/id917932200 (screenshots) | sources/gifkb-iphone-contact.jpg | Search pinned at top, category tiles, chips over a masonry grid. |
| 28 | https://macrumors.com/guide/ios-26-messages-app | gated: search snippet only, page not opened | Liquid Glass redesign and plus-menu poll; nothing about extensions. |
