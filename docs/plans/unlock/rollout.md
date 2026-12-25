# Cutling goes back to paid: rollout

The free test ran from 17 Dec 2026. By 23 Dec it had 103 downloads and no unlocks, and 25 ad installs had cost $13.27 and earned nothing. At $4.99, four
ad installs cost $2.67 and earned $14.27 (18 to 21 Nov). So the app costs US $4.99 again.

Version 2.1 unlocks every copy acquired outside the free window (`FreeLimit.freeSince` to `FreeLimit.paidAgainSince`,
2026-12-17T12:00Z to 2027-01-01T00:00Z, in `Cutling/FreeLimit.swift`). A copy taken inside it keeps its 5 free cutlings and can
still buy the unlock, so the in-app purchase stays on sale.

The order matters. Version 2.0.1 asks everyone who arrived after 17 Dec to unlock, so a buyer on it would pay twice.

| Step | How |
|---|---|
| 1. Build 73 or later of 2.1, iOS and Mac | `docs/release-workflow.md` step 4; build 72 has the old cutoff and must not be submitted |
| 2. Store text | `./deploy.sh metadata`, `./deploy.sh metadata_mac`; 2.1's descriptions no longer name the free limit, so they are true before and after the price changes |
| 3. Submit 2.1 | the owner's yes |
| 4. Both platforms' 2.1 live | `asc versions list --app 6759476314 --version 2.1.0` says READY_FOR_DISTRIBUTION twice |
| 5. iPhone 2.0.0 withdrawn, on the price day, just before the price | `asc versions update --version-id 571874b5-db30-408f-b7b3-77b0df238476 --downloadable false --confirm` |
| 6. Price, run on 2 Jan 2027 or later, never ahead of time | `asc pricing schedule create --app 6759476314 --price 4.99 --base-territory US` (starts the same day and replaces the whole schedule, which today is one free price) |
| 7. The store page shows $4.99 | `asc apps public prices --app 6759476314 --country us`, then id, jp |
| 8. Worldwide ads, only after step 7 | Apple Ads, Basic, Cutling: Edit countries (0 of 91 now), select all; status Running; maximum cost per install $1.20, monthly budget $100 as they stand |
| 9. Website, same day | `"paid": True` in `web/_generator/live.py`, then `./deploy.sh web`: every language and guide switches, and nothing says free until then |

Step 6 before 2 Jan would sell copies inside the free window. A later date is safe: a copy taken free after 1 Jan is unlocked.

An iPhone on iOS 17.0 or 17.1 is offered 2.0.0, the last version for it, whose old cutoff would limit a buyer. Withdrawing 2.0.0
means nobody on those two versions can buy the app until they update iOS. It waits for the price because it may not be
reversible, and because someone there who already owns Cutling can no longer download it again without updating.
