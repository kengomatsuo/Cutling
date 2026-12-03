# Data layer review (working-tree diff), ranked

Read by hand, nothing run. Paths under /Users/hafang/Repositories/Cutling.

## 1. Cards the keyboard deleted never reach iCloud when the app starts cold
**Status: held; fixed.** iCloud deletes are now derived from what is on disk, not from a Task that needs the manager: `CloudKitSyncManager.enqueueOutstandingDeletes()` queues the delete of every Recently Deleted card whose record is still known here (a successful delete forgets the record; so does a delete iCloud answers with unknownItem, so nothing repeats forever). It runs in `start()` (cold launch and the BG task both create the manager and call it), in `performBackgroundSync` after its `load()`, and after an account sign-in or switch. That covers the keyboard's queued deletions taken in at launch and the BG task's `purgeExpired` before the manager exists.
Cutling/CutlingStore.swift: `init` calls `load()` (~line 369) -> `adoptDeletionsFromElsewhere()` -> `moveToRecentlyDeleted` (diff ~370).
`syncManager` is assigned only later (CutlingApp.swift:613 `startSync`; BG task :767).
- Steps: iCloud sync on. Person deletes a card in the keyboard (or it expires there); the app is not running. Later they open the app (cold launch) or a BG task wakes it.
- `CutlingStore.init` drains `deleted-elsewhere.json`. `syncManager` is still nil, so `if let sm = syncManager { enqueueDelete }` does nothing. The queue is already emptied.
- Result: the card is in Recently Deleted on this device, but no `.deleteRecord` is ever queued. Other devices keep it and so does the server. `uploadUnsyncedCutlings` only looks at live cards, so nothing ever resends the delete. Sync-on devices diverge.
- Should: the delete is queued once the manager exists (keep the ids until the manager starts, or enqueue from `start()` for Recently Deleted ids that still have record metadata).
- Oracle: sweep/data.md item 7 ("deleted from iCloud"). The common path (keyboard delete, app opened later) is the one that fails. Same hole exists for `purgeExpired` in the BG task before `syncManager` is set (:757 runs `store.purgeExpired()` first).
- Hurts: everyone with sync who deletes in the keyboard.

## 2. A cutling:// link from any app or web page can overwrite the value the keyboard types
Cutling/ShortcutRunner.swift `handle` (~:210-222); caller CutlingApp.swift:346.
- Steps: any page or app opens `cutling://shortcut-result?id=anything&name=<Shortcut name>&input=&result=<text>`.
- Before the diff an unknown `id` made `finish` a no-op. Now `handle` calls `ShortcutResults.save(value, name:, input:)` before looking at `waiting[id]`. `id` is never checked against a run this app started.
- Result: the "latest value" of that Shortcut is replaced with attacker text. The keyboard types it (an IBAN, a URL, a command).
- Should: save only for an id this app issued (persist issued ids with a timestamp for the late-result case, drop on use).
- UNSURE: whether the keyboard reads this value without a further tap. The sweep says it types the latest value.
- Hurts: everyone with Shortcut-result fill-ins. Security.

## 3. Keyboard delete can lose the queue entry, or lose the deletion to a remote fetch
**Status: held; fixed.** `delete` and `purgeExpired` now record the deletion (Recently Deleted in the app, the queue in the keyboard) before `save()` posts the notice. `mergeRemote` takes the queue in unconditionally at its top. A queued card that is live again is no longer simply dropped from the queue: it leaves the list unless it was changed after the keyboard's delete (the same rule as a remote record for a deleted card). The keyboard keeps pictures, so nothing is orphaned by a kill between the two writes.
CutlingStore.swift `softDelete` (non-MAIN_APP) and `mergeRemote`.
- The keyboard's `delete` does `save()` (posts the Darwin notice) and only then `DeletedElsewhere.append`. If the app handles the notice in between, it drains an empty queue and `listFileDate` now matches. If the keyboard is killed (77 MB) between the two calls, the entry is never written. The picture file is orphaned too.
- Then a remote record for that card arrives. `mergeRemote` only calls `reloadIfChangedOnDisk()`, which skips when the file date is unchanged, so it never drains the queue. The card is not in `recentlyDeleted` or `pendingDeletes`, so it is appended: the deleted card is live again.
- When the queue is finally read, `adoptDeletionsFromElsewhere` drops entries whose id is live (`filter { !liveIDs.contains }`). The keyboard deletion is lost for good.
- Should: append to the queue first, then save; drain the queue unconditionally at the top of `mergeRemote`.
- Hurts: keyboard users who delete while sync is on (narrow window; more likely with a killed keyboard).

## 4. A -> B -> A account round trip re-uploads cards another device deleted
**Status: held; fixed.** Holding an account now keeps what this device knew of it (record metadata, picture dates, when it left) in `HeldByAccount.json`. When that account signs back in, after a switch or after another account, its metadata becomes current again, so its cards are not taken for new ones and nothing another device deleted comes back. The engine drops its waiting changes on an account change (CKSyncEngine.h: "resets its internal state"), so the cards edited while the account was away are sent again on return, and Recently Deleted cards it still has records for are deleted (item 1). This also settles the last UNSURE bullet of item 9. A pin or drag made while signed out keeps the content's date and is not re-sent.
CloudKitSyncManager.swift `handleAccountChange` (.signIn, ~:676-682).
- A signs out (cards held for A, metadata kept). B signs in: `heldByAccount.removeValue(B) == nil` and held is non-empty, so `forgetAccountRecords()` clears all metadata. A signs back in: A's hold is released and no forget runs, but the metadata is already gone. Every A card counts as "never uploaded", so `uploadUnsyncedCutlings` sends all of them.
- Result: a card A deleted on another device in the meantime is brought back. The comment promises this does not happen.
- Should: keep per-account metadata, or on return run a fetch and honour tombstones before uploading.
- Hurts: shared devices, Apple ID changes (rare).

