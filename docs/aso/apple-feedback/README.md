# Feedback Assistant requests for custom keyboards

Eight requests to Apple, ranked by how much each would change things for Cutling's users. Each file is a ready draft: paste the Title, choose **Developer Technologies & SDKs**, platform **iOS**, technology **UIKit** (the iOS & iPadOS topic has no UIKit area), **Type: Suggestion**, and paste the Description. Every claim is sourced in `research.md`; anything unproven is marked GUESS.

Filed 2026-11-30 (Developer Technologies & SDKs > iOS > UIKit > Suggestion; details in `research.md`):

- 01 insert images and files: FB25788606
- 02 deliver without Full Access: FB25788625
- 03 accepted content types: FB25788642
- 04 attributed text and Genmoji: FB25788662
- 05 open containing app: FB25788687
- 06 phone-pad fields: FB25788708
- 07 memory limit: FB25788726
- 08 conversation context: FB25788746
- 09 keyboard panel 17 pt strip (bug, duplicate of FB24460699): FB25793545

| Rank | Request | Who it helps | Draft |
|---|---|---|---|
| 1 | Insert an image, GIF or file into the field with one tap | Everyone with image snippets; removes copy, long-press, Paste | `01-insert-images-and-files.md` |
| 2 | Let a keyboard without Full Access hand over its own content | Users who keep Full Access off: today image and styled snippets do nothing for them | `02-deliver-without-full-access.md` |
| 3 | Tell the keyboard what the field accepts | Hides image keys where they can't work; needed by 1 | `03-accepted-content-types.md` |
| 4 | Insert formatted text and Genmoji | Formatted snippets (signatures, links, lists) keep their look | `04-attributed-text-and-genmoji.md` |
| 5 | Fill a saved reply from the conversation, with the person's permission | People who answer customers with saved replies: the name, order number and date fill themselves, as they do on the Mac | `08-conversation-context.md` |
| 6 | Open Cutling's app from the keyboard, without Full Access, and come back | `open(_:)` fails without Full Access on iOS 26+ (a `Link` still opened the app on the iOS 27.2 simulator) | `05-open-containing-app.md` |
| 7 | Show the keyboard in phone-number fields | Saved phone numbers where forms ask for them | `06-phone-pad-fields.md` |
| 8 | Document and expose the keyboard memory limit | Keyboard stops vanishing mid-typing; fewer guessed caps | `07-memory-limit.md` |

## What the research found

- Nothing asked for here exists yet. `UITextDocumentProxy` has not gained a method since iOS 13 (iOS 27.2 SDK headers), Apple's UIKit change list for iOS 26, 27 and 27.x has no keyboard-extension item, and a DTS engineer wrote this month that he is "not aware of any later public API".
- The host side already has what's needed: `insertAttributedText` (iOS 12), `insertAdaptiveImageGlyph` (iOS 18, Genmoji) and `pasteConfiguration.acceptableTypeIdentifiers` (iOS 11). Apple's own keyboard inserts stickers, Memoji and Genmoji with them. The asks are mostly "forward these through the proxy".
- Android has done this since 2016 (Commit Content API), which gives Apple a proven shape.
- Draft 08 has a host side too: since iOS 18.4 a messaging or mail app hands the system keyboard the conversation for Smart Reply (`conversationContext`: participants' names, who the reply goes to, each message's text). Another developer's simulator test found a third-party keyboard gets `nil` (GUESS until we run it).
- iOS 26 made things worse: opening the containing app from a keyboard now fails without Full Access, and DTS asks for feedback where that "doesn't make sense". That is drafts 02 and 05.
- DTS (Quinn) advised in June 2026 that feedback describing the user's goal gets more traction than one asking for a mechanism, and that anything touching privacy should keep the host app's identity hidden. The drafts are written that way.

## Sending them

1. In Feedback Assistant, file each draft separately (one request per report gets routed better). Attach a screen recording for drafts 01, 02 and 05 from a device: the copy-then-paste steps, the no-Full-Access toast, and the dead Unlock link. Draft 08 has no clip yet; its foot lists what to check and film before it goes.
2. Post each FB number in `research.md` so later drafts can cite them, and in the matching Developer Forums thread (812091, 826851) so other keyboard developers can file duplicates.
3. Stronger route for drafts 01, 03 and 04 in the EU: Apple's DMA interoperability request (Feedback Assistant form `interop`). It applies to features "used by Apple's own services", which the system keyboard's sticker and Genmoji insertion is, and it comes with deadlines (eligibility answer in 20 working days, release within 24 months if accepted). Whether Cutling qualifies as an EU developer by selling on EU storefronts is not defined on Apple's page (GUESS: yes). Draft 08 may fit the same test, since the system keyboard is given the conversation for Smart Reply (GUESS: a request that touches other people's messages may be judged differently). This is the owner's call; the drafts can be reused as the request text.

## Considered and left out

- Haptics without Full Access: no source confirms the limit (GUESS only).
- Typing into password fields: excluded by design, and asking for it reads as asking for passwords.
- Knowing the host app: Cutling doesn't need it; FB22247647 already tracks it. Draft 08 is a different request: who the reply goes to and what was said, with the host left unnamed.
- Microphone, keyboard background colour, the iOS 27 17-point gap bug: real, but not Cutling's problems.
