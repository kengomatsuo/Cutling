# Feedback draft 08: Let a keyboard fill a saved reply from the conversation, with the person's permission

**Title:** Custom keyboards need a way, granted by the person, to fill a saved reply with the recipient's name and details from the conversation, which the system keyboard already receives for Smart Reply

**Area:** Keyboard / UIKit
**Type:** Suggestion

## Description

**What people want.** I answer customers from my phone with the same few replies, such as "Hi Sari, your order A-20481 ships on 3 December." Only the name, the order number and the date change. The name is at the top of the chat and the number is in the message I'm answering. When I tap that reply on my snippet keyboard I want those filled in for me, and I'm willing to switch that on for the keyboard I chose.

**What happens today.** A keyboard sees the one field it types into. `UITextDocumentProxy` gives the text before and after the cursor, the selection and the field's traits (iOS 27.2 SDK, `UIInputViewController.h`). `textContentType` says what the field itself expects, a name or a tracking number, and nothing about the conversation above it. A share or action extension gets only the items the host hands over; `NSExtensionContext.intent` describes a conversation in the extension's own app.

The host side is already there. Since iOS 18.4 a messaging or mail app sets `conversationContext` on its text field, and "the keyboard uses this context" for Smart Reply: the participants' names, which of them the reply goes to, and the text of each message (`UIConversationContext`; "Adopting Smart Reply in your messaging or email app"). Third-party keyboards don't receive it. On the iOS 27.2 simulator a test field set a `UIMessageConversationContext` with three participants and recent messages, and Cutling's keyboard read `textDocumentProxy.conversationContext` as `nil` every time it appeared and on every text change (29 readings, 0 participants, 0 entries); another developer saw the same.

**Our case.** Cutling is a snippet keyboard whose saved replies can have blanks for a name, a date, an order number or an amount. On the Mac we fill them from the window in front once the person has said yes: the direct download reads the window's text through Accessibility (in Mail, the To field, subject and body), and the App Store build takes one picture of the window and reads it on the device with Vision. On iPhone the keyboard knows today's date and the word typed just before the reply was tapped. For anything else the person has to:

1. long-press the customer's message and copy it, or take a screenshot of the chat,
2. tap Look in Copied Text on the keyboard (needs Full Access), or share the message or screenshot to Cutling's action extension, copy the filled reply there and paste it back in the chat,
3. type the name by hand when it is only in the chat's title, which a copied message doesn't carry.

**Cost of the workaround.**
- A copy or a share before every reply, for something the screen already shows.
- It hands over more than the reply needs. A screenshot holds the whole screen and reading the clipboard takes Full Access, when the reply needs one name and the last message or two.
- Copying replaces whatever the person had on the clipboard.
- A picture can be read wrongly, and a chat list or sidebar in it holds other people's names and numbers.

**Apple already does this.**
- The system keyboard is given the conversation for Smart Reply, as above.
- A Message Filter extension is handed a message's sender and body. In exchange it "can't access the network directly" and "can't write data to containers shared with the containing app" (IdentityLookup), the same two limits a keyboard without Full Access has.
- `UIPasteControl` gives an app the clipboard only when the person taps it, with no prompt.
- In an iMessage app, `MSConversation` names the participants only as UUIDs scoped to that extension, and Messages draws the person's name where a caption says `$<UUID>`, so the extension places a name it never learns (GUESS: from a Stack Overflow answer, not run by us).

**Proposed API (one possible shape).** Either of these would do: a reduced copy of the conversation for a keyboard the person allowed, or values the system finds and draws itself.

```swift
extension UITextDocumentProxy {
    /// The conversation the host attached to this field (UITextInputTraits.conversationContext),
    /// reduced for a keyboard. nil unless the host set one and the person allowed this keyboard.
    var conversationSummary: UIConversationSummary? { get }
}

struct UIConversationSummary {
    /// Display names of the people the reply goes to. No handles, no identifiers.
    var recipientNames: [PersonNameComponents]
    /// The latest messages: text, date, and whether the person sent it.
    var recentEntries: [Entry]
}

extension UIInputViewController {
    /// A system-drawn row of values found in that conversation (the recipient's name, dates,
    /// tracking numbers, amounts). The keyboard receives a value only when the person taps it.
    func makeConversationValuesView(kinds: Set<UIConversationValueKind>) -> UIView
}
```

- Apps that set a context today did so for Apple's keyboard, so a flag on the context should say whether other keyboards may have it (GUESS at the default). An app that sets no context shares nothing.
- The person decides per keyboard: a switch in Settings beside Allow Full Access, off by default, or a prompt the first time (GUESS at the form).
- The host stays unnamed. The summary carries display names and message text, with no bundle identifier, no phone numbers or addresses, and no `threadIdentifier`, which is persistent and would let a keyboard recognise a conversation. This is a different request from FB22247647, which asks to identify the host app. Cutling doesn't need to know which app it is in.
- A keyboard without Full Access has no network and cannot write to its shared container, so what it reads cannot leave the device. Apple could give the summary only to those keyboards and the system-drawn row to all of them (GUESS at where Apple would draw the line).
- The system-drawn row is what Android 11 does for autofill: suggestions appear in the keyboard's strip and are "hidden from the IME until the user selects one".
- For a share or action extension, the same summary on `NSExtensionContext` when the sheet is opened on a message, so the action knows who wrote the text it was given.

**Related.**
- https://developer.apple.com/documentation/uikit/uiconversationcontext
- https://developer.apple.com/documentation/uikit/adopting-smart-reply-in-your-messaging-or-email-app
- https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering
- https://developer.android.com/identity/autofill/ime-autofill
- The other developer's test: https://github.com/helalaou/StepWrite/blob/main/keyboard/README.md
- FB22247647 (identify the host app) is not this request. We describe the goal and keep the host hidden, as DTS advised in https://developer.apple.com/forums/thread/826851.
- No FB number found for this request (GUESS that none is public: the forum search could not be run, see below).
- Draft 02 (what a keyboard without Full Access may do)

## Before sending (not part of the report)

- **The nil test is run on the simulator** (iOS 27.2, 29 readings, all nil; `SmartFillInUITests/testConversationContextInTestField`, log `~/Downloads/Claude/cutling-smart-fill-ins/built/ios27-iphone-r3/`). Repeat it once on a device in Messages before sending, since a simulator has no Messages account.
- **Match "Our case" to what has shipped.** `docs/plans/smart-fill-ins/built.md` lists the Mac readers (SF4, SF5) and the iPhone keyboard and action extension (SF7, SF8) as partly done, and the iPhone two as compiled but not run. The paragraph is in the present tense, so send it after they ship or change "does" to "will".
- **Film it.** No clip exists. Two would carry the report: the Mac picker filling a name from Mail's To field in one step, and the same reply on iPhone through copy and Look in Copied Text.
- **Search the forums in a browser** for `UIConversationContext` and `conversationContext keyboard`. Apple's forum pages answer scripted requests with a verification page, so this was not done. If a thread or FB number turns up, add it under Related and file this as a duplicate of it.
- **Confirm or drop the `$<UUID>` line.** It rests on a search summary of Stack Overflow 38864157 and on WWDC16 session 224, whose page has no transcript.
