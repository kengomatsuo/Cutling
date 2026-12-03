# Public copy for "free to download, unlock once"

Card ASG240. Written 2026-11-26 for the switch on **2026-12-10** ([rollout.md](rollout.md)). English only; the
other languages are written from the meaning lines given here for `web/_generator/INTENT.md` and
`docs/aso/description-intent.md`, as the house rule for this site requires. Nothing here has been applied.

Each entry gives the file, the key or line, the current text, the new text, and why the new text works. A string in
`code` is exact: copy it as written.

## What the copy rests on

These are facts read from the code, and promises the app has to keep for the copy to stay true.

- **Free:** 5 cutlings in all, text or images (`Unlock.freeLimit`, `Cutling/CutlingStore.swift`). Everything else
  works in the free app: the keyboard, the Mac app, iCloud sync, formatting, images. Several lines below say "every
  feature". If the build ever puts a feature behind the purchase, those lines have to change.
- **The unlock:** one non-consumable purchase, `com.matsuokengo.Cutling.unlock`, US $4.99, covering iPhone, iPad and
  Mac on the same Apple Account.
- **Never "unlimited":** an unlocked copy still stops at 5,000 text and 500 image cutlings (`maxTextCutlings`,
  `maxImageCutlings`, kept low so the keyboard stays inside its memory limit). The site prints those caps in its feature
  cards, so "unlimited" would contradict the site's own pages and would be a false claim on the store page (guideline
  2.3.1). The copy says "more", or gives the caps where the reader is asking for numbers.
- **One ask:** the home page promises that Cutling asks you to unlock only when you try to save more than 5. So the app
  shows no banners, badges or launch prompts about the unlock. A Restore Purchases row in Settings is fine.
- **Earlier buyers:** any copy acquired before 2026-12-10 stays unlocked.
- **The direct-download Mac build has no limit.** The copy keeps calling it "a free direct download" and never
  mentions its limit. App Store text never mentions it at all (guideline 3.1.1(a)).

## One name for each thing

- The free tier: "free for 5 cutlings", or "the free app keeps 5 cutlings".
- The purchase: "unlock Cutling once" as a verb, "the one-time unlock" as a noun, and **Unlock Cutling** as the
  in-app purchase's name. These are the app's own words ("Unlock Cutling once to save as many as you like."). The
  house marketing guide lists "unlock" as hype, but here it names a real purchase and the button that makes it, so it
  stays.
- App Store text says "snippets", the word the descriptions already use, where the site says "cutlings".
- The US price, $4.99, appears only on the English-only US pages and in llms.txt, from one constant. It never appears
  in a translated string, store text or a screenshot.

## Rules that shaped it

- Guideline 2.3.7 bans prices and terms in names, subtitles, screenshots and previews. So the subtitles stay as they
  are, and the frame words below avoid both the price and the word "free".
- Apple's product page guide: "avoid including specific prices in your app description". So the descriptions give
  no $4.99.
- Guideline 2.3.2 says the description and screenshots must "clearly indicate whether any featured items ... require
  additional purchases". That is what the new "Free for 5 snippets" block in each description does, and the frame
  words below too.
- Guideline 2.3.1(a) bans "promoting a false price, whether within or outside of the App Store". So nothing may say
  "free" before 10 December, or "$4.99, paid once" after it. Everything switches on the same day.
