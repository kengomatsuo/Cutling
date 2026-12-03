# The unlock ask (ASG240)

Cutling becomes free to download with 5 free cutlings and a one-time unlock. This folder holds
the ask: where it shows, what it looks like, and every word on it. Nothing here is built yet.

| Image | What it shows |
|---|---|
| `iphone-light.png` | The sheet on iPhone after tapping + at 5 of 5 |
| `iphone-dark.png` | The same sheet in dark mode, opened from the keyboard with the copied clip waiting |
| `iphone-states.png` | From Settings (3 of 5), offline, Ask to Buy, unlocked, restore found nothing, small iPhone |
| `ipad.png` | iPad, from Duplicate, with the grid's count behind |
| `mac.png` | The Mac App Store build's window, from Save as Cutling in History |
| `mac-settings.png` | The Cutling section at the top of Mac Settings, General |
| `keyboard.png` | The keyboard's save toast at the 5th, its hand-off bar at the 6th, and the Share sheet at 5 of 5 |
| `settings.png` | The grid header count, the Settings row (free, bought, bought before free), What's New for past buyers |
| `overview.png` | All of the above on one sheet |

Every value in the images lives in `spec.json`; `src/build.mjs` draws the images from it and
`src/check-spec.mjs` fails on any number, colour or word in a mock that the spec lacks. Build
cards with acceptance criteria are in `cards.md`. The references behind each choice are in
`~/Shared/inspo/cutling-unlock/notes.md` (35 saved, each compared with this design).

## The idea in one line

Show the person their own five cutlings, the sixth they are trying to save, and the plain price,
and say out loud that the five stay free.

## Why it looks like this

1. **The count is never a surprise.** The grid header that today says "9 Cutlings" says
   "4 of 5 free" for a free user, the keyboard's save toast says "Added · 1 free left" and
   "Added · 5 of 5 free", and Settings shows the same count with a bar. A person meets the ask
   only after seeing the limit several times. "Paid app disguised as free" is a 1-star complaint
   about a rival in Cutling's own buyer research (rank 11).
2. **The ask shows only when the person acts.** It opens when someone tries to save a 6th, or taps
   Unlock Cutling in Settings. Never at launch, never on a timer, never twice for one attempt, never
   during setup. Closing it changes nothing and costs nothing.
3. **The hero is their own work.** Five tiles carry the icons and colours of the person's own five
   cutlings, a bracket under them says "5 free", and the sixth tile, dashed and tilted, is the one
   they are saving: a + from the grid, the clip from the keyboard, the copy from Duplicate. Image
   cutlings show their thumbnail. The personal part is also the honest part: it shows exactly what
   the limit is, drawn from what the person made.
4. **Three rows answer the three fears buyers name.** "Pay Once: no subscription, no ads, no account"
   answers the top complaint about every rival (19 mentions: a subscription for a clipboard app
   feels wrong). "iPhone, iPad and Mac" answers "paying twice" (rank 10). "Room for 5,000" answers
   "free keyboards are full of limits" (rank 12). The room row reuses What's New's own strings, which
   every language already has.
5. **Nothing is locked, and the sheet says so.** "They stay free and keep working." The keyboard keeps
   typing all five at every count, before and after the ask, and nothing is ever deleted or hidden.
6. **No "unlimited".** `CutlingStore` caps at 5,000 texts and 500 images. Calling the unlock unlimited
   would be the one false word on the page, so the page says the real numbers, read from the
   store's constants.
7. **It belongs in Cutling.** The sheet is `AppleSheetPage`: left title, grey subtitle, symbol rows,
   one green capsule button, the secondary action as a text link over the button, exactly as the setup
   guide places "About Full Access". It fits its content, so on iPhone it floats above the grid and the
   person can see their five cutlings and the "5 of 5 free" count behind it.
