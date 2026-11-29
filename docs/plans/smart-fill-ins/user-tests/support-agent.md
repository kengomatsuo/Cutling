# Smart fill-ins: support agent read-through (Berlin, Gmail + Slack, iPhone, IT-managed work Mac)

I looked at each picture in order, as I would meet it on my own devices. I have not seen this app before.

## 01 Mac - reply to an email

I'm replying to a customer, Sari, about order A-20481. The picker opens over my Mail reply with "Name" and "Order number" already filled, and a dashed line shows the values came from the email. Return pastes. Honestly this is the feature I'd use 40 times a day. It saves typing, and the line "From Mail · Re: Where is my order?" tells me where the value came from.

What I don't trust: the picker has read my whole Mail window. That window holds the customer's email, and it may also hold other customers' threads behind it. I need to know it reads only the front window and not my other open mail. The sentence "nothing was typed" is reassuring, but it only tells me about typing, not about what gets read.

Work Mac: no yet. The Mail reading is the same permission the app asks for in every window, and IT would ask me where that text goes. I want the answer in writing first.

## 02 Mac - reply in WhatsApp

Same flow from a WhatsApp chat. It takes the name from the top of the chat header and the order number from the customer's message. The caption "Only the conversation is read, never the list of other chats" is the line I'd quote back to IT. The dashed box around the chat area helps.

What I don't understand: "if WhatsApp shares its text, Cutling reads that; if it shares none, it reads a picture of the window." So sometimes it takes a picture of my screen. I did not expect a picture of the chat to be made silently, even if it's deleted afterwards.

Work Mac: no. WhatsApp on a work Mac is already a grey zone for us. Personal chat data sitting in a picture I did not ask for is exactly what our DPO would flag.

## 03 Mac - a date from the text

A helpdesk ticket says "next Friday". The Delivery date blank offers "Dec 4, 2026, Friday, next Friday" as the top choice. The rest of the list is Nov 29 Today, Nov 30 Tomorrow, Dec 6 In a Week, and the recent Nov 27.

This is the most useful picture for me. Today is Sunday 29 November, so next Friday is 4 December, and the screen says so with the words it came from. I trust that more than I'd trust a bare date.

What bothers me: "next Friday" is not always the Friday after this one. In German customer chats people say "nächsten Freitag" and mean the coming one, and sometimes they mean the one after. The blank is a date that goes to the courier. I'd still check it, every time.

Work Mac: yes for dates alone. A date from the page is not personal data by itself, and Today/Tomorrow/In a Week work without any permission. That's the easy one.

## 04 Mac - the first time (permission)

First fill-in asks "Fill blanks from the app in front?" with Not Now and Turn On. The second screen shows Accessibility needed, with a Grant button. The third shows an app that shares no text (WhatsApp), which asks for Screen Recording and says the picture is deleted at once.

I like that it asks in its own words and that Not Now means it won't ask again. I don't like that it stacks three separate permissions, and that the last one is macOS Screen Recording. On a Mac that IT manages, Screen Recording is a permission I expect to be refused. "Deleted at once" is a promise from the app, and I can't check it.

The line "Password fields are never read" is good. "Nothing is kept or sent" is a claim I'd need proven, not stated.

Work Mac: Turn On, no. Not Now, yes. Screen Recording, never on a work Mac. I would not click Allow on that sheet without IT.

## 05 Mac - nothing found, never read, off

Three quiet states: Nothing to suggest from Notes; Passwords is never read; and no line at all when the switch is off. The fill-in in the off state is identical to today's, and I like that. Nothing moves.

It's reassuring that password managers are on a Never Read list from the start. What I still want to know is whether that list is enforced by bundle ID, which I can't verify from here, or by what the window looks like.

It also says "Nothing to suggest from Notes" which means Notes was read. I didn't know Notes was being read until I saw this line. That's the moment I'd want it to ask.

Work Mac: the off state is fine. The quiet states are fine if IT agrees the reading happens at all.

## 06 Mac - when finding the name is slow

Numbers, dates, emails and phones are found by rules in under a second. A name in running text takes Apple's on-device model, 2 to 5 seconds, and it says "Finding the name..." while I can keep typing. After 8 seconds, or without Apple Intelligence, the row quietly goes away.

