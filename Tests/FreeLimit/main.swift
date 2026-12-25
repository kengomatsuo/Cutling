import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

// Who paid for the app itself: everyone but those who took it while it was free.
func day(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }
check(FreeLimit.wasBought(on: day("2026-12-07T09:00:00Z")), "a buyer before the free window is unlocked")
check(FreeLimit.wasBought(on: day("2026-12-17T11:59:59Z")), "the last second before the free window counts as bought")
check(!FreeLimit.wasBought(on: day("2026-12-17T12:00:00Z")), "the free window opens at noon UTC on 17 Dec")
check(!FreeLimit.wasBought(on: day("2026-12-25T00:00:00Z")), "a free copy meets the limit")
check(!FreeLimit.wasBought(on: day("2026-12-31T23:59:59Z")), "the free window's last second is free")
check(FreeLimit.wasBought(on: day("2027-01-01T00:00:00Z")), "the window closes at midnight UTC on 1 Jan")
// The price goes up on 2 Jan at the earliest; that day starts first at UTC+14, 10:00 UTC on 1 Jan.
check(FreeLimit.wasBought(on: day("2027-01-01T10:00:00Z")), "the first storefront's buyer on 2 Jan is unlocked")
check(FreeLimit.wasBought(on: day("2013-08-01T07:00:00Z")), "a sandbox copy counts as bought")

// The count leaves out the starter.
check(FreeLimit.counted(total: 5, starterPresent: true) == 4, "Try Me does not count")
check(FreeLimit.counted(total: 5, starterPresent: false) == 5, "no starter, all count")
check(FreeLimit.counted(total: 0, starterPresent: true) == 0, "never negative")
check(FreeLimit.counted(total: 5, samples: 2) == 3, "both samples are left out")
check(FreeLimit.counted(total: 1, samples: 2) == 0, "samples never make the count negative")

// Five counted cutlings block the sixth; four do not.
check(FreeLimit.blocks(counted: 5, limit: 5, unlocked: false), "5 of 5 blocks")
check(!FreeLimit.blocks(counted: 4, limit: 5, unlocked: false), "4 of 5 allows")
check(!FreeLimit.blocks(counted: 5000, limit: 5, unlocked: true), "unlocked never blocks")
// Several items that would pass the limit wait together, none partly.
check(FreeLimit.blocks(counted: 4, adding: 2, limit: 5, unlocked: false), "4 plus 2 blocks")
check(!FreeLimit.blocks(counted: 3, adding: 2, limit: 5, unlocked: false), "3 plus 2 fits")
// Try Me plus four own cutlings leaves room for one.
check(!FreeLimit.blocks(counted: FreeLimit.counted(total: 5, starterPresent: true), limit: 5, unlocked: false), "Try Me + 4 allows")

// The keyboard's toast.
check(FreeLimit.saveNote(countedAfterSave: 3, limit: 5, unlocked: false) == .plain, "3rd is plain")
check(FreeLimit.saveNote(countedAfterSave: 4, limit: 5, unlocked: false) == .oneLeft, "4th says one left")
check(FreeLimit.saveNote(countedAfterSave: 5, limit: 5, unlocked: false) == .last, "5th says last")
check(FreeLimit.saveNote(countedAfterSave: 4, limit: 5, unlocked: true) == .plain, "unlocked is plain")
check(FreeLimit.saveNote(countedAfterSave: 5, limit: 5, unlocked: true) == .plain, "unlocked 5th is plain")

// A waiting item lives 24 hours.
let t = Date(timeIntervalSince1970: 1_000_000)
check(!FreeLimit.isStale(createdAt: t, now: t.addingTimeInterval(24 * 3600)), "exactly 24 h is kept")
check(FreeLimit.isStale(createdAt: t, now: t.addingTimeInterval(24 * 3600 + 1)), "past 24 h is dropped")

if failures == 0 { print("FreeLimit: all passed") } else { print("FreeLimit: \(failures) failed"); exit(1) }