## 5. Held cards have no way back for someone who changed Apple ID
`holdCards` and the `recordForPendingChange` gate. Documented as a decision, so it is not a code error. Consequence: a person who moves to a new Apple ID keeps seeing all cards locally, but none of them ever reach the new account's other devices. The app shows nothing about it, and `heldByAccount` is never pruned (deleted cards stay in it). Previous behaviour uploaded them. UNSURE whether you want a "Sync these cards to this account" action before 2.0.

## 6. Refused saves stay in the engine's pending list (UNSURE)
**Status: held as a risk; fixed.** A save put in `heldSaves` (iCloud full, or an unknown error) is now removed from the engine's waiting list, so later sends no longer carry the held pictures; `retryHeldSaves` puts them back at the next start or foreground, and a card edited meanwhile is queued by its edit. The full state clears only when a save succeeds and no save is held.
CloudKitSyncManager.swift `.quotaExceeded` and `default` (~:813-825).
- The id goes into `heldSaves` but is never removed from `syncEngine.state.pendingRecordZoneChanges`; only `.saveRecord` of a missing card is dropped (`recordForPendingChange`). Every `flushPendingChanges()` (after each edit and on backgrounding) sends it again.
- Result with iCloud full: each edit re-uploads the held photos (cellular data) and fails again. This is the loop the comment says it avoids. If the failure is `batchRequestFailed` on other records, those go back into pending too.
- Should: remove the failed save from pending when it is put in `heldSaves`; `retryHeldSaves` re-adds it.
- Not verified how CKSyncEngine treats an unresolved failed save.
- Also: `setProblem(nil)` runs on any successful save while `heldSaves` is non-empty, so the iCloud-full state clears while saves are still held.

## 7. Intents that now throw where a value used to come back
**Status: held; fixed by your rule.** Get Cutling Text, Get Latest Cutling and Update Cutling Value return "" again where 1.x did, now with a dialog that says why: "Cutling not found", "That cutling is a picture, not text.", "No Cutlings Yet", "No text cutlings yet.", "The value is empty, so nothing was kept.", "Nothing to save." (empty name, where 2.0 had briefly asked for a value). Update Cutling Value throws only when the value could not be written to the App Group: the action itself failed, so it says "The value couldn't be kept. Try again." (new string, all 76 app locales). Its success now says "Saved!". Copy Cutling and Copy and Open Cutling still throw when nothing was copied: they never returned a value, so no shortcut tested one.
- UpdateCutlingValueIntent.swift:~51: an empty or whitespace `value` used to return "" and the shortcut went on. It now throws `emptyValue`, which aborts the person's shortcut. In ShortcutRunner flows it arrives through `x-error` as `.failed(message)` instead of `.nothing`. A shortcut that ends in "Update Cutling Value" on possibly empty output now errors on every empty run.
- GetLatestCutlingTextIntent / GetCutlingTextIntent: empty library, only pictures, or a picture target now throw instead of returning "". Shortcuts that tested the result with an If now stop with an error. Intended by sweep item 3, but it is a behaviour break for existing Shortcuts; consider a 1.x-compatible empty result for these two.
- OpenCutlingByIDIntent: now throws for a missing or expired card. The Siri and Spotlight phrase gets an error instead of silence (fine).

## 8. Longer callback URLs for Shortcut runs (UNSURE)
ShortcutRunner.swift `platformRun`. The input text is now repeated inside three callback URLs, each percent-encoded again inside the run URL. A 10,000-character input becomes several times larger than before. If iOS refuses the URL, `open` returns false and the run is `.failed(nil)` for inputs that worked in 1.x. Not measured. The text also now travels back in the callback.

## 9. Small
**Status: fixed, all four.** (a) `save()` no longer records the file's date after its write; the next look reads the file once and compares digests, and `load()` takes the date before reading. (b) Reviving a deleted card allows five minutes of clock difference (`changedAfterDelete`); inside that window the card is kept, since losing a recovery is worse than keeping a deleted card. (c) The keyboard's queue is now an append-only JSON-lines file (`deleted-elsewhere.jsonl`): the keyboard appends without reading the queue, and only the app reads it. (d) Waiting changes across sign-out: see item 4.
- CutlingStore.swift `save()`: `listFileDate` is read after the write. If another process writes in between, this process records their date as its own and the date check in `reloadIfChangedOnDisk()` never sees their change. The Darwin notice still covers the app, but the intent path relies on the date. Take the date from the write itself or compare digests.
- `mergeRemote` revive rule compares the record's `lastModifiedDate` with the local `deletedAt`: a recover on a device whose clock is behind the deleting device is ignored forever (devices diverge). Needs clock skew.
- `DeletedElsewhere.coordinate` decodes the whole queue on every keyboard delete. With thousands of deletions and the app never opened, that is unbounded in the 77 MB keyboard.
- UNSURE: whether CKSyncEngine keeps pending changes across `.signOut`. If it drops them, edits made while signed out never upload after the same account returns (metadata is kept, so `uploadUnsyncedCutlings` skips those cards).

## Checked, no defect found
`restore` (limits, expiry cleared, purge timer), `duplicate`, the held-card gate on `KeyboardSyncHelper` and `ShareView` uploads (they only add new cards), image upload date tracking across conflict and unknownItem, `needsUpload` loop (ends after one resend; the sub-millisecond date compare is old behaviour), 1.x -> 2.0 upgrade with existing metadata (empty `UploadedImageDates` just sends pictures once).