This is honest. It tells me which part is guesswork: the name. I'd trust order numbers far more than names. A name is the first thing that could go to the wrong customer, and here the name row fills in after I've maybe already typed something.

Work Mac: the timing picture is fine. The risk is in the name. I'd want the name row to never auto-fill a field I haven't touched yet.

## 07 Mac - dark

The same states in dark mode: filled from Mail, the order number with its sentence, and nothing found. It's readable and the green marks stay clear. Nothing to add beyond that it looks like the rest of macOS.

Work Mac: no concern from the look. Same answer as the earlier pictures for the reading itself.

## 08 iPhone keyboard - dates

On the iPhone, a Date blank adds Today, Tomorrow and In a Week to the keyboard bar, and the clock's dates come first. The last frame shows "Tomorrow" tapped and the bar showing "Nov 30, 2026" with the green key that inserts it. No permission and no Full Access needed, the picture says.

This is the picture I'd be happiest to see on my phone. The keys are Cutling's own, the bar shows the date as it will be typed, and nothing else on the keyboard changes.

Work phone: yes. It needs nothing more than the keyboard I already use, and it is only dates.

## 09 iPhone keyboard - copied message

I long-press a customer's message, tap Copy, and then the keyboard offers "A-20517" with a tick, already in the sentence, and a green key. The text above the bar says "...I've checked order Order number: it left...", so I see where the blank is.

Here is what I'm worried about. On iPhone the keyboard only sees the text field it types into, so Cutling says the context is "what the person copies or shares." That means it reads whatever I copy, to find a number in it. And it "Needs Full Access, which Paste already uses." I have not agreed to Full Access for a keyboard on a phone I use for work. Full Access lets a keyboard reach the network. The picture says the reading is local, but the permission name alone would stop me.

Also, the thing I copied might be a password or an account number from another app. The keyboard would then offer it. That is not what I want shown on a bar in front of the customer.

Work phone: no, for Full Access. I'd need to see the keyboard run with Full Access off, or IT would need to show me the network traffic.

## 10 iPhone - share text, Fill a Cutling

I select the customer's text, tap Share, and pick "Fill a Cutling" from the share sheet. The sheet shows "Found in What You Shared: Sari, A-20481", then the matching cuttings (Order shipped, Refund sent, Move delivery) with Copy buttons. Then I paste the finished reply into Mail.

This is the cleanest flow in the set, because I chose what to share. The picture says "Also offered in the Cutling keyboard for the next 10 minutes." That's the part I'd want explained: where the text is kept in those 10 minutes, and whether it is ever written to disk. "Then forgotten" is what the settings page says. I'd want that proved.

The share-sheet entry "Fill a Cutling" next to "Add to Cutling" with the same job is confusing to me. I'd tap the wrong one on a busy day.

The finished reply goes on the clipboard when I tap Copy. On a Mac and iPhone signed into the same Apple ID, Universal Clipboard might carry a customer's reply to another device. I'd want to know that is off, or that IT has checked it.

Work phone: yes for the share flow, after the 10-minute claim is explained. The share flow is the one I'd recommend if anyone asked me.

## 11 iPhone - from a screenshot

When text can't be selected (a chat header, a picture, a locked app), I take a screenshot, tap the thumbnail, tap Share, choose Fill a Cutling. It finds "Budi Santoso, A-20517, Dec 4, 2026" from the picture. Then in the chat, the keyboard offers Budi, Budi Santoso, Sarah, Alex Chen and Paste, with Budi ticked.

The screenshot itself is the thing I'd stop on. The screenshot stays in Photos, and if iCloud Photos is on, it goes to iCloud, whatever the app says about "the picture is not kept." The caption promises the picture of the text isn't kept, not the screenshot I took myself. The thumbnail in the first frame shows the whole chat, with a customer's name, on my phone.

The chat header name is a good example of why I'd never trust a name guess on its own. "Budi" is picked because it is the top of the chat, and I'd still need to check it against the message.

Work phone: no for screenshots. The screenshot is a copy of customer data that I'd have to delete by hand, and that's not something I can rely on.

## 12 iPhone keyboard - first time, nothing found

First time: a second green key, "Suggest from Copied Text", appears under Type with Your Keyboard, only when something was copied. Tapping it turns the setting on. After the tap, the key is gone and the found number, A-20517 with a tick, joins the chips.