8. **The keyboard hands over and keeps the clip.** The keyboard cannot buy. At the 6th save its top bar
   turns into "5 of 5 free · Unlock to save this" with the open-app arrow; tapping it opens Cutling to
   the sheet with the clip in the sixth tile, and the clip is saved the moment Cutling unlocks. The bar
   stays until the keyboard closes or a cutling is typed, so it is never a toast that vanishes before
   it can be read. The Share sheet does the same with an Unlock button where its checkmark was.
9. **Past buyers are thanked, never asked.** Everyone who has Cutling today paid for it. They never see
   the ask, their Settings row reads "Cutling Unlocked" with "You bought Cutling before it went free,
   so it stays unlocked. Thank you.", and their What's New opens with "Yours to Keep". Seeing "Free" on
   the store is what would make a past buyer feel cheated; this says it first.
10. **Restore is always one tap away** on the sheet, in Settings and in the Mac window.

**Rejected, with the reference that showed it:** countdowns and struck-through prices (Placify),
"9 spots remaining" (QUITTR), award laurels and review carousels (The Outsiders, Orbit), a plan grid
(timespent), a free-versus-paid table for one difference (Orbit), renewal terms in small grey text
(NGL), a dead-end "you can't create any more" (Starling), a close button that is faint or delayed.

## Where it shows up

| Entry | When the ask opens | What waits in the sixth tile | After unlocking |
|---|---|---|---|
| + then Text or Image | on tapping it at 5, before an empty editor opens, so nothing typed is lost | a + | Continue opens the new cutling's editor |
| Duplicate | at 5 | the copy, in the original's icon and colour | the copy is saved |
| Restore from Recently Deleted | at 5 (otherwise delete, add, restore would pass the limit) | the restored cutling | it is restored |
| Keyboard, Add from Clipboard | at the 6th tap the bar becomes the hand-off; tapping it opens `cutling://unlock` | the clip | the clip is saved; the status bar's back link returns to the app they were in |
| Share sheet and Action extension | when the sheet opens at 5 | the shared item, with the name the person typed | it is saved |
| Shortcuts (Save Text, Save Image, Add from Clipboard) | iOS 26+: the intent asks to continue in Cutling (`intent.continue`); iOS 18 to 25: it stops with `intent.legacy` | the shortcut's item (iOS 26+) | it is saved |
| Settings, Unlock Cutling | on tap | nothing: tiles 4 and 5 show as empty slots when under the limit | Done |
| Mac: +, Duplicate, Save as Cutling in History, an image dropped on the picker | its own window (the popover closes when a purchase sheet takes focus) | the item | it is saved |
| Mac Settings, Unlock Cutling… | on click | nothing | Done |

Not counted toward the 5: the starter "Try Me" cutling, Mac clipboard history, items in Recently
Deleted. The direct-download Mac build is never gated and shows none of this.

## States

| State | What changes |
|---|---|
| Price loading | Button reads "Unlock" with no price; never a hard-coded $4.99 |
| Offline, products failed to load | Note `state.offline` over a disabled "Unlock" |
| Purchases restricted (Screen Time) | Note `state.restricted`, button disabled |
| Purchasing | Apple's own confirmation sheet, unchanged (HIG) |
| Cancelled | Back to the sheet, no message |
| Ask to Buy | Disabled button "Waiting for Approval" with a spinner, note `state.pending.note`; unlocks later on its own |
| Failed | Alert `state.failed.title` / `state.failed.message` |
| Unlocked | `done.title`; subtitle `done.subtitle.waiting` if something waited, `done.subtitle.plain` from Settings, `done.subtitle.restored` after a restore; one button; success haptic |
| Restoring | The link reads "Restoring…" |
| Restore found nothing | Alert `state.none.title` / `state.none.message` |
| Entitlement not known yet (first launch offline) | Saving is allowed; the count is checked again later. A wrong guess favours the person |
| Refunded | Back to free. Every cutling stays; adding asks again |
| Over the limit after a sync (two free devices merged) | Everything stays; header reads `grid.header.over`; adding asks |

