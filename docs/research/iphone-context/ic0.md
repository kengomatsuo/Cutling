# IC0 · The unknowns, on a device

Card IC0 of [the iPhone context plan](../../plans/iphone-context/README.md). Each item: what was found, how, and when.
Device on hand: the owner's iPhone 15 (iPhone15,4), iOS 27.2.1, over Wi-Fi with WebDriverAgent. It has no Action button
and no Apple Intelligence, so items 1 (Action button) and 6, 7 cannot be measured on it.

| # | Question | Answer | How, when |
|---|---|---|---|
| 1 | Take Screenshot passes the front app's picture to a Cutling intent (Action button, Back Tap, Control Center) | pending device run | |
| 2 | First-run question's words; Always Allow silences later runs | pending device run | |
| 3 | First read's time and memory in the share extension | Mac: 54 s and 81 s on the first two runs after a new language set, 0.1 to 0.5 s warm (Tests/PictureReader, 29 Nov 2026, load 50 to 120). Device pending | |
| 4 | Screenshot test on real screenshots and photos | On drawn pictures: chat, group, number, Tamil, address, order all `screenshot`; QR `code`; photo `photo`. A drawn shop page read as `photo` by the classifier alone, so a status-bar clock in the top band of a phone-shaped picture now also marks a screenshot | Tests/PictureReader |
| 5 | Name found by the band rule | Drawn chats: Budi Santoso found; "Budi, Sari & Lia" none; a number in the bar a phone, no name; Tamil none. A shop page's header (Nusa Market) was taken as a name until the rule also asked for a chat's own words (a status or handle under the name, or a message field's placeholder) | Tests/PictureReader |
| 6 | Model vision on an iPhone | not measurable: iPhone 15 has no Apple Intelligence | |
| 7 | Visual Intelligence placement | not measurable: iPhone 15 has no Visual Intelligence. Approval 8 says build only after a device shows it, so it is not built | |
| 8 | `documentIdentifier` between chats | pending device run | |
| 9 | Does the app tell the other person of a screenshot | Messages: no. WhatsApp: no for chats (View Once media blocks or is disputed). Instagram: only in vanish mode, per its Help Center. TikTok: no, per third-party reports only | web, 29 Nov 2026, sources below |
| 10 | A shortcut's result on iOS 17 and 18 | Apple's guidance: before iOS 26 a snippet is a static picture whose controls run no code, so Fill from Screenshot has a second action for iOS 17 to 25 that returns the card as a picture and a line naming the values; simulator capture pending | app-intents-whats-new-27, interactive-snippets |

Sources for item 9: [Instagram Help Center, vanish mode](https://help.instagram.com/iphone-app/3481837395194926),
[Android Authority on Instagram](https://www.androidauthority.com/instagram-notify-screenshots-3134432/),
[Android Authority on WhatsApp](https://www.androidauthority.com/whatsapp-notify-screenshot-3182013),
[ContentStudio on TikTok](https://contentstudio.io/blog/does-tiktok-notify-screenshots-screen-recordings).