Nothing found: the recent values and Paste, no message, no empty key. The share sheet says "Nothing here fits a blank" in one line.

I like this. Asking once, in place, with one key, is what I'd want. Nothing found looks exactly like today's keyboard. The problem is the first screen again: tapping the key turns on reading of copied text, and the wording doesn't say "this keyboard will read everything you copy, including things from other apps." I'd want that sentence on the key's own screen.

Work phone: the nothing-found state is fine. The first-time key I would leave off, for the reasons in 09.

## 13 iPhone app - fill-in sheet

Inside the app, the Move delivery card opens today's sheet. With suggestions, a Delivery date blank gets Today, Tomorrow, In a Week, and the chips row shows the same values. Tomorrow is tapped and the field and preview read Nov 30, 2026.

It's simple and I understand it. The preview with the highlighted date is what I'd check before Copy. The chips scroll off the screen at the edge, which is a small layout issue, not a privacy one.

Work phone: yes. It is the same as the keyboard dates, and nothing reads anything from another app here.

## 14 Settings - Mac and iPhone

Mac: Suggest from the App in Front, Read Windows That Share No Text (off), Suggest from Copied Text, Find Names with Apple Intelligence, and a Never Read list with Passwords, 1Password and Keychain Access. The sentences under each switch say what is read and that "Nothing is saved, and nothing leaves it."

iPhone: Suggest Dates, Suggest from Copied Text (needs Full Access, the sentence says), Suggest from What You Share (kept 10 minutes, "then forgotten"), and Find Names with Apple Intelligence.

This is the best page in the set. Every source has its own switch and its own sentence, in plain words. "Read Windows That Share No Text" is off by default, which is right. I'd still set everything to off on a managed Mac until IT says yes, because "nothing is saved, and nothing leaves it" is a claim, and I can't verify it from the settings page.

Work Mac: I'd leave Suggest from the App in Front off, Read Windows off, and Copied Text off. Dates and Find Names need a yes from IT.

Work phone: I'd leave Copied Text and What You Share off. Dates is fine.

## 15 Editor - a blank's kind

The blank editor has a new row: Suggest, set to Automatic, showing "Order Number" for a blank named Order number. The menu lists Name, Phone Number, Email, Address, Date, Order Number, Amount, and Nothing. The description says "Cutling offers a value of this kind when it finds one in what you are doing."

I like the Nothing option. A blank for a legal clause or a free-text reason should never get a suggestion, and I can set that myself. The Automatic default, however, decides by the blank's name, in the person's language. If someone names a blank "Ref" and Cutling guesses Order Number, I'd be sending the wrong number. I'd want to see what Automatic chose before it fills anything, which the row does show.

The examples in the menu are fake data (Sari, sari@example.com, Jl. Melati 5), which is fine.

Work phone and Mac: yes for the setting. Keep Automatic on order numbers and dates only, and set Nothing for anything that carries a name or an address in free text.

## What would make me turn it on, and what would keep it off

Turn it on, for dates and order numbers only, when:

- IT has seen the list of what is read (windows, text, screenshots, clipboard) and approved it in writing.
- The claim "nothing is saved, nothing leaves it" has been checked by IT on a test device with network traffic watched, not just stated in Settings.
- The 10-minute "What You Share" memory is shown to be in memory only, and not written to disk or synced.
- The Mac picker reads only the front window, and that is shown on a window with two customers open.
- A name guess never fills a field the person has not yet touched.

Keep it off, specifically:

- Screen Recording on a work Mac. Never.
- Full Access for the iPhone keyboard, until the keyboard is shown to work without it, or IT approves Full Access.
- Screenshots from iPhone, because the screenshot copy stays in Photos and iCloud.
- Copied-text suggestions on iPhone, because it reads anything I copy, including things that aren't the customer's.

The moment that matters most is the first fill-in prompt on the Mac. The Turn On button is shown inside the email I'm answering, with a customer's name next to it, and it reads the whole front window from then on. I'd want the explanation there, one sentence that names the windows it reads, that it is local, and where Not Now leaves things. I would only click Turn On after IT has said yes, and I'd click Not Now until then.

The second moment is the first time the keyboard offers "Suggest from Copied Text". That key appears as I'm copying a customer's message. I'd want the explanation on that key, before I tap it, in words that say it reads anything I copy.
