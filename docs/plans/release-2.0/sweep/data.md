# Data sweep (CutlingStore, sync, intents, extensions)

Read by hand: `bun run scan` does not exist in this repo, and nothing was run on a device or simulator. Each entry says how it was
established. Ranked by how many people it hurts. Paths are under /Users/hafang/Repositories/Cutling.

## Account question to check

The alert shown once after an iCloud account signs out or is switched (`PreviousAccountQuestion` in Cutling/CutlingApp.swift) has its title, message and two buttons in all 76 `Cutling/*.lproj/Localizable.strings`. The values follow the "Keep on My iPhone" / "Delete from My iPhone" choice iOS gives when an account leaves, with "this device" in place of the device name, and reuse each file's own word for cutlings and its own form of address. They were written from memory, not checked against a device's Settings in each language.

- **Button wording against Apple's.** Apple's own buttons were not read in each language: de Auf diesem Gerät behalten / Von diesem Gerät löschen, fr Garder sur cet appareil, es Conservar en este dispositivo, it Mantieni su questo dispositivo, nl Bewaar op dit apparaat / Verwijder van dit apparaat, ja このデバイスに残す, ko 이 기기에 유지, zh-Hans 保留在此设备上, zh-Hant 保留在此裝置上 / 從此裝置刪除. In pt and pt-PT "Apagar" was chosen over pt-BR "Excluir", which the file uses elsewhere ("Excluir Cutling?").
- **"Account" word.** de uses iCloud-Account (Apple's German says Account); ru/uk учетная запись / обліковий запис; zh-Hans 账户 against zh-Hant 帳號; hr/sr račun / налог. Apple may write some of these differently.
- **Gendered address in the message.** ru вышел, uk вийшов, bg излязъл, he תשמור/תמחק and pl zalogowany are written in the masculine, as these files already address the reader. A neutral form may read better.
- **Indic, Urdu, Filipino and Swahili messages.** These were written fresh and not checked by a native reader: hi, bn, gu, kn, ml, mr, or, pa, ta, te, ur, fil, sw. The "no longer signed in" and "so it stays in that account" clauses are the likeliest to sound stiff.
- **Regional folders that copy their base language** (en-GB/AU/CA/IN, de-DE, fr-FR, fr-CA, es-ES, pt-BR, nl-NL, ar-SA, bn-BD, sl-SI, ur-PK and the -IN Indic folders). es-MX and pt-PT have their own values. fr-CA uses the French text, with the space before "?" that this file already uses.

## 1. Restoring an auto-deleted cutling puts it back, then it expires again
**Status: fixed.** `restore` clears an Auto-Delete date already past (a future one stays), reschedules the purge timer, checks every limit through `canAdd(cutling)` and uploads at once. A recovered card stays.
Cutling/CutlingStore.swift:826-839 (`restore`)
- Person: sets Auto-Delete on a cutling, it expires, they open Recently Deleted and tap Restore.
- Happens: `restore` appends `deleted.cutling` with its old `expiresAt` (already in the past) and saves. It never clears or moves the
  date. The next `load()` (the next foreground, `CutlingApp.swift:373`), `loadIfChanged` or the BG task calls `purgeExpired()` (:463),
  which moves it straight back to Recently Deleted and enqueues a CloudKit delete. Restore also does not call `schedulePurgeTimer`.
- Should: restore clears `expiresAt`, or the UI asks for a new one. A restored card must stay.
- How I know: code read. `isExpired` is `expiresAt <= Date()`; nothing in `restore` or `RecentlyDeletedView.swift:248-273` touches it.
- Who loses: everyone who uses Auto-Delete and recovers an item. It looks like Restore worked, and the card is gone at the next launch.
- Fix: `cutling.expiresAt = nil` in `restore` (or keep it only if still in the future).

## 2. A cutling the person deleted comes back from sync
**Status: fixed.** Every remote path (engine fetch, the KVS query, a save conflict) now goes through one main-actor `CutlingStore.mergeRemote`, which first reloads the list from disk. A record for a card this device deleted (in Recently Deleted, or with its delete still waiting) is skipped unless the record changed after the delete, meaning another device recovered or edited it since; then the card comes back, leaves Recently Deleted and its waiting delete is dropped. `enqueueSave` and `enqueueDelete` now cancel each other's waiting change for the same card.
Cutling/CloudKitSyncManager.swift:271-325 (`directFetchFromCloudKit`), :523-530 (`applyRemoteChanges`)
- Person with two devices deletes a card on the phone while offline, or in the second before `flushPendingChanges` finishes. The
  other device's KVS poke (`didChangeExternally`, fired on every foreground) runs `directFetchFromCloudKit`.
- Happens: that query returns every record still on the server, and the merge appends any whose id is not in `store.cutlings`
  (:312-314), with no look at `recentlyDeleted` or at the engine's pending `.deleteRecord`. The deleted card is live again, and its id
  is also in Recently Deleted. The pending delete then lands on the server, so the other devices drop it while this one keeps a zombie.
  An edit of the zombie recreates the record. The same append happens at :528 when a remote edit arrives for an id the person just
  deleted.
- Should: skip ids that are in `recentlyDeleted` or pending delete. The comment promises "never delete", but nothing promises "never
  resurrect".
- How I know: code read; the timing window is not reproduced.
- Fix: before appending, drop remote ids found in `store.recentlyDeleted` and in `syncEngine.state.pendingRecordZoneChanges` deletes.

## 3. Intents say they did something they did not
**Status: fixed (a to d); e held as designed.** Copy Cutling and Copy and Open Cutling share one copy (`CutlingIntentCopy`) that throws "Cutling not found" for a missing or expired card and "The picture for this cutling is missing, so nothing was copied." for a missing file; Copy and Open sets the Copied banner only after a real copy. Save Text says "Saved the first N characters." when the text was cut, and refuses with the total-limit reason when the 5,000,000 characters are used up: `canAdd(.text)` now refuses when `textLimit` is 0, so `canAdd` and `textLimit` agree for every caller. Get Cutling Text and Get Latest return "" as 1.x did (a shortcut that tests the result goes on) with a dialog saying why: "Cutling not found", "That cutling is a picture, not text.", "No Cutlings Yet" or "No text cutlings yet.". Only an action that itself failed throws (the copies when nothing was copied; Update Cutling Value when the App Group cannot be written); see data-review.md 7. e: blanks are kept as written on purpose (Siri and Shortcuts fill none; `Placeholders.Context.latest`), so "Copied" is true; Copy now uses the same context as Get Text, so Shortcut results type their latest value instead of their braces. Update Cutling Value returns "" with "The value is empty, so nothing was kept." for an empty value, and "Saved!" when kept. The keyboard's own clip cut (KeyboardViewController) is the keyboard owner's: it already passes `shortened` to `flashAdded`, and its `canAdd(.text)` guard now refuses an add when the total is used up, so no empty clip is saved. Six new strings, natively written in all 76 locales of Cutling (the total-limit one also in CutlingShare and CutlingAction).
a) Cutling/CopyCutlingIntent.swift:47-52 (known). An image whose file is gone copies nothing and still returns "Copied". Missing or
   expired cutlings answer "No Cutlings Yet", which reads as an empty library.