- Guideline 2.3.12: What's New has to describe the change, so a release-notes paragraph is included below.
- Apple suggests promotional text for news "such as limited-time sales". "Now free to download" is that kind of news.
- In what customers have written, the risk is a one-star review calling this a "paid app disguised as free" (PastePal),
  and the opening is people who wanted to try a few items before paying (another PastePal review: "Required me to pay
  to paste"). So the 5-cutling limit is stated wherever "free" appears. The selling point is that the free app holds
  back nothing but the count, where PastePal charges before you can paste, Clipboard++ charges for sync and Raycast
  for longer history.

## Switch day: how to apply it

- The validator makes all 60 translation files carry the same keys. If only the English values change, the other 55
  languages keep saying "no in-app purchases" after 10 December. So either write each changed key as `<key>_live` in
  all 60 files and map it to a `free-unlock` feature in `live.py` (as `faq_a15_live` is done), then flip
  `LIVE_FEATURES["free-unlock"]` on the day; or keep every change in one commit that lands on the day.
- Add `"FREE_CUTLINGS": 5` to `LIVE_CAPS` in `live.py`. Add `{{FREE_CUTLINGS}}` to `CAP_TOKENS`, and to
  `MUST_CONTAIN` for each key below that uses it, in `validate_translations.py`. Add a constant `UNLOCK_USD = "4.99"`
  beside it. The iTunes lookup returns only the app's own price, and from 10 December that will read 0.00, so today's
  `price_cell` would print "One-time purchase, $0.00 in the US store".
- Templates, `generate.py` and `ai_facts.py` change in that same commit.

---

## 1. Website strings

Each new text is the same in `en-US`, `en-GB`, `en-AU`, `en-CA` and `en-IN` (none of the new words is spelled
differently between them). The validator bans em dashes and middots in English, and none is used.

### `why_paid_title` (home, pricing section heading)

- Current: `Why Cutling Is a Paid App`
- New: `Free for {{FREE_CUTLINGS}} cutlings, paid once for more`
- Why: the heading now answers the reader's first price question with the two facts, the free limit and the one
  payment. The old heading asked why the app costs money, a question with no short answer now.
- INTENT.md: heading of the pricing section: Cutling is free for the given number of cutlings, and one payment buys
  more. Sentence case. Section title becomes "Front page — what it costs".

### `why_paid_emphasis`

- Current: `No ads. No tracking. No subscriptions. No in-app purchases.`
- New: `No subscription. No ads. No account. No tracking.`
- Why: "No in-app purchases" stops being true on 10 December. "No account" is true and answers the complaint about
  apps that make you sign up first. Subscription goes first because it is what readers complain about most: 19 of
  the quotes in the customer research.
- INTENT.md: one emphasised line of four flat denials: no subscription, no ads, no account, no tracking. Clipped, in
  your language's own idiom for such a list.

### `why_paid_p1`

- Current: `Pay once, own it forever. That's it. Buy on iPhone or iPad and the Mac app is included at no extra cost through universal purchase. You can also always download the Mac app free directly from this site.`
- New: `Download Cutling free and keep {{FREE_CUTLINGS}} cutlings: room for your address, bank details, email signature, phone number and the reply you send most. When you need more, unlock Cutling once, and that one purchase covers your iPhone, iPad and Mac on the same Apple Account. The Mac app is also a free direct download from this site.`
- Why: it lists what five cutlings hold, using the reader's own things, so the limit reads as enough for real use and
  not as a teaser. It also says the one purchase covers all three devices, which answers "couldn't find the option to
  buy a lifetime ... for both".
- INTENT.md: download it free and keep the free number of cutlings; name as many everyday things as that number (an
  address, bank details, an email signature, a phone number, the reply you send most). For more, unlock Cutling once,
  and that single purchase covers iPhone, iPad and Mac on the same Apple Account. The Mac app can also be downloaded
  free directly from this website. Use the app's own word for "unlock" in your language.

### `why_paid_p2`

- Unchanged: `Cutling has no servers to maintain and no database of your data. ...`
- Why: still true, and it still explains why a single payment is enough to keep the app going.

### `why_paid_p3`

- Current: `No upsells, no &ldquo;premium&rdquo; tiers, no prompts asking you to upgrade. You get the complete app from day one.`
- New: `The free app is the whole app. The keyboard, the Mac app, iCloud sync, formatting and images all work from your first cutling, and Cutling asks you to unlock only when you go past {{FREE_CUTLINGS}}. If you paid for Cutling before it went free, it's already unlocked.`
- Why: three of the old promises stop being true (no upsell, no tier, no upgrade prompt). It keeps the two that hold:
  only the count is held back, and there is one ask, at the cutling after the free limit. It also tells earlier buyers
  in one sentence that they keep everything.
- INTENT.md: the free app is the whole app: the keyboard, the Mac app, iCloud sync, formatting and images work from
  the first cutling. Cutling asks you to unlock only when you try to save more than the free number. Anyone who paid
  for Cutling before it became free already has it unlocked. Drop the old quoted word premium.

### `pain2_a` (home, "What Cutling fixes")

- `pain2_q` unchanged: `Paying every year for a clipboard app`
- Current: `Cutling is paid once. There is no subscription and nothing to buy inside the app, and the Mac app comes with the same purchase.`
- New: `Cutling has no subscription. It's free for {{FREE_CUTLINGS}} cutlings, and one purchase unlocks more for good, on your iPhone, iPad and Mac together.`
- Why: the pain is a yearly bill, so the answer opens with "no subscription". Then it gives the free limit and the
  single payment that lasts. "Nothing to buy inside the app" is gone because it stops being true.
- INTENT.md: Cutling has no subscription. It is free for the free number of cutlings, and one purchase unlocks more
  for good, on iPhone, iPad and Mac together.

### `faq_q8` and `faq_a8` (FAQ page; also its FAQPage structured data)

- Current question: `Is there a subscription or in-app purchases?`
- New question: `Is Cutling free? Is there a subscription?`
- Current answer: `No. Cutling is a one-time purchase. No subscriptions, no in-app purchases, no ads. Pay once and own it forever.`
- New answer: `Cutling is free to download, with every feature, for up to {{FREE_CUTLINGS}} cutlings. To save more, you unlock Cutling once with a single in-app purchase, and the App Store shows its price in your currency. The unlock covers every iPhone, iPad and Mac signed in to your Apple Account. There is no subscription and there are no ads. If you bought Cutling before it was free, it's already unlocked.`
- Why: "Is Cutling free" is the question a free download draws, and the FAQ's structured data puts it in search results
  exactly as written. The answer names the in-app purchase openly. It gives no price, because the string is read in 59
  languages and dozens of currencies. And it settles an earlier buyer's worry in one sentence.
- INTENT.md: question: is Cutling free, and is there a subscription? Answer: free to download, with every feature, up
  to the free number of cutlings; to save more you unlock it once with a single in-app purchase, whose price the App
  Store shows in your currency; it covers every iPhone, iPad and Mac on your Apple Account; no subscription, no ads;
  anyone who bought it before it became free already has it unlocked. Never write a price.

### `faq_a6` (FAQ, limits)

- `faq_q6` unchanged: `Are there limits on how many cutlings I can save?`
- Current: `You can save up to {{MAX_TEXT_CUTLINGS}} text cutlings and {{MAX_IMAGE_CUTLINGS}} image cutlings. Text cutlings support up to 1,000 characters each.`
- New: `The free app keeps {{FREE_CUTLINGS}} cutlings, text or images. Once you unlock Cutling, you can save up to {{MAX_TEXT_CUTLINGS}} text cutlings and {{MAX_IMAGE_CUTLINGS}} image cutlings. Text cutlings support up to 1,000 characters each.`
- Why: the answer about limits has to start with the limit a new user hits first. The unlocked caps stay as tokens. The
  llms.txt "Limits" line reads this string, so it changes with it.
- Keep "1,000" in it: `fill_caps` (`generate.py:138`) finds each language's thousands separator by matching
  `1(\D?)000` in this string. The 2.0 app actually allows 10,000 characters, so the "1,000" is out of date, but writing
  "10,000" makes that match fail and every language falls back to a comma. If you fix the character count, change the
  regex at the same time.
- INTENT.md: the free app keeps the free number of cutlings, text or images; once Cutling is unlocked, up to the two
  caps; each text cutling holds up to 1,000 characters.

### `terms_effective`

- Current: `Effective: July 1, 2026`
- New: `Effective: December 10, 2026` (the date format each English file already uses)
- Why: `terms_changes_text` promises a new effective date when the terms change materially, and a new payment model is
  a material change.

### `terms_payment_text`

- `terms_payment_title` unchanged: `Payment`
- Current: `Cutling is a one-time purchase. There are no subscriptions, no in-app purchases, and no recurring charges. Refunds for App Store purchases are handled by Apple under its policies.`
- New: `Cutling is free to download. One optional in-app purchase, paid once, lets you save more than {{FREE_CUTLINGS}} cutlings on the devices signed in to your Apple Account. There are no subscriptions and no recurring charges. Copies of Cutling bought before it became free are already unlocked. Refunds for App Store purchases are handled by Apple under its policies.`
- Why: it states the model in contract terms: a free download, one optional purchase that never recurs, what that
  purchase gives, and that earlier buyers keep it. The refund sentence stays.
- INTENT.md: Cutling is free to download; one optional in-app purchase, paid once, lets you save more than the free
  number of cutlings on the devices on your Apple Account; no subscriptions, no recurring charges; copies bought before
  it became free are already unlocked; Apple handles App Store refunds under its policies.

### New key, recommended: `hero_price_line`

- Where: a second `<p class="platform-line">{{hero_price_line}}</p>` under the hero's download buttons in
  `templates/index.html`, after the existing `{{feature_devices_title}}` line.
- New: `Free for {{FREE_CUTLINGS}} cutlings. One-time unlock for more.`
- Why: this is the one place a visitor decides, and today nothing there says what pressing the button costs. The
  house marketing guide puts the price of pressing right beside the button ("7-day free trial · From $15/month" on
  Fathom's page). It is two sentences because the validator bans a middot in English.
- It changes a screen: check the hero in phone and tablet screenshots against the current one before deploying.
- INTENT.md: a short line under the download buttons: free for the free number of cutlings, and a single payment for
  more. No price. No more than about 50 characters, because it sits under the buttons on a phone.

### INTENT.md, the product paragraph (lines 22 to 25)

- Current: `It costs money once. There are no ads, no subscription, no in-app purchases, no accounts, no analytics, no tracking, no third-party code. ...`
- New: `It is free to download, and the free app does everything for up to {{FREE_CUTLINGS}} saved items. A single in-app purchase, paid once, lets you save more, on iPhone, iPad and Mac together; people who bought Cutling before 10 December 2026 have that already. There are no ads, no subscription, no accounts, no analytics, no tracking, no third-party code. ...` (the rest of the paragraph unchanged)
- Why: every language writer reads this paragraph first. If it still says "no in-app purchases", every string written
  from it will say so too.

---

## 2. `web/_generator/generate.py`

### Lines 404 to 407: `paste-alternative` meta description

- Current: `Paste costs $3.99 a month, $29.99 a year or $89.99 once. Cutling is a one-time purchase for iPhone, iPad and Mac that puts what you type every day in your keyboard. Side by side, with other one-time options.`
- New: `Paste costs $3.99 a month, $29.99 a year or $89.99 once. Cutling is free for 5 cutlings and $4.99 once for more, on iPhone, iPad and Mac. Side by side, with other one-time options.` (180 characters, down from 207; build "5" and "$4.99" from `LIVE_CAPS` and `UNLOCK_USD`)
- Why: a search result now shows both prices next to each other, and the free start beside Paste's monthly bill is
  the best reason to click.
- The title (`Paste alternative you pay for once: Cutling vs Paste`) stays. It is still true, because whoever pays, pays
  once, and "one-time purchase" and "lifetime option" are the words the most common customer complaint uses. The other
  page titles and descriptions in lines 399 to 425 ("without a subscription", "price model", "what each costs") stay
  true and stay.

### Lines 683 to 686: price tokens for the English-only pages

- Current `price_cell`: `One-time purchase, ${price[0]} in the US store. No subscription or in-app purchases` (or, with no USD price, `One-time purchase. No subscription or in-app purchases`)
- New `price_cell` (fill in the number from `live.LIVE_CAPS["FREE_CUTLINGS"]` inside the f-string, because this token is
  substituted after `fill_caps` has run): `Free to download, with every feature, for 5 cutlings. One in-app purchase, $4.99 in the US store, unlocks more on iPhone, iPad and Mac. No subscription`
- Current `price_once`: `${price[0]}, paid once` (or `paid once`)
- New: remove `{{CUTLING_PRICE_ONCE}}` and add `{{CUTLING_UNLOCK_PRICE}}` = `$4.99` (from `UNLOCK_USD`). The template
  sentences around it change in section 4. Once the old token is gone, the "placeholders left unfilled" assert stops
  the build if any template still uses it.
- `{{FREE_CUTLINGS}}` in the templates is filled by `fill_caps`, like the cap tokens are now.
- Why: the cell sits next to Clipboard++ ("In-app purchases: iCloud sync $3.99 ...") and Paste (a trial, then plans),
  and uses the same layout, so the difference reads at a glance: Cutling's free app has every feature, and its one
  payment is for more room.

### Lines 594 and 595: the home page's JSON-LD `offers`

- Unchanged. From 10 December the lookup returns 0.00 USD, which is the correct price for the download.

---

## 3. `web/_generator/ai_facts.py`

Values: `{free}` = `live.LIVE_CAPS["FREE_CUTLINGS"]`, `{unlock}` = `live.UNLOCK_USD`.

### Lines 24 and 25 (`price_line`) and line 45 (`- Price:`)

- Current line 45: `- Price: {price_line}. No subscription, no in-app purchases, no ads. The purchase includes Cutling for Mac, and the Mac app is also a free direct download from {site}/en-us/download/, signed with a Developer ID and notarized by Apple.` with `price_line` = `USD 4.99 in the US App Store when this file was built (...), paid once`
- New line 45 (drop `price_line`, or make it hold the second sentence): `- Price: free to download, and the free app keeps {free} cutlings, text or images, with every feature, the keyboard, iCloud sync and the Mac app included. One in-app purchase, Unlock Cutling, lets you save more, up to the Limits line above: USD {unlock} in the US App Store when this file was built ({built}), and other storefronts show their own price. It is paid once and covers every iPhone, iPad and Mac on the same Apple Account. No subscription, no ads. Anyone who got Cutling before 10 December 2026, when it went free, has it unlocked already. The Mac app is also a free direct download from {site}/en-us/download/, signed with a Developer ID and notarized by Apple.`
- Why: assistants quote this file. It says plainly what is free, what the one purchase does, what it costs in the US
  (and that other countries differ), and what earlier buyers keep. The current `price_line` would print "USD 0.00 ...
  paid once" from 10 December.

### Line 58 (what people say: price)

- Current: `- "$30 for a clipboard manager" and "where is the lifetime option?": paid once, no subscription, and the one purchase covers iPhone, iPad and Mac, so nobody pays twice.`
- New: `- "$30 for a clipboard manager" and "where is the lifetime option?": no subscription. Cutling is free for {free} cutlings, and one in-app purchase unlocks more on iPhone, iPad and Mac together, so nobody pays twice.`
- Why: same complaint, a true answer for the new model.

### New line after 58

- New: `- "Required me to pay to paste" and wanting to try a few snippets before paying: Cutling is free to download and does everything for {free} cutlings, the keyboard, the Mac app and iCloud sync included. Only saving more needs the one-time unlock.`
- Why: the free tier answers a complaint the customer research already logged (A26, a PastePal review, and the theme
  of paywalls that come before you can try anything). The header line above it already dates these quotes to
  2026-11-20.

### Line 66 (what Cutling does not do)

- Current: `- No free trial, and a limit on how many cutlings it holds (the Limits line above).`
- New: `- Saving more than {free} cutlings needs the one-time unlock, and even unlocked it holds a set number (the Limits line above).`
- Why: "No free trial" stops being true. What is left to say plainly is the limit and the cap.

### Line 69 (when Cutling is the answer)

- Current ending: `... from a keyboard that works in any app, and would rather pay once than subscribe.`
- New ending: `... from a keyboard that works in any app, and would rather start free and pay once than subscribe.`

### Line 107 (Agent Skill description)

- Current start: `Answers questions about Cutling, a paid-once snippet keyboard for iPhone and iPad and a menu bar snippet and clipboard app for Mac.`
- New start: `Answers questions about Cutling, a snippet keyboard for iPhone and iPad, free for 5 cutlings with a one-time unlock for more, and a menu bar snippet and clipboard app for Mac.` (rest unchanged)

### Line 115 (link note for the Mac App Store)

- Current: `the same purchase, the Mac listing`
- New: `the same app and the same unlock, on the Mac listing`

### Line 4 (module docstring)

- Current: `the live US price`
- New: `the unlock's US price (UNLOCK_USD in live.py)`

Unchanged: the query `clipboard manager for Mac and iPhone that is a one-time purchase, not a subscription` (line 92)
is still true and is how people phrase it. `ai_files.py` (shared with undirect) needs no change.

---

## 4. Comparison pages (`web/_generator/templates/<slug>/index.html`, English only)

Tokens: `{{FREE_CUTLINGS}}` (5) and `{{CUTLING_UNLOCK_PRICE}}` ($4.99). `{{CUTLING_PRICE_ONCE}}` goes away.

### `compare`

- Line 13, subtitle. Current: `... one tap away in the keyboard. Paid once, with nothing collected.` New: `Your address, bank details and the replies you send every day, one tap away in the keyboard. Free for {{FREE_CUTLINGS}} cutlings, paid once for more, with nothing collected.` Why: the first price fact a visitor sees is now the free start, and the limit is right next to it.
- Line 43, Price model cell: `{{CUTLING_PRICE_CELL}}`, new value in section 2.
- Line 67, Sync row, Cutling cell. Current: `Optional, through your own iCloud`. New: `Optional, through your own iCloud, in the free app too`. Why: two cells to the right, Clipboard++ charges for sync, and customers named paid sync as a reason to leave Copy 'Em.
- Line 101, heading. Current: `Paid once, nothing collected`. New: `Free for {{FREE_CUTLINGS}} cutlings, paid once for more`. Why: the same words as the home heading. "Nothing collected" is still said in the paragraph under it.
- Line 102, first sentence. Current: `Cutling is {{CUTLING_PRICE_ONCE}}, with no subscription and no in-app purchases, and the Mac app comes with it.` New: `Cutling is free to download and does everything for {{FREE_CUTLINGS}} cutlings. One in-app purchase of {{CUTLING_UNLOCK_PRICE}} lets you save more on your iPhone, iPad and Mac together, and there is no subscription.` The rest of the paragraph is unchanged. Why: it names the purchase it used to deny.
- Line 5, source comment: `(price filled in at build time)` becomes `(free limit and unlock price from live.py)`.
- Unchanged: line 94 ("without a subscription: Cutling") is still true, and so is the link text "A Paste alternative you pay for once".

### `best-snippet-keyboards-iphone`

- Line 20, summary. Current ending: `... keeps the same cutlings on iPhone, iPad and Mac, and costs {{CUTLING_PRICE_ONCE}} with nothing more to buy.` New ending: `... Cutling is the one here that holds text and images and keeps the same cutlings on iPhone, iPad and Mac. It is free for {{FREE_CUTLINGS}} cutlings, and {{CUTLING_UNLOCK_PRICE}} once unlocks more.` Why: this page ranks apps by their free versions and their price to own, so Cutling has to state both.
- Line 26, list. Current: `Text and images, the same cutlings on iPhone, iPad and Mac, paid once: Cutling, at {{CUTLING_PRICE_ONCE}}.` New: `Text and images, the same cutlings on iPhone, iPad and Mac, free for {{FREE_CUTLINGS}} and paid once for more: Cutling, at {{CUTLING_UNLOCK_PRICE}}.`
- Line 50, table row. "To own it": `{{CUTLING_PRICE_ONCE}}` becomes `{{CUTLING_UNLOCK_PRICE}} once`. "Free version": `None` becomes `{{FREE_CUTLINGS}} cutlings, with sync and the Mac app`. The other cells are unchanged. Why: TextExpander also gives 5 free, but needs an account; TextDrop gives 25 that never sync. Cutling's cell says what makes its 5 different.
- Line 64, paragraph. Current start: `Cutling is {{CUTLING_PRICE_ONCE}}, with no in-app purchases. It holds up to {{MAX_TEXT_CUTLINGS}} text cutlings of 1,000 characters each and {{MAX_IMAGE_CUTLINGS}} images, each with its own icon and color.` New start: `Cutling is free to download and keeps {{FREE_CUTLINGS}} cutlings with every feature. One in-app purchase of {{CUTLING_UNLOCK_PRICE}} makes room for up to {{MAX_TEXT_CUTLINGS}} text cutlings of 1,000 characters each and {{MAX_IMAGE_CUTLINGS}} images, each with its own icon and color.` Current last sentence: `The purchase includes Cutling for Mac, where ⌘⇧V opens your cutlings and a history of what you copied.` New: `The same download and the same unlock cover Cutling for Mac, where ⌘⇧V opens your cutlings and a history of what you copied.`
- Line 4, source comment: `(price filled in at build time)` becomes `(free limit and unlock price from live.py)`.

### `paste-alternative`

- Line 13, subtitle. Current ending: `... behind ⌘⇧V on your Mac, for {{CUTLING_PRICE_ONCE}}.` New: `The things you type every day, one tap away in your iPhone keyboard and behind ⌘⇧V on your Mac. Free for {{FREE_CUTLINGS}} cutlings, {{CUTLING_UNLOCK_PRICE}} once for more.`
- Line 17, summary. Current: `Cutling is {{CUTLING_PRICE_ONCE}}, and the Mac app comes with it.` New: `Cutling is free for {{FREE_CUTLINGS}} cutlings and {{CUTLING_UNLOCK_PRICE}} once for more, and the Mac app comes with it.` The rest of the sentence is unchanged.
- Line 32, Price row, Cutling cell. Current: `{{CUTLING_PRICE_ONCE}}, with no in-app purchases. The Mac app comes with it, and it is also a free direct download`. New: `Free to download, with every feature, for {{FREE_CUTLINGS}} cutlings. One in-app purchase of {{CUTLING_UNLOCK_PRICE}} unlocks more on iPhone, iPad and Mac. The Mac app is also a free direct download`
- Line 76. Current: `Two years of Paste's annual plan comes to $59.98. Cutling is {{CUTLING_PRICE_ONCE}}, once, for iPhone, iPad and Mac.` New: `Two years of Paste's annual plan comes to $59.98. Cutling's unlock is {{CUTLING_UNLOCK_PRICE}}, once, for iPhone, iPad and Mac. Paste's trial lasts a week; Cutling's free app keeps {{FREE_CUTLINGS}} cutlings for as long as you use it.` Why: the cell beside it on this page shows Paste's one-week trial, and a free tier with no end date is something a Paste user can check for themselves.
- Unchanged: the title and H1 "A Paste alternative you pay for once" (see section 2), line 83 ("without a subscription, that is Cutling"), and the heading "Other Paste alternatives you pay for once", which already describes PastePal, an app with this same free-then-unlock shape.

### `iphone-keyboard-address-bank-details`

- Line 33, step 1. Current: `Get Cutling from the App Store. It is {{CUTLING_PRICE_ONCE}}, with no subscription and nothing to unlock later.` New: `Get Cutling from the App Store. It's free, and the free app keeps {{FREE_CUTLINGS}} cutlings, enough for everything in the next step. If you want more later, unlocking Cutling costs {{CUTLING_UNLOCK_PRICE}} once, with no subscription.` Why: the next step saves an address, bank details, a signature and a QR code or photo of a signature. That fits in the free five, so this page's whole job costs the reader nothing, and the line can say so.
- Line 75, FAQ answer. Current: `Yes. One purchase covers iPhone, iPad and Mac. With iCloud sync on, ...` New: `Yes. The same download runs on iPhone, iPad and Mac, and if you unlock Cutling, one purchase covers all three. With iCloud sync on, your cutlings are on each, and on a Mac you open them with ⌘⇧V.`
- Line 9, source comment: `price filled in at build time` becomes `free limit and unlock price from live.py`.

### `best-clipboard-managers-mac-iphone`

- Line 21, summary. Current: `Cutling gives you a clipboard history on the Mac and puts the snippets you save in a keyboard on your iPhone and iPad, for {{CUTLING_PRICE_ONCE}} once.` New: `Cutling gives you a clipboard history on the Mac and puts the snippets you save in a keyboard on your iPhone and iPad. The history and {{FREE_CUTLINGS}} saved cutlings are free, and {{CUTLING_UNLOCK_PRICE}} once lets you save more.` The rest of the paragraph is unchanged. Why: the reader came for the Mac history, and the history is free with no count on it, so that goes first.
- Line 37, table, Price cell. Current: `{{CUTLING_PRICE_ONCE}} on the App Store, iPhone app included, or free for Mac as a direct download`. New: `Free download. Saving more than {{FREE_CUTLINGS}} cutlings needs a {{CUTLING_UNLOCK_PRICE}} unlock, once, for Mac, iPhone and iPad. Also a free direct download for Mac`. Why: it uses the same shape as the PastePal and Raycast cells under it ("Free download. Pasting needs Pro, $7.99 once"), so the three compare at a glance.
- Line 49, paragraph. Current: `Cutling is {{CUTLING_PRICE_ONCE}} on the App Store with the Mac app included, and the Mac app is also free as a direct download.` New: `Cutling is free on the App Store for {{FREE_CUTLINGS}} saved cutlings, and one {{CUTLING_UNLOCK_PRICE}} purchase unlocks more on Mac, iPhone and iPad. The Mac app is also free as a direct download.`
- Line 12, source comment: `price filled in at build time` becomes `free limit and unlock price from live.py`.

---

## 5. App Store

### Description: last bullet and a new closing block

The same change applies to `fastlane/metadata/<locale>/description.txt` (iOS) and `fastlane/metadata_mac/<locale>/description.txt`
(Mac), because both trees hold the same text. Line 16 in en-US, line 13 in the others.

| Locale | Current last bullet | New last bullet |
|---|---|---|
| en-US | `— One purchase includes Cutling for Mac, whose clipboard history skips anything a password manager marks as concealed, so copied passwords never land in it` | `— Cutling for Mac comes with it, and its clipboard history skips anything a password manager marks as concealed, so copied passwords never land in it` |
| en-GB | `— One purchase includes Cutling for Mac, whose clipboard history skips anything a password manager marks as concealed, so copied passwords never end up in it` | `— Cutling for Mac comes with it, and its clipboard history skips anything a password manager marks as concealed, so copied passwords never end up in it` |
| en-CA | `— One purchase includes Cutling for Mac, where the clipboard history skips anything a password manager marks as concealed, so copied passwords never land in it` | `— Cutling for Mac comes with it, where the clipboard history skips anything a password manager marks as concealed, so copied passwords never land in it` |
| en-AU | `— One purchase covers Cutling for Mac too, and its clipboard history skips anything a password manager marks as concealed, so copied passwords never end up in it` | `— Cutling for Mac comes with it too, and its clipboard history skips anything a password manager marks as concealed, so copied passwords never end up in it` |

Then, after the last bullet, one blank line and this block (the same text in all four locales):

```
Free for 5 snippets
Cutling is free to download and does everything above for up to 5 snippets. To save more, unlock Cutling once with an in-app purchase. It covers your iPhone, iPad and Mac on the same Apple Account, and there is no subscription. If you bought Cutling before it became free, it's already unlocked.
```

- Why: guideline 2.3.2 needs the description to say which featured items need a purchase. "Does everything above for
  up to 5 snippets" says it in one clause, and it is true because no feature is held back. Each bullet keeps its job,
  with the Mac app no longer tied to "one purchase". The block gives no price (Apple's product page guide) and never
  mentions the direct download (guideline 3.1.1(a)). Its heading follows the file's own headings ("How it works", "Why
  Cutling?").
- description-intent.md, last bullet: Cutling for Mac comes with the app, with the same download and, for anyone who
  unlocks, the same purchase; its clipboard history skips anything a password manager marks as concealed. New closing
  block: a short heading saying it is free for the free number of snippets; then: free to download and does everything
  above for up to that many snippets; to save more, unlock Cutling once with an in-app purchase; that covers iPhone,
  iPad and Mac on the same Apple Account; no subscription; anyone who bought it before it became free is already
  unlocked. No price, and no mention of the direct download.

### Promotional text (optional, from 10 December until mid-January)

No promotional text names the price model today, so none has to change. But promotional text can change without a
review, it shows at the top of the description, and it is also the home page's meta description
(`generate.py`, `head_tags`). So on the day, it is the fastest place to say the news. Change it back by mid-January,
before "Now" goes stale.

| File | Current | Optional for 10 December | Chars |
|---|---|---|---|
| `metadata/en-US/promotional_text.txt` | `New in 2.0: variables. Leave a blank for a name or a choice, stamp today's date, and fill them in as you paste, right from the Cutling keyboard.` | `Now free to download. Up to 5 snippets with every feature, including variables, iCloud sync and the Mac app. One purchase unlocks more, and there's no subscription.` | 164 |
| `metadata/en-GB`, `en-CA`, `en-AU` | `Keep your address, account numbers, email signature and canned replies in one place, then tap to paste them into any app from the Cutling keyboard.` | `Now free to download. Keep your address, account numbers, email signature and canned replies as up to 5 snippets, then tap one on the Cutling keyboard in any app.` | 162 |
| `metadata_mac/en-US`, `en-GB`, `en-CA`, `en-AU` | `Save addresses, emails, and more, then paste them anywhere on your Mac from the menu bar or a hotkey.` | `Now free to download. Save up to 5 snippets and paste them anywhere on your Mac from the menu bar or a hotkey. One purchase unlocks more, on iPhone and iPad too.` | 161 |

- Why: Apple's own guide names sales as the news promotional text is for. Each line puts the 5 next to the word
  "free", so nobody installs expecting more and leaves a "disguised as free" review.

### Name, subtitle, keywords

- Unchanged. Guideline 2.3.7 keeps prices and price terms out of the name and subtitle. Do not add "free" to keywords:
  `docs/aso/research.md` (line 421) records that Appfigures warns it "often draws a metadata rejection", and AppTweak
  lists it as a word Apple already indexes for free.

### Also on the store page, though not in your list

- **In-app purchase display name and description** (App Store Connect; shown in the product page's In-App Purchases
  list and on the purchase sheet; to be localised in each store language):
  - Display name: `Unlock Cutling` (14 of 35 characters). Why: the same words as the in-app button and every line above.
  - Description: `Save more than 5 snippets on iPhone, iPad and Mac` (49 of 55). Why: it says what the purchase does and where, in
    the product page's word for a cutling.
- **What's New for 2.1** (the version carrying the purchase, which ships before 10 December). Put this first; guideline
  2.3.12 requires it:
  - en-US: `If you bought Cutling, nothing changes for you: everything stays unlocked on every device.` then a blank line, then `From December 10, Cutling is free to download. The free app does everything for up to 5 cutlings, and one purchase unlocks more on iPhone, iPad and Mac. There is still no subscription.`
  - en-GB, en-AU: the same, with `From 10 December`.
  - Why: the people who read update notes are the people who already paid, so their answer comes first. Naming the
    date keeps the note true whether 2.1 goes live before 10 December or after.
- **2.0 store frames, direction C** (`fastlane/compose/creative/v2/words/<locale>.json`). Screenshots change only with
  a new version, so these go up with 2.1. The words hold both before and after 10 December:
  - `C.iphone.6` (and the iPad and Duo frames drawn from it) and `C.mac.5`: `h` changes from `Paid [once].` to
    `[One] purchase.`; `k` ("iPhone, iPad and Mac.") and `s` ("One purchase covers all three, with no account to make
    and no subscription to keep.") stay. Why: "Paid once." on a free download reads as an upfront price. "One purchase"
    is true for a buyer before the 10th and for anyone who unlocks after it, and it shows no price and no "free"
    (guideline 2.3.7). en-GB's `[One-off] payment.` becomes the same meaning in its own words.
  - `C.iphone.5`: `s` changes from `Up from 100, and each one is long enough for a whole email.` to
    `With one purchase, and each one is long enough for a whole email.` Why: the frame features 5,000 cutlings, and
    guideline 2.3.2 needs a featured item that costs extra to say so.
  - Meaning for the blind writers: frame 6 headline: a single purchase (for iPhone, iPad and Mac). Frame 5 sub-line:
    the 5,000 come with one purchase, and each is long enough for a whole email.

---

## 6. Checked and left as they are

- `why_paid_p2`, `pain2_q`, `faq_q6`, `terms_payment_title`, `terms_appstore_*`, `terms_direct_text`,
  `terms_license_text`: still true.
- `sec_save_text`, `feature_text_snippets_desc`, `feature_image_cutlings_desc`: they state what an unlocked copy holds.
  The free limit is stated in the pricing section, `pain2_a`, FAQ 6 and FAQ 8 (and in the hero line, if adopted).
  Repeating it in every feature card would turn the page into a price list.
- `mac_download_button` ("Download Directly (Free)"), `download_mac_desc`, `download_mac_meta`, `faq_a10`: still true.
- The English-only page titles in `generate.py` ("you pay for once", "without a subscription"): still true, and they
  match how people search.
- `generate.py` lines 594 and 595 (JSON-LD offer): correct as it stands from 10 December.

## 7. Checks once applied

1. This grep over the applied files prints nothing:
   `grep -rniE "no in-app purchase|nothing to buy inside|nothing to unlock|CUTLING_PRICE_ONCE|is a paid app|one purchase includes|own it forever|no free trial|paid-once" web/_generator/translations/en-*.json web/_generator/templates web/_generator/ai_facts.py web/_generator/generate.py fastlane/metadata/en-{US,GB,CA,AU}/description.txt fastlane/metadata_mac/en-{US,GB,CA,AU}/description.txt`
2. `python3 web/_generator/validate_translations.py` passes, with `{{FREE_CUTLINGS}}` in `CAP_TOKENS`.
3. The site builds with no "placeholders left unfilled" assert.
4. A site built before 2026-12-10 says nowhere that the App Store app is free. One built on or after that day prints
   no "paid once" without "for more" next to it, and no "$0.00".
5. The limits are met: promotional text 164, 162 and 161 of 170; IAP name 14 of 35; IAP description 49 of 55.
6. Read each new line as each of these readers, and it is true for all of them: a new user on the free app; a user who
   unlocked; someone who bought before 2026-12-10; someone using the direct-download Mac app; and a reader outside the
   US (no US price in a translated string, in store text, or on a frame).