## Every word, in English

The keys are the ones `spec.json` uses. `{limit}` is 5, `{maxText}` 5,000 and `{maxImage}` 500 from
`CutlingStore`, `{price}` is StoreKit's `displayPrice` (US $4.99). Strings marked *existing* are
already in all 76 `Localizable.strings`.

**The sheet (iPhone, iPad, Mac)**

| Key | English |
|---|---|
| `sheet.title` | Keep Saving |
| `sheet.subtitle.atLimit` | You've used your {limit} free cutlings. They stay free and keep working. |
| `sheet.subtitle.belowLimit` | You've used {used} of your {limit} free cutlings. |
| `sheet.subtitle.none` | You have {limit} free cutlings. |
| `sheet.hero.free` | {limit} free |
| `row.room.title` | Room for {maxText} *(existing)* |
| `row.room.detail` | Save up to {maxText} texts and {maxImage} images. *(existing)* |
| `row.devices.title` | iPhone, iPad and Mac |
| `row.devices.detail` | One purchase covers all three on your Apple Account. |
| `row.once.title` | Pay Once |
| `row.once.detail` | No subscription, no ads, no account. |
| `sheet.restore` | Restore Purchases (the built `UnlockView` and the public copy already say it) |
| `sheet.restoring` | Restoring… |
| `sheet.buy` | Unlock for {price} |
| `sheet.buy.noPrice` | Unlock |
| `sheet.close.a11y` | Not Now (the X's VoiceOver label) |
| `sheet.hero.a11y` | {used} of {limit} free cutlings used |
| `sheet.hero.waiting.a11y` | Waiting to be saved: {name} |
| `mac.window.title` | Unlock Cutling (window title, Window menu) |
| `mac.notNow` | Not Now |

**States**

| Key | English |
|---|---|
| `state.offline` | Can't reach the App Store. Check your connection. |
| `state.restricted` | Purchases are turned off on this device. |
| `state.pending.button` | Waiting for Approval |
| `state.pending.note` | Cutling unlocks as soon as it's approved. |
| `state.failed.title` | Purchase Didn't Go Through |
| `state.failed.message` | The App Store couldn't finish the purchase. Try again in a moment. |
| `state.none.title` | No Purchase Found |
| `state.none.message` | This Apple Account hasn't unlocked Cutling. Sign in with the account you used, then try again. |
| `state.ok` | OK |
| `done.title` | Cutling Is Unlocked |
| `done.subtitle.waiting` | Thank you. Your new cutling is saved. |
| `done.subtitle.plain` | Thank you for supporting Cutling. |
| `done.subtitle.restored` | Welcome back. Your purchase is restored. |
| `done.continue` | Continue |
| `done.done` | Done |

**Grid, keyboard, Share sheet, Shortcuts**

| Key | English |
|---|---|
| `grid.header.free` | {used} of {limit} free |
| `grid.header.over` | {used} cutlings, {limit} free |
| `grid.header.unlocked` | {used} Cutlings *(existing)* |
| `kb.added` | Added! *(existing, under 4)* |
| `kb.added.oneLeft` | Added · 1 free left |
| `kb.added.last` | Added · {limit} of {limit} free |
| `kb.limitStrip` | {limit} of {limit} free · Unlock to save this |
| `share.unlock` | Unlock |
| `share.notice` | You've used your {limit} free cutlings. Unlock Cutling and this one is saved for you. |
| `share.fallback` | Kept for you. Open Cutling to unlock and save it. (only if the extension cannot open the app) |
| `intent.continue` | You've used your {limit} free cutlings. Continue in Cutling to unlock and save this. |
| `intent.legacy` | You've used your {limit} free cutlings. Open Cutling to unlock more. |

**Settings (iOS Keyboard screen, Mac Settings), past buyers, App Store Connect**

| Key | English |
|---|---|
| `settings.free.label` | Free Cutlings |
| `settings.free.value` | {used} of {limit} |
| `settings.unlock` | Unlock Cutling (price shown on the right) |
| `settings.restore` | Restore Purchases |
| `settings.footer.free` | One purchase unlocks Cutling on iPhone, iPad and Mac. |
| `settings.unlocked` | Cutling Unlocked |
| `settings.footer.bought` | Unlocked on iPhone, iPad and Mac with this Apple Account. |
| `settings.footer.early` | You bought Cutling before it went free, so it stays unlocked. Thank you. |
| `mac.settings.header` | Cutling |
| `mac.settings.unlock` | Unlock Cutling… |
| `whatsnew.buyer.title` | Yours to Keep |
| `whatsnew.buyer.detail` | Cutling is now free to download. You bought it, so everything stays unlocked. Thank you. |
| `asc.displayName` | Unlock Cutling (the in-app purchase's name on Apple's confirmation sheet) |
| `asc.description` | Save up to 5,000 texts and 500 images. |

Every other language is written from the meaning, never translated from these lines
(`.claude/rules/localization.md`).

## Motion

The five tiles fade up with a 40 ms stagger (280 ms each); the sixth drops in last on a spring
(350 ms, bounce 0.2), the keyboard's own toast spring. On unlock the sixth tile loses its dash and
tilt and settles into the row (450 ms, bounce 0.15) with a success haptic. The keyboard bar changes
on the same 350 ms spring with a warning haptic, not an error one. Reduce Motion: a 200 ms
cross-fade, no tilt, no stagger. No loop anywhere.

## Contrast

"Restore Purchases" and the Settings action rows use `brandText` (#00875F, 4.5:1 on white) in light
mode and the brand green in dark. The white label on Cutling's green capsule button is about 2.3:1;
every Cutling sheet's button has that today, so this sheet matches them, and the fix (a darker
button green) is an app-wide choice for the owner, not this card's.

## Built today, and what this design changes

The builder's first pass is already in the app (`Cutling/UnlockView.swift`, `PurchaseManager.swift`,
`Unlock` in `CutlingStore.swift`; commits 67fe38881 and cf43eb3a0). Its plumbing stays. What the
design changes:

| Built today | This design | Why |
|---|---|---|
| Title "Keep Everything You Type" | "Keep Saving" | names the act the person just tried |
| Subtitle "...Unlock Cutling once to save as many as you like." (also the `canAdd` reason) | "You've used your 5 free cutlings. They stay free and keep working." | "as many as you like" promises what the 5,000 and 500 caps deny; the new line answers the fear of losing the five |
| No hero | The five tiles, the bracket and the waiting sixth | shows the limit with the person's own work |
| "Room for Thousands" with new detail text | "Room for 5,000" and its detail, What's New's existing strings | real numbers, and already in 76 languages |
| "Yours for Good / Pay once. No subscription..." | "Pay Once / No subscription, no ads, no account." | the words buyers search for ("one-time purchase") as the title |
| Restore Purchases and Not Now as two links over the button | X at the top left as every Cutling sheet has, Restore Purchases as the one link | matches the Keyboard screen and the editor |
| Full-height sheet | Height fitted to the content | the grid and its count stay in view behind |
| Keyboard toast "5 free cutlings used. Tap to unlock." for 2 seconds | A bar that stays until the keyboard hides or a cutling is typed, keeping the clip for the sheet | a vanishing toast can be missed; the clip is not lost |
| Try Me counts toward the 5 | Try Me does not count | the person gets 5 of their own |
| Not known yet after Dec 10 counts as locked | Not known yet allows the save | a past buyer offline on a new device is never asked |

## For the owner to decide

- Family Sharing on the in-app purchase (App Store Connect). Recommended on: the paid app could be
  shared, and Apple's HIG asks that the sheet then say so; one row detail would change.
- The product ID (`com.matsuokengo.Cutling.unlock` here) and the price change wait for your yes, as
  the board card says.
