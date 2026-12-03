# References behind the unlock celebration (ASG240)

Each row says what the reference does at its reward moment, why it works for that product,
how Cutling's built screen differs (today: the sixth tile turns into a green check, the title
becomes "Cutling Is Unlocked", a success haptic plays), and what this design takes or refuses.
Screens from Mobbin are in `refs/` (low-resolution previews, taken 2026-11-26; the Mobbin link
is the source). The other references are named with their public source; no video was
downloaded, so no motion reference was cut into frame sheets (see README, "Not checked").

## Other categories: moments where the reward is space

| # | Reference | What it does | Why it works there | What this design takes, and how it differs |
|---|---|---|---|---|
| R1 | *Powers of Ten*, Charles and Ray Eames, 1977 ([Wikipedia](https://en.wikipedia.org/wiki/Powers_of_Ten_(film))) | The camera pulls back from a picnic blanket by a factor of ten every ten seconds until the blanket is a speck in a galaxy | A constant ratio per unit of time reads as a steady pull-back, so scale is felt rather than read; the blanket stays the anchor | The camera pulls back from the person's own tiles, the anchor, and the pitch is interpolated in log space (`field.about`), so the zoom reads at a steady rate. Twelve times, not a hundred billion, in 900 ms, eased in and out by smootherstep so it starts and stops at rest |
| R2 | *Resident Evil 4* attaché case upgrades (2005 and the 2023 remake; [RE wiki](https://residentevil.fandom.com/wiki/Attache_Case)) | A bigger case is bought from the merchant; the player's items stay where they were and new empty grid cells surround them (the XL case doubles the starting 60 cells to 120) | The reward is the empty cells: you see exactly how much more you can carry, next to what you already carry | The five tiles keep their place and colour; what is new is empty slots around them. Cutling goes further: every one of the 5,000 slots is drawn, so the picture is the purchase |
| R3 | *Zelda: Breath of the Wild*, Hestu's inventory expansion ([Zelda Dungeon wiki](https://www.zeldadungeon.net/wiki/Hestu)) | Each payment of Korok seeds adds one empty slot at the end of the row the player already uses | One new slot, in place, is a reward a player understands without words | The first slots appear at full tile size right beside and under the new tile (from 284 ms on the reference iPhone), the way Hestu's slot appears at the end of the row, before the camera pulls back to show the rest. The animation of the slot in the game was not verified frame by frame |
| R4 | GitHub's contribution graph | Hundreds of tiny squares; empty days are a pale grey, active days saturated green | Thousands of cells stay calm when empty cells are low contrast and only meaningful cells carry colour | Empty slots rest at `slot` (light rgba(120,120,128,0.2), dark rgba(120,120,128,0.36)); only the person's cutlings keep their own saturated colours, so six dots in a field of 5,000 are still found at a glance |
| R5 | Apple Pay and the App Store purchase sheet (system) | The system sheet confirms the payment with its own "Done" and check, then leaves | The payment is confirmed once, by the system that took it | Cutling does not confirm the payment again (no second check, no "Purchase complete"); it starts after a 250 ms beat once Apple's sheet has gone, and shows what was unlocked in place (house rule, `character-and-feel`, "Paying") |
| R6 | Duolingo and Brilliant lesson ends (house frame study in `~/Repositories/five-apps/research/feel.md`; Brilliant `refs/14`) | A beat of nothing, then numbers count up and land, then Continue | A number that counts and lands is the moment the reward registers; the beat lets the eye arrive | The count under the room runs from 6 to 5,000 with the slots and lands with the hit. Taken: the landing and the beat (250 ms here, 400 ms measured there). Refused: holding Continue back for 6 s; Cutling is a tool, so Done is live from t0 |
| R7 | CRED reward screen (`refs/15`, [Mobbin](https://mobbin.com/screens/326dbc3c-0adb-47c9-a1a7-12d636d46934)) | "Tap to skip" on a reward animation | A reward nobody can skip turns into a wait | A tap anywhere on the sheet finishes the moment in 150 ms (`motion.tapThrough`); no hint text, since the button is already there |

## Post-purchase screens in other apps (what buyers have already seen)

| # | App | What it does after the purchase | How Cutling's built screen differs | What this design does instead |
|---|---|---|---|---|
| M1 | Telegram Premium (`refs/01`, [Mobbin](https://mobbin.com/screens/7288bc47-763a-4b9f-8f91-b57c6681d46c)) | Confetti over a star, "You are all set!", then a list of everything included | Cutling shows a check and a thank-you; no list | No confetti: a burst on a purchase celebrates the sale. The list is replaced by the one thing bought, drawn at full size |
| M2 | Yazio (`refs/07`), FocusFlight (`refs/08`) | Confetti and a party popper, "Welcome to the Club!", "Congratulations, You're On Board!" | Built: none | Refused for the same reason; the green ring is the celebration and it carries meaning (each pop is one more cutling of room) |
| M3 | Stoic (`refs/02`, [Mobbin](https://mobbin.com/screens/0ce40ec0-6b6d-4f47-8c39-a98193e9b0ef)) | "Congratulations, you have stoic premium!" then switches to turn the new features on | Built: nothing to do after | Cutling's unlock needs no setup (room and sync just work), so there are no switches; the waiting cutling is already saved, which the subtitle says |
| M4 | Cursor (`refs/05`, [Mobbin](https://mobbin.com/screens/4b047a00-86aa-4aa0-a016-4ec7f53ba9fd)) | "You're on Pro. Your plan is active across every device you're signed in to." and Done | Built: "Thank you for supporting Cutling." | Same plainness and one button. Devices are not repeated here: the ask already said "iPhone, iPad and Mac" and the room is the point |
| M5 | Fabric (`refs/04`) | A green check, "Payment successful", "Welcome to Pro", a feature list | Built: the green check in the sixth tile | The check is gone; the sixth tile keeps the saved cutling's own icon, because the person's thing being saved is the news |
| M6 | Transit Royale (`refs/03`) | "You're in!" with copy in the app's own playful voice | Built: "Cutling Is Unlocked" reads as a status line | "It's All Yours" is the congratulation in Cutling's voice, and pairs with "Pay Once" on the ask and past buyers' "Yours to Keep" |
| M7 | Noom (`refs/13`), Brilliant (`refs/14`) | One big number as the headline: "You earned 569 Seeds", "Total XP 165" | Built: no number | The number is the room's legend, in brand green under the room, so the picture and the number say the same thing |
| M8 | Craft (`refs/06`), Manus (`refs/12`), Azar (`refs/10`), Vivino (`refs/16`), TIDE (`refs/11`), Discord (`refs/09`) | A toast, a card, a mascot or a list of perks, each a new screen or overlay | Built: the same sheet, quietly changed | The moment happens inside the sheet the person bought from, on the tiles they were looking at, so cause and reward are in one place |

## What the rivals have in common, and where this goes past them

Almost every app above answers a purchase with a new picture (confetti, a mascot, a card) and a
list of what was bought. A buyer has seen that many times. Cutling's moment uses the picture the
person was already looking at, their own five cutlings, and pulls back until the thing they paid
for (room for 5,000) is visible as itself, slot by slot, ending exactly at the cap. Nothing on the
screen is decoration: every green pop is a slot, the count is the slots, the last row stops at
5,000 because the store stops there.