b) Cutling/OpenCutlingByIDIntent.swift:49-62. Same missing-file case (the Siri phrases "Copy/Paste/Get X from Cutling" run this one).
   It returns no dialog at all for a missing or expired cutling, and for the missing file it still sets `pendingCopiedCutlingID`, so the
   app shows the "Copied" banner over an unchanged clipboard.
c) Cutling/SaveTextToCutlingIntent.swift:42-62. The value is cut with `prefix(store.textLimit(excluding: nil))` and the answer is
   "Saved!" with no word of the cut. A 12,000-character Shortcut input saves 10,000 characters. When the 5,000,000-character total is
   used up, `textLimit` is 0, `canAdd(.text)` does not look at the total, and an empty-valued cutling is saved with "Saved!". The Share
   sheet refuses over-long text (`ShareView.makeCutling` -> `fits`); the intent path loses text instead. Same cut in the keyboard:
   CutlingKeyboard/KeyboardViewController.swift:2126-2129.
d) Cutling/GetCutlingTextIntent.swift:29 and GetLatestCutlingTextIntent.swift:21. An image cutling, or a library holding only images,
   gives "No Cutlings Yet", with empty text going on into the person's Shortcut.
e) Cutling/CopyCutlingIntent.swift:41: `copyFilled(cutling)` passes no values, so a cutling with fill-in blanks is copied with its
   blanks as written and "Copied" is said (UNSURE of the exact text, `Placeholders` not read through).
- Fix: return a failure dialog, or throw, when nothing was copied; say "Saved, cut to 10,000 characters" (or refuse like Share); make
  `canAdd` and `textLimit == 0` agree.

## 4. "Get Latest Cutling" returns the last edited card, not the last saved
**Status: fixed.** Ordered by `createdDate` (synced since `productionHasMetadataFields` is true).
Cutling/GetLatestCutlingTextIntent.swift:20-22. The description says "most recently saved"; the code takes the max `lastModifiedDate`.
Editing an old card, a sync merge from another device, or a restore (`restore` stamps `lastModifiedDate`) makes it "latest". A Shortcut
that types the latest clip types the wrong text. Fix: sort by `createdDate`.

## 5. Pins do not sync in a release build
**Status: needs the owner.** Production rejects a record carrying a field its schema lacks, and no CloudKit management token is on this Mac or in the vault, so the production schema could not be read (`xcrun cktool get-teams` has no token). Question: is the `pinned` field (Int64) on the `Cutling` record type deployed to production in the CloudKit Console (iCloud.com.matsuokengo.Cutling, Schema, Deploy Schema Changes)? If yes, flip `CloudKitSchema.productionHasPinnedField` to true in Cutling.swift before 2.0 ships; if not, deploy it first, then flip. Until then a pin stays on its device.
Cutling/Cutling.swift:751 `productionHasPinnedField = false`, so `writesPinnedField` is false in release (CloudKitSyncManager.swift:412,
KeyboardSyncHelper.swift:99, ShareView.swift:~985). Pinned state and the "moves only inside its group" order stay on one device. The
sortOrders that sync were computed against the pinned grouping of the device that dragged, so the other device shows mixed order.
UNSURE whether the field is already in the production schema; if it is, the flag must be flipped before 2.0 ships. Gate item.

## 6. Failed uploads are swallowed (iCloud full, assets, rate limit)
**Status: fixed in the data layer; the screen that shows it is the screens owner's.** The rate-limit part did not hold: `CKSyncEngine` retries `requestRateLimited`, `zoneBusy`, `networkFailure`, `serviceUnavailable`, `notAuthenticated`, `accountTemporarilyUnavailable` itself, after `retryAfterSeconds` (CKSyncEngine.h, Error Handling); those cases now say so. `quotaExceeded` (and any unknown error) keeps the save in `HeldSaves.json` instead of dropping it, offers it again at the next start or foreground (not in a loop while iCloud is full) and sets `CutlingStore.syncProblem = .iCloudFull`, cleared by the next successful save. `batchRequestFailed` and `assetFileNotFound` are sent again. For the screens owner: show `store.syncProblem == .iCloudFull` (for example in Settings' iCloud row: changes are waiting because iCloud storage is full).
Cutling/CloudKitSyncManager.swift:736-743. Only a few CKError codes are handled; `quotaExceeded`, `limitExceeded`, `assetFileNotFound`,
`requestRateLimited` and `batchRequestFailed` hit `default` and only log a fault. The pending change stays; nothing tells the person. A
person with many photos and a full iCloud sees a normal "synced" state while the other devices never get the pictures. Fix: surface a
sync error state and retry rate limits after `retryAfterSeconds`.

## 7. Keyboard-purged expired cutlings are not recoverable and not deleted from iCloud
**Status: fixed (same as keyboard.md 10).** One rule in every process (`CutlingStore.softDelete`): a card leaving the list, deleted or expired, goes to Recently Deleted with its picture kept and is deleted from iCloud. The app does both at once; the keyboard (no Recently Deleted, 77 MB) queues it in `Lists/deleted-elsewhere.json` (`DeletedElsewhere`, file-coordinated), and the app takes the queue in at every load and reload. The keyboard's own Delete took the same hard-delete path and is covered too. With finding 2's fix, a queued card is not re-added by a KVS fetch.
Cutling/CutlingStore.swift:463-498. In the keyboard (non-MAIN_APP) `purgeExpired` removes the item and hard-deletes the image file; it
does not go to Recently Deleted and no `enqueueDelete` is sent (the app only reloads the file). The app's own purge soft-deletes (:475).
So the same expiry is recoverable or not by who noticed first. The record stays on CloudKit and the next KVS direct fetch (finding 2)
re-adds it with its old picture, until the next launch purges it again. Fix: the app, on `loadIfChanged`, compares the ids that left
and soft-deletes and enqueues them.

## 8. A snapshot hop can overwrite a local change (conflict path)
**Status: fixed.** The conflict handler no longer copies the list and replaces it later: it merges the server record through `mergeRemote` (one main-actor read and write, starting with `reloadIfChangedOnDisk()`), and the silent-push and KVS paths take the same function. Every store change (`add`, `update`, `delete`, `setPinned`, `setSortOrders`, `duplicate`, `restore`) also starts with `reloadIfChangedOnDisk()`, and `save()` records the file date it wrote so that check stays cheap.
Cutling/CloudKitSyncManager.swift:700-720. The conflict handler copies `store.cutlings`, then hands `applyRemoteChanges(final_)` to a
separate `Task { @MainActor }`. A card added or edited in between is replaced, and `recordForPendingChange` (:618-626) then finds no
cutling for its pending save and removes it, so that card never uploads. Narrow window, whole-list overwrite. Same pattern in the
silent-push wake: the app's in-memory list can be stale against a keyboard write, and `applyRemoteChanges` (CutlingStore.swift:1096)
replaces and saves the whole list; the keyboard's upload brings its card back only when iCloud sync is on.
Fix: apply inside one `MainActor.run` that reads and writes the list, and call `reloadIfChangedOnDisk()` first.

## 9. Pin and reorder cannot win a conflict
**Status: fixed.** `Cutling.merging(remote:onto:localPending:)`: while this device holds an unsent change to a card, the local copy wins an equal date, and keeps its pin and place even when another device's newer edit brings the content. The merge reads the waiting saves from the engine's state; `needsUpload(over:)` re-sends a copy whose date, place or pin differs from the record (a record without the pin field says nothing about the pin, so no upload loop in release).
Cutling/CutlingStore.swift:764-802 (`setPinned`, `setSortOrders`) leave `lastModifiedDate` alone on purpose, and
`Cutling.merging` (Cutling.swift:~628) lets an equal date mean "remote wins". A pin or drag made offline, or before the upload landed,
is reverted by any KVS direct fetch that returns the older record (the dates are equal), then the reverted copy uploads. UNSURE of how
often; needs two devices. Fix: a separate modified date for order/pin, or skip merging a record while its save is pending.

## 10. Another iCloud account gets the first account's cutlings
**Status: fixed.** On sign-out or a switch, every card on the device is held for the account that left (`HeldByAccount.json`, by user record name); `recordForPendingChange`, the one gate every upload passes, never sends a held card. When that same account signs back in, what this device knew of it (record metadata, picture dates) is current again and the cards edited while it was away are sent; another account's sign-in starts with no records (data-review.md 4). Sign-in no longer re-sends every card (it uploads only cards never uploaded), so a card another device deleted while this one was signed out is not brought back. Decision taken: the cards stay on the device rather than being deleted as Apple's header suggests for sign-out and switch (CKSyncEngineEvent.h), since a held card is recoverable and a deleted unsynced one is not. Doubt for the owner, in one line: a phone handed to someone else keeps showing the first person's cards locally (never uploaded to the new account); say if a switch should remove them instead.
Cutling/CloudKitSyncManager.swift:636-644. On `.switchAccounts` and `.signOut` only the metadata is cleared; the local list stays and
`uploadUnsyncedCutlings` treats every card as new, so the next account receives the previous person's cutlings (passwords, addresses).
Also on `.signIn` everything is re-uploaded, which brings back items another device deleted while this one was signed out. UNSURE if
intended ("keep local data"). Apple's guidance for CKSyncEngine is to clear local data on a switch.

## 11. Shortcut results are dropped if iOS ended the app during the hop
**Status: needs the ShortcutRunner owner (file not mine, being edited).** The callback carries only `id`, so after iOS ends the app the result cannot be named. Needed in ShortcutRunner.swift: add `name` (and `input` when given) to the `x-success` URL's query in `platformRun`, and in `handle` for `shortcut-result` call `ShortcutResults.save(clean, name:, input:)` from those query items before `finish`. `ShortcutResults.save` is now file-coordinated, so the second save from `run` is harmless.
Cutling/ShortcutRunner.swift:198-206 and ShortcutRunner.swift:~170 (`handle`). A result comes back as `cutling://shortcut-result`; if
the app was killed while Shortcuts ran, `waiting[id]` is empty, `finish` is a no-op and `ShortcutResults.save` (only called from `run`)
never runs, so the "latest value" the keyboard types is not updated, contrary to the file's "every result is kept". A result arriving
after the 60 s timeout is lost the same way. Fix: save in `handle` before resuming the waiter.

## 12. Limits other paths can pass
**Status: fixed, except the Mac item.** New `canAdd(_ cutling:)` checks the count caps and that the text fits what is left of the per-cutling and total character caps; `restore`, `duplicate` and `savePending` use it (`restoreBlockReason` gives the reason). Duplicate now keeps `userSetInputType`, pin, format, colour, Auto-Delete, keywords and learned words (copied in `CutlingWords` under the new id) and refuses an image whose file is gone. The Share sheet's batch did not hold: `save()` calls `makeCutling` after each `add`, so every item's `fits` sees the running total. The Mac `promoteHistoryToSaved` cut stays: the store cannot tell the person, so the Mac picker owner should show that a promoted item was shortened (or check `isTextTooLong` first). For the screens owner: Recently Deleted's `recover` checks only `needsUnlock` before animating the card out; when `store.restoreBlockReason(item)` is non-nil it should show that reason instead, and both Duplicate callers can show why `duplicate` returned false.
- Cutling/CutlingStore.swift:826 `restore`: checks only the free limit, not `canAdd`, so delete one, add one, restore passes 5,000 text
  or 500 image, and the total character cap.
- :557-581 `duplicate`: `canAdd` ignores the 5,000,000-character total, so duplicates of long text pass it. It also drops
  `userSetInputType` (the copy's input types are re-detected, discarding the person's choice) and, for an image whose file is gone,
  makes an image cutling with no picture.
- :689 `savePending` and the Share sheet check items one by one against `textLimit`, not against the total across the batch.
- :1273 Mac `promoteHistoryToSaved` truncates to 10,000 characters silently.

## 13. Sorting uploads every picture again
**Status: fixed.** A record goes up with its picture only when it is new or the picture file changed since its last upload (`UploadedImageDates.json`, committed when the save succeeds); otherwise the field is left unset and the server keeps its picture. A conflict re-send still sends the picture, as before.
Cutling/CutlingStore.swift:605-624 and :1104. Sort, reverse and drag via the menu enqueue every cutling, and
`record(for:)` attaches a fresh `CKAsset` for each image (CloudKitSyncManager.swift:417-421). 500 photos are re-sent on one sort, using
cellular data and iCloud quota (see 6). Fix: set the asset only when the image file changed.

## 14. Smaller
**Status: fixed (a, b, c); d logged.** `storeImage` writes atomically; engine state, record metadata and the new side files write atomically; `ShortcutResults.save` is one coordinated read-modify-write; an unreadable list file is now logged as a fault (the list in memory still stays, and the file is read again once it changes).
- Cutling/CutlingStore.swift:907-913 `storeImage` writes the picture non-atomically over `<id>.png`; a kill (the keyboard has 77 MB)
  mid-write corrupts the only copy of an edited picture. Use `.atomic`.
- CloudKitSyncManager.swift:332-354 engine state and record metadata are written non-atomically.
- ShortcutResults.swift:50-61 read-modify-write of one JSON by several processes; two writers can lose one result. Low.
- Cutling/CutlingStore.swift:404-428 `loadIfChanged` after a decode failure keeps the old list and the new digest is already stored,
  so a corrupt file is never retried until it changes (no wipe, correct) but also never reported.

## Not checked (UNSURE)
**Status: the stale-store case is fixed:** every intent that reads or writes the store calls `reloadIfChangedOnDisk()` first, and every store change does too. The iOS 17, reinstall and widget items stay unchecked.
- Whether a suspended app process receives the Darwin "cutlingsChanged" when an intent wakes it. `CopyCutlingIntent`, `Search`,
  `GetLatest` and `SaveText` use `CutlingStore.shared` without `reloadIfChangedOnDisk()`; if the notice is missed, a Shortcut sees a list
  that lacks what the keyboard added, and `SaveText`'s `add` then writes the stale list over the keyboard's card (lost update).
  Only the keyboard calls `reloadIfChangedOnDisk` (KeyboardViewController.swift:464).
- iOS 17 behaviour was read only through `#available` guards; nothing run on an iOS 17 simulator.
- Reinstall: the engine state and `Lists/` live in the same container, so both go; I did not run it.
- CutlingWidgets controls only open the app (no store writes); CutlingAction only reads the store.
