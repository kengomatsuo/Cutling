//
//  CutlingStore.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import Foundation
import Combine
import CryptoKit
import UniformTypeIdentifiers
import os.log
#if MAIN_APP
import AppIntents
#endif

#if os(iOS)
import UIKit
import SwiftUI
#endif
#if os(macOS)
import AppKit
import SwiftUI
#endif

nonisolated let appGroupID = "group.com.matsuokengo.Cutling"

/// A list the store keeps as a JSON file in the App Group container. iOS refuses an app's
/// UserDefaults past about 4 MB, and 1,000 full-length text cutlings in CJK or emoji reach
/// that alone, so the lists left UserDefaults; `legacyKey` is where they lived before.
private enum StoredList: String {
    case cutlings = "cutlings.json"
    case recentlyDeleted = "recently-deleted.json"
    case history = "history.json"
    case folders = "folders.json"

    /// Where the list lived in UserDefaults before it had a file; folders never did.
    var legacyKey: String? {
        switch self {
        case .cutlings: "savedCutlings"
        case .recentlyDeleted: "recentlyDeletedCutlings"
        case .history: "cutlingHistory"
        case .folders: nil
        }
    }
}

// MARK: - Free Limit

/// Cutling is free to download from `freeSince`, holds `freeLimit` cutlings for free, and a one-time purchase
/// (`productID`) unlocks the rest. Every copy acquired before `freeSince` was bought at full price, so it stays
/// unlocked. The main app works out the answer (PurchaseManager) and keeps it in the App Group's defaults, where
/// the extensions, which cannot run StoreKit purchases, read it.
enum Unlock {
    nonisolated static let freeLimit = 5
    nonisolated static let productID = "com.matsuokengo.Cutling.unlock"
    /// Just after the App Store price becomes free on 17 Dec 2026 (App Store Connect's price schedule, with the 2.0
    /// in-app event): noon UTC is past that day's midnight in every storefront, so whoever paid, or redeemed a promo code,
    /// before the change counts as a buyer. A copy taken free in the few hours between counts as one too, which favours
    /// the person; a date before the change would ask a buyer to pay again.
    nonisolated static let freeSince = Date(timeIntervalSince1970: 1_797_508_800) // 2026-12-17T12:00:00Z
    nonisolated static let defaultsKey = "unlocked"
    nonisolated static let changedNotification = "com.matsuokengo.Cutling.unlockChanged"

    /// True when this copy may hold more than `freeLimit` cutlings.
    nonisolated static var isUnlocked: Bool {
        #if canImport(Sparkle)
        return true // the direct-download Mac build has no App Store purchase to check
        #else
        // Not worked out yet (first launch offline, a past buyer on a new device): saving is allowed, and the main
        // app checks again once the App Store answers. A wrong guess favours the person.
        return UserDefaults(suiteName: appGroupID)?.object(forKey: defaultsKey) as? Bool ?? true
        #endif
    }

    /// Records the main app's answer and tells the other processes.
    nonisolated static func record(_ unlocked: Bool) {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard defaults?.object(forKey: defaultsKey) as? Bool != unlocked else { return }
        defaults?.set(unlocked, forKey: defaultsKey)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(changedNotification as CFString), nil, nil, true
        )
    }
}

// MARK: - Waiting items

/// Items an extension or a Shortcut could not save at the free limit. They wait in the App Group's `Pending/` folder
/// until the app's unlock sheet saves them, drops them when it closes, or 24 hours pass. A second arrival replaces
/// the first. Design: docs/plans/unlock/cards.md U3.
enum PendingCutlings {
    private struct Manifest: Codable {
        var createdAt: Date
        /// The person pressed Unlock in the Share sheet: the app saves these whenever it finds itself unlocked, even if
        /// no link opened it (the sheet could not open the app). The keyboard's clip is saved only by its own link.
        var savesOnUnlock: Bool
        var items: [Cutling]
    }

    nonisolated private static var directory: URL {
        let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return root.appendingPathComponent("Pending", isDirectory: true)
    }

    nonisolated private static var manifestURL: URL { directory.appendingPathComponent("pending.json") }

    /// Writes the items (an image cutling's bytes in `images`, by its id), replacing what waited before.
    @discardableResult
    nonisolated static func write(_ items: [Cutling], images: [UUID: Data] = [:], savesOnUnlock: Bool, now: Date = Date()) -> Bool {
        clear()
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var stored = items
            for index in stored.indices where stored[index].kind == .image {
                guard let data = images[stored[index].id] else { continue }
                let filename = stored[index].id.uuidString + ".png"
                try data.write(to: directory.appendingPathComponent(filename))
                stored[index].imageFilename = filename
            }
            let manifest = Manifest(createdAt: now, savesOnUnlock: savesOnUnlock, items: stored)
            try JSONEncoder().encode(manifest).write(to: manifestURL, options: .atomic)
            return true
        } catch {
            clear()
            return false
        }
    }

    /// What waits, or nil when nothing does or it is older than 24 hours (which is then deleted).
    nonisolated static func read(now: Date = Date()) -> (items: [Cutling], savesOnUnlock: Bool)? {
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        if FreeLimit.isStale(createdAt: manifest.createdAt, now: now) { clear(); return nil }
        return (manifest.items, manifest.savesOnUnlock)
    }

    nonisolated static func imageData(for cutling: Cutling) -> Data? {
        guard let filename = cutling.imageFilename else { return nil }
        return try? Data(contentsOf: directory.appendingPathComponent(filename))
    }

    nonisolated static func clear() {
        try? FileManager.default.removeItem(at: directory)
    }
}

// MARK: - Deletions from other processes

/// Cutlings a process without Recently Deleted removed (the keyboard: a delete, or an Auto-Delete expiry it noticed first).
/// They wait in the App Group's `Lists/deleted-elsewhere.json`, pictures kept, until the app moves them to Recently Deleted
/// and deletes them from iCloud, so a deletion is recoverable and reaches the other devices whichever process made it.
/// A queue rather than the Recently Deleted file itself: that file holds 30 days of whole cutlings, too much to decode in
/// the keyboard's 77 MB.
enum DeletedElsewhere {
    static func url(in listsDirectory: URL) -> URL { listsDirectory.appendingPathComponent("deleted-elsewhere.jsonl") }

    /// Adds each cutling as one JSON line at the end of the file, without reading what is queued: the keyboard's cost stays the
    /// same however many deletions wait for an app that has not opened in weeks.
    static func append(_ items: [DeletedCutling], in listsDirectory: URL) {
        guard !items.isEmpty else { return }
        let encoder = JSONEncoder()
        var lines = Data()
        for item in items {
            guard let line = try? encoder.encode(item) else { continue }
            lines.append(line)
            lines.append(0x0A)
        }
        let target = url(in: listsDirectory)
        var error: NSError?
        unsafe NSFileCoordinator().coordinate(writingItemAt: target, options: .forMerging, error: &error) { url in
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: lines)
            } else {
                try? lines.write(to: url, options: .atomic)
            }
        }
    }

    /// Everything queued, emptying the queue. Only the app reads it.
    static func drain(in listsDirectory: URL) -> [DeletedCutling] {
        let target = url(in: listsDirectory)
        guard FileManager.default.fileExists(atPath: target.path) else { return [] }
        var taken: [DeletedCutling] = []
        var error: NSError?
        unsafe NSFileCoordinator().coordinate(writingItemAt: target, options: .forDeleting, error: &error) { url in
            guard let data = try? Data(contentsOf: url) else { return }
            let decoder = JSONDecoder()
            taken = data.split(separator: 0x0A).compactMap { try? decoder.decode(DeletedCutling.self, from: Data($0)) }
            try? FileManager.default.removeItem(at: url)
        }
        return taken
    }
}

// MARK: - Cutling Limits

/// The caps keep the keyboard extension under the memory iOS gives keyboards: 77 MB of
/// phys_footprint on every supported iPhone (com.apple.keyboard-service in the jetsam
/// properties of iOS 18.0 and 27.2.1, docs/research/keyboard-memory-limits.md). The keyboard
/// holds every text cutling in memory, about 2.3 MB per 1,000 at full length; photos cost
/// almost nothing, since its grid reuses cells and draws 300 px thumbnails kept on disk.
/// Measured in the iOS 27.2 simulator with every text at full length and 12 MP photos,
/// scrolling the whole grid and copying a photo (scripts/keyboard-memory.sh): 1,000 text with
/// 500 photos peaks at 51 MB, 10,000 text at 65 MB, 10,000 text with 500 photos at 72 MB,
/// too close to the limit. 5,000 text with 500 photos peaks at 59 MB.
extension CutlingStore {
    /// Maximum number of image cutlings allowed
    nonisolated static let maxImageCutlings = 500

    /// Maximum number of text cutlings allowed
    nonisolated static let maxTextCutlings = 5000

    /// Maximum character length for a single text cutling's value.
    nonisolated static let maxTextLength = 10_000

    /// Characters across every text cutling together: the keyboard loads every value. On the iOS 27.2
    /// simulator, 500 cutlings of 10,000 characters with 500 images peaked at 58.5 MB against the keyboard's
    /// 77 MB, with previews drawing only their first 150 characters (Cutling.preview).
    nonisolated static let maxTotalTextCharacters = 5_000_000

    /// Total limit across both types
    nonisolated static let maxTotalCutlings = maxTextCutlings + maxImageCutlings

    /// Maximum number of clipboard history entries to retain (FIFO, device-local).
    nonisolated static let maxHistoryCutlings = 50
    
    /// Check if a text value exceeds the character limit.
    func isTextTooLong(_ text: String) -> Bool {
        text.count > Self.maxTextLength
    }
}

@MainActor
class CutlingStore: ObservableObject {
    static let shared = CutlingStore()

    #if DEBUG && os(macOS)
    /// Screenshot runs on Mac use a throwaway store.
    nonisolated static var isMacSnapshotMode: Bool {
        ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE")
    }
    #endif

    @Published var cutlings: [Cutling] = [] {
        didSet { cachedTextCharacters = nil }
    }
    private var cachedTextCharacters: Int?

    /// Characters across every text cutling, counted once per change.
    var totalTextCharacters: Int {
        if let cached = cachedTextCharacters { return cached }
        let total = cutlings.reduce(0) { $0 + ($1.kind == .text ? $1.value.count : 0) }
        cachedTextCharacters = total
        return total
    }

    /// How long a text cutling may be: the per-cutling cap, or less when the total across all of them is
    /// nearly used. `id` leaves out the cutling being edited, whose own text is being replaced.
    func textLimit(excluding id: UUID?) -> Int {
        let own = id.flatMap { id in cutlings.first { $0.id == id } }.map { $0.kind == .text ? $0.value.count : 0 } ?? 0
        return max(0, min(Self.maxTextLength, Self.maxTotalTextCharacters - (totalTextCharacters - own)))
    }
    @Published var lastAddedCutlingID: UUID?
    /// The library's folders in their order (`CutlingFolder.ordered`), kept in `folders.json` beside the cutlings.
    @Published private(set) var folders: [CutlingFolder] = []
    /// Auto-captured clipboard history (Mac only). Device-local, not synced via CloudKit.
    @Published var historyCutlings: [Cutling] = []
    #if MAIN_APP
    @Published var isSyncing: Bool = false
    @Published var recentlyDeleted: [DeletedCutling] = []

    /// Set by CutlingApp when iCloud sync is enabled.
    var syncManager: CloudKitSyncManager?

    #if os(macOS)
    /// Starts the CloudKit sync engine at runtime (idempotent). macOS toggles
    /// iCloud from the Welcome wizard and Settings; unlike iOS these live
    /// outside the main scene tree, so they call this directly instead of
    /// relying on a scene-level `.onChange`. Without it, enabling iCloud does
    /// nothing until the next launch.
    @MainActor
    func startCloudSyncIfNeeded() {
        guard syncManager == nil else { return }
        let manager = CloudKitSyncManager(store: self)
        syncManager = manager
        Task { await manager.start() }
        // Mirror to app group + KVS so the keyboard extension and other
        // devices see the enabled state.
        UserDefaults(suiteName: appGroupID)?.set(true, forKey: "iCloudSyncEnabled")
        NSUbiquitousKeyValueStore.default.set(true, forKey: "iCloudSyncEnabled")
    }

    /// Tears down the CloudKit sync engine at runtime and clears the flags.
    @MainActor
    func stopCloudSync() {
        if let manager = syncManager {
            Task { await manager.stop() }
        }
        syncManager = nil
        isSyncing = false
        UserDefaults(suiteName: appGroupID)?.set(false, forKey: "iCloudSyncEnabled")
        NSUbiquitousKeyValueStore.default.set(false, forKey: "iCloudSyncEnabled")
    }
    #endif
    #endif

    private let defaults: UserDefaults
    let imagesDirectory: URL
    /// Holds the StoredList files.
    let listsDirectory: URL
    
    // CRITICAL: Memory-efficient image cache with automatic eviction
    #if os(iOS)
    private var thumbnailCache = NSCache<NSString, UIImage>()
    #endif
    #if os(macOS)
    private var thumbnailCache = NSCache<NSString, NSImage>()
    #endif
    
    // Maximum thumbnail size for keyboard (reduces memory dramatically)
    private let maxThumbnailSize: CGFloat = 200
    /// The longest side a thumbnail is decoded at before its centre square is cut: 20x the thumbnail, for panoramas and strips.
    nonisolated private static let maxThumbnailLongSide: CGFloat = 4096
    /// One thumbnail at a time, off the main thread: several huge pictures decoded together would be the memory peak.
    private static let thumbnailQueue = DispatchQueue(label: "com.matsuokengo.Cutling.thumbnails", qos: .utility)

    init() {
        #if DEBUG && os(macOS)
        // Mac screenshots run on a real Mac: keep the owner's store untouched
        let snapshotDefaults: UserDefaults? = Self.isMacSnapshotMode
            ? UserDefaults(suiteName: "com.matsuokengo.Cutling.snapshot-store") : nil
        #else
        let snapshotDefaults: UserDefaults? = nil
        #endif
        // Use App Group defaults if available, otherwise fall back to standard
        if let snapshotDefaults {
            defaults = snapshotDefaults
        } else if let groupDefaults = UserDefaults(suiteName: appGroupID) {
            defaults = groupDefaults
        } else {
            print("⚠️ App Group not available, using standard UserDefaults")
            defaults = .standard
        }

        // Use App Group container if available, otherwise fall back to Documents
        let root: URL
        if snapshotDefaults != nil {
            // `-SNAPSHOT_STORE <name>` keeps a run's throwaway store apart from another capture run's on the same Mac.
            let suffix = UserDefaults.standard.string(forKey: "SNAPSHOT_STORE") ?? ""
            root = FileManager.default.temporaryDirectory.appendingPathComponent("CutlingSnapshot" + suffix, isDirectory: true)
        } else if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupID
        ) {
            root = containerURL
        } else {
            print("⚠️ App Group container not available, using Documents")
            root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        }
        imagesDirectory = root.appendingPathComponent("Images", isDirectory: true)
        listsDirectory = root.appendingPathComponent("Lists", isDirectory: true)

        for directory in [imagesDirectory, listsDirectory] where !FileManager.default.fileExists(atPath: directory.path) {
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                print("✅ Created directory: \(directory.path)")
            } catch {
                print("❌ Failed to create directory: \(error)")
            }
        }
        
        // Configure thumbnail cache limits (crucial for keyboard extension memory limits)
        #if os(iOS)
        thumbnailCache.countLimit = 30  // Maximum 30 thumbnails in memory
        thumbnailCache.totalCostLimit = 10 * 1024 * 1024  // 10 MB max for images
        #endif

        load()
        #if MAIN_APP
        loadRecentlyDeleted()
        #endif
        #if os(macOS)
        loadHistory()
        #endif
        
        // Listen for Darwin notifications (cross-process)
        setupDarwinNotification()
        
        // Schedule purge for the next expiring cutling
        schedulePurgeTimer()
    }
    
    private func setupDarwinNotification() {
        let notificationName = "com.matsuokengo.Cutling.cutlingsChanged" as CFString

        let observer = unsafe UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque())
        unsafe CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            { _, observer, _, _, _ in
                guard let observer = unsafe observer else { return }
                let store = unsafe Unmanaged<CutlingStore>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    store.loadIfChanged()
                }
            },
            notificationName,
            nil,
            .deliverImmediately
        )
    }

    // MARK: - Real-Time Sync

    /// The digest of the list file last loaded or saved, to skip reloading an unchanged file.
    /// A digest, not the file: holding 10,000 snippets' JSON cost the keyboard 14 MB of its 77.
    private var lastLoadedDigest: SHA256.Digest?

    /// Reads a stored list. The first read after the move copies the list out of UserDefaults
    /// into its file and drops the old key, so the defaults domain shrinks back to settings.
    private func read(_ list: StoredList) -> Data? {
        let url = listsDirectory.appendingPathComponent(list.rawValue)
        // Mapped: the file's pages stay clean and outside the process's footprint.
        if let data = try? Data(contentsOf: url, options: .alwaysMapped) { return data }
        guard let legacyKey = list.legacyKey, let legacy = defaults.data(forKey: legacyKey) else { return nil }
        do {
            try legacy.write(to: url, options: .atomic)
            defaults.removeObject(forKey: legacyKey)
        } catch {
            print("❌ Failed to move \(legacyKey) to \(list.rawValue): \(error)")
        }
        return legacy
    }

    /// Replaces a stored list whole; readers in other processes see the old file or the new one, never part of one.
    private func write(_ data: Data, to list: StoredList) {
        do {
            try data.write(to: listsDirectory.appendingPathComponent(list.rawValue), options: .atomic)
        } catch {
            print("❌ Failed to save \(list.rawValue): \(error)")
        }
    }

    /// The list file's date when it was last read here, so a process that slept through the change notice (a keyboard iOS kept
    /// suspended between uses) can tell on waking whether another process saved since, without reading the file.
    private var listFileDate: Date?

    /// Reads the list again only when its file changed on disk since this process last looked.
    /// Every change the store makes starts here, in any process: a Shortcut or the app woken in the background may have
    /// slept through the notice of the keyboard's save, and a change made on that stale list and saved whole would drop it.
    func reloadIfChangedOnDisk() {
        loadFolders()
        let date = Self.modificationDate(of: listsDirectory.appendingPathComponent(StoredList.cutlings.rawValue))
        guard date != listFileDate else { return }
        listFileDate = date
        loadIfChanged()
    }

    private func loadIfChanged() {
        loadFolders()
        guard let data = read(.cutlings) else {
            // No file — do NOT clear in-memory cutlings.
            // This can happen transiently if the app group container is
            // briefly inaccessible. Wiping here would cause data loss.
            return
        }

        let digest = SHA256.hash(data: data)
        if digest != lastLoadedDigest {
            lastLoadedDigest = digest
            do {
                let decoded = try JSONDecoder().decode([Cutling].self, from: data)
                let deduped = Self.deduplicatedByID(decoded)
                self.cutlings = deduped
                self.purgeExpired()
                if deduped.count != decoded.count {
                    save()
                }
                print("🔄 Reloaded \(self.cutlings.count) cutlings from shared storage")
                #if MAIN_APP
                SpotlightIndexer.shared.reindexAll(from: self)
                #endif
            } catch {
                // The list in memory stays (never wiped for a file it cannot read); the file is read again once it changes.
                Self.log.fault("The cutlings file could not be read, keeping the list in memory: \(error)")
            }
        }
        #if MAIN_APP
        adoptDeletionsFromElsewhere()
        #endif
    }

    private static let log = Logger(subsystem: "com.matsuokengo.Cutling", category: "CutlingStore")

    /// Drops entries that share an `id` with an earlier entry, keeping the
    /// first occurrence. Persisted duplicates can sneak in via races between
    /// CloudKit merges and local writes; once present they cause SwiftUI
    /// `LazyVStack` to reserve a slot for the duplicate that renders empty.
    private static func deduplicatedByID(_ list: [Cutling]) -> [Cutling] {
        var seen = Set<UUID>()
        var result: [Cutling] = []
        result.reserveCapacity(list.count)
        for c in list where seen.insert(c.id).inserted {
            result.append(c)
        }
        return result
    }

    // MARK: - CRUD

    func load() {
        // The date before the read: a write landing after it leaves a newer date than this, so the next look sees it.
        let fileDate = Self.modificationDate(of: listsDirectory.appendingPathComponent(StoredList.cutlings.rawValue))
        guard let data = read(.cutlings),
              let decoded = try? JSONDecoder().decode([Cutling].self, from: data)
        else { 
            lastLoadedDigest = nil
            return 
        }
        lastLoadedDigest = SHA256.hash(data: data)
        listFileDate = fileDate
        loadFolders()
        let deduped = Self.deduplicatedByID(decoded)
        cutlings = deduped
        purgeExpired()
        if deduped.count != decoded.count {
            save()
        }
        #if MAIN_APP
        adoptDeletionsFromElsewhere()
        #endif
    }

    nonisolated private static func modificationDate(of url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    /// Removes expired cutlings, moving them to recently deleted in the main app.
    func purgeExpired() {
        let expired = cutlings.filter { $0.isExpired }
        guard !expired.isEmpty else { return }
        
        cutlings.removeAll { $0.isExpired }
        // Recorded as deleted before the list is saved: the save's notice wakes the app, which must find it in the queue.
        softDelete(expired)
        save()
        
        // Schedule next purge
        schedulePurgeTimer()
    }
    
    private var purgeTimer: Timer?
    
    /// Schedules a timer to fire at the next cutling's expiration time.
    func schedulePurgeTimer() {
        purgeTimer?.invalidate()
        purgeTimer = nil
        
        // Find the earliest future expiration
        let nextExpiration = cutlings
            .compactMap { $0.expiresAt }
            .filter { $0 > Date() }
            .min()
        
        guard let fireDate = nextExpiration else { return }
        
        // Add a tiny buffer so the cutling is definitely expired when we fire
        let timer = Timer(fireAt: fireDate.addingTimeInterval(0.5), interval: 0, target: self, selector: #selector(purgeTimerFired), userInfo: nil, repeats: false)
        RunLoop.main.add(timer, forMode: .common)
        purgeTimer = timer
    }
    
    @objc private func purgeTimerFired() {
        purgeExpired()
    }

    func save() {
        guard let encoded = try? JSONEncoder().encode(cutlings) else { return }
        lastLoadedDigest = SHA256.hash(data: encoded)
        write(encoded, to: .cutlings)
        // The file's date is not taken here: another process can write between this write and a look at the date, and its
        // change would then pass for this one. The next look reads the file once and compares digests instead.
        listFileDate = nil
        
        // Notify other processes (keyboard extension or main app)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("com.matsuokengo.Cutling.cutlingsChanged" as CFString),
            nil,
            nil,
            true
        )
        #if MAIN_APP
        Self.refreshShortcutNames()
        #endif
    }

    #if MAIN_APP
    private static var shortcutNamesRefresh: DispatchWorkItem?
    /// Tells iOS the cutlings' names again, a moment after the last save, so Siri and Spotlight know the phrases that name a
    /// cutling ("Copy Home Address from Cutling"): App Shortcuts with an entity in the phrase learn its values only from
    /// updateAppShortcutParameters().
    static func refreshShortcutNames() {
        shortcutNamesRefresh?.cancel()
        let work = DispatchWorkItem { CutlingAppShortcutsProvider.updateAppShortcutParameters() }
        shortcutNamesRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }
    #endif

    func add(_ cutling: Cutling) {
        reloadIfChangedOnDisk()
        var c = cutling
        c.sortOrder = cutlings.count
        c.lastModifiedDate = Date()
        // A cutling's icon is saved filled where SF Symbols has a fill, as Choose Icon offers every symbol.
        c.icon = Cutling.filledSymbolName(c.icon)
        applyInputTypeDetection(&c)
        cutlings.append(c)
        lastAddedCutlingID = c.id
        save()
        schedulePurgeTimer()
        #if MAIN_APP
        SpotlightIndexer.shared.index(c)
        if let sm = syncManager { Task { await sm.enqueueSave(c); await sm.flushPendingChanges() } }
        #endif
    }
    
    /// A copy that keeps everything the original has (text, format, icon, colour, input types as the person set them, pin,
    /// Auto-Delete, keywords and the words learned for it) under a new id and a "copy" name. False when it does not fit the
    /// limits or a picture's file is gone (an image cutling with no picture is never made).
    @discardableResult
    func duplicate(_ cutling: Cutling) -> Bool {
        reloadIfChangedOnDisk()
        let original = cutlings.first { $0.id == cutling.id } ?? cutling
        guard canAdd(original).allowed else { return false }

        let newID = UUID()
        var copy = original
        copy.id = newID
        copy.name = uniqueDuplicateName(for: original.name)
        copy.imageFilename = nil
        copy.createdDate = Date()
        if original.kind == .image {
            guard let filename = original.imageFilename, let data = loadImageData(named: filename),
                  let stored = saveImageData(data, for: newID) else { return false }
            copy.imageFilename = stored
        }
        #if MAIN_APP
        // Keywords and learned words are kept per id on this device (CutlingWords), apart from the cutling.
        if let entry = CutlingWords.load(from: listsDirectory)[original.id] {
            CutlingWords.change(in: listsDirectory) { $0[newID] = entry }
        }
        #endif
        add(copy)
        return true
    }

    private func uniqueDuplicateName(for name: String) -> String {
        let existingNames = Set(cutlings.map(\.name))
        let copyLabel = String(localized: "copy")

        let baseName: String
        let regex = try? NSRegularExpression(pattern: " \(NSRegularExpression.escapedPattern(for: copyLabel))( \\d+)?$")
        if let regex, let match = regex.firstMatch(in: name, range: NSRange(name.startIndex..., in: name)) {
            baseName = String(name[name.startIndex..<name.index(name.startIndex, offsetBy: match.range.location)])
        } else {
            baseName = name
        }

        let candidate = "\(baseName) \(copyLabel)"
        if !existingNames.contains(candidate) { return candidate }

        var counter = 2
        while existingNames.contains("\(baseName) \(copyLabel) \(counter)") {
            counter += 1
        }
        return "\(baseName) \(copyLabel) \(counter)"
    }

    func sortCutlings(by areInIncreasingOrder: (Cutling, Cutling) -> Bool) {
        cutlings.sort(by: areInIncreasingOrder)
        updateSortOrders()
        save()
        enqueueAllForSync()
    }

    func reverseCutlings() {
        cutlings.reverse()
        updateSortOrders()
        save()
        enqueueAllForSync()
    }
    
    func moveCutlings(fromOffsets source: IndexSet, toOffset destination: Int) {
        cutlings.move(fromOffsets: source, toOffset: destination)
        updateSortOrders()
        save()
        enqueueAllForSync()
    }
    
    // MARK: - Limit Checks
    
    /// Check if adding a new cutling of the given type would exceed limits
    func canAdd(_ kind: CutlingKind) -> (allowed: Bool, reason: String?) {
        canAdd(kind, ignoringFreeLimit: false)
    }

    /// `ignoringFreeLimit` is for the app's own samples, which never count toward the free five.
    private func canAdd(_ kind: CutlingKind, ignoringFreeLimit: Bool) -> (allowed: Bool, reason: String?) {
        let totalCount = cutlings.count
        let imageCount = cutlings.filter { $0.kind == .image }.count
        let textCount = cutlings.filter { $0.kind == .text }.count

        if needsUnlock, !ignoringFreeLimit {
            return (false, String(localized: "Free Cutling holds \(Unlock.freeLimit) cutlings. Unlock Cutling once to save as many as you like."))
        }

        // Check total limit first
        if totalCount >= Self.maxTotalCutlings {
            return (false, String(localized: "You've reached the maximum of \(Self.maxTotalCutlings) total cutlings. Delete some to add more."))
        }
        
        // Check type-specific limits
        switch kind {
        case .image:
            if imageCount >= Self.maxImageCutlings {
                return (false, String(localized: "You've reached the maximum of \(Self.maxImageCutlings) image cutlings. Images use significant memory in the keyboard. Delete some images to add more."))
            }
        case .text:
            if textCount >= Self.maxTextCutlings {
                return (false, String(localized: "You've reached the maximum of \(Self.maxTextCutlings) text cutlings. Delete some to add more."))
            }
            if textLimit(excluding: nil) == 0 { return (false, Self.totalTextReason) }
        }
        
        return (true, nil)
    }

    /// `canAdd(kind)` for this very cutling: its text must also fit what is left of the per-cutling and total character caps.
    /// Every path that adds a whole cutling it did not cut to fit (restore, duplicate, items waiting for unlock) asks this.
    func canAdd(_ cutling: Cutling) -> (allowed: Bool, reason: String?) {
        let check = canAdd(cutling.kind, ignoringFreeLimit: isSample(cutling.id))
        guard check.allowed, cutling.kind == .text else { return check }
        let limit = textLimit(excluding: nil)
        let fits = cutling.textFormat == .rich
            ? cutling.plainValue.count <= limit && cutling.value.count <= RichText.maxStoredLength
            : cutling.value.count <= limit
        guard !fits else { return check }
        return (false, limit < Self.maxTextLength
            ? Self.totalTextReason
            : String(localized: "Each text cutling can hold up to \(Self.maxTextLength) characters."))
    }

    private static var totalTextReason: String {
        String(localized: "You've reached the maximum of \(maxTotalTextCharacters) characters across your text cutlings. Delete some text to add more.")
    }
    
    /// True when the free limit, not a memory cap, is what stops the next cutling.
    var needsUnlock: Bool { wouldNeedUnlock(adding: 1) }

    /// True when saving `count` more at once would pass the free limit (the Share sheet's items wait together).
    func wouldNeedUnlock(adding count: Int) -> Bool {
        guard !Unlock.isUnlocked else { return false }
        return FreeLimit.blocks(counted: countedCount, adding: count, limit: Unlock.freeLimit, unlocked: false)
    }

    /// The cutlings the free limit counts: the live list without the starter "Try Me" cutling, whose id the setup
    /// flow records. Never a stored number; history and Recently Deleted are separate lists.
    var countedCutlings: [Cutling] {
        cutlings.filter { !isSample($0.id) }
    }

    var countedCount: Int {
        FreeLimit.counted(total: cutlings.count, samples: cutlings.filter { isSample($0.id) }.count)
    }

    /// "Try Me" and "On My Way" are the app's, not the person's: neither counts toward the free five, and recovering either
    /// never asks to unlock.
    func isSample(_ id: UUID) -> Bool { id == starterID || id == Cutling.fillSampleID }

    /// "Try Me", the cutling setup added, if it is still recorded.
    var starterCutlingID: UUID? { starterID }

    nonisolated static let starterIDKey = "starterCutlingID"

    private var starterID: UUID? { defaults.string(forKey: Self.starterIDKey).flatMap(UUID.init(uuidString:)) }

    /// Called by the setup flow when it adds "Try Me", so it stops counting toward the free five.
    func markStarter(_ id: UUID) { defaults.set(id.uuidString, forKey: Self.starterIDKey) }

    /// Saves what the keyboard, Share sheet or a Shortcut left in `Pending/`, for an unlocked person. With
    /// `onlyIfRequested` it leaves the keyboard's clip alone (that one is saved only by its own link).
    @discardableResult
    func savePending(onlyIfRequested: Bool = false) -> Int {
        guard Unlock.isUnlocked, let pending = PendingCutlings.read(),
              !onlyIfRequested || pending.savesOnUnlock else { return 0 }
        let waiting = pending.items.map { ($0, PendingCutlings.imageData(for: $0)) }
        PendingCutlings.clear()
        var saved = 0
        for (item, data) in waiting {
            guard canAdd(item).allowed else { continue }
            var cutling = item
            if item.kind == .image {
                guard let data, let filename = saveImageData(data, for: item.id) else { continue }
                cutling.imageFilename = filename
            }
            add(cutling)
            saved += 1
        }
        return saved
    }

    /// Current counts for display purposes
    var imageCutlingsCount: Int {
        cutlings.filter { $0.kind == .image }.count
    }
    
    var textCutlingsCount: Int {
        cutlings.filter { $0.kind == .text }.count
    }
    
    // MARK: - Duplicate Detection
    
    /// Find an existing image cutling with matching image data
    /// Uses SHA256 hash for efficient comparison without loading all images
    func findDuplicateImage(data: Data) -> Cutling? {
        let newHash = data.sha256Hash()
        
        for cutling in cutlings where cutling.kind == .image {
            guard let filename = cutling.imageFilename else { continue }
            
            // Load existing image data and compare hashes
            if let existingData = loadImageData(named: filename),
               existingData.sha256Hash() == newHash {
                return cutling
            }
        }
        
        return nil
    }

    /// Find an existing text cutling with the same value, ignoring surrounding whitespace.
    func findDuplicateText(value: String) -> Cutling? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return cutlings.first {
            $0.kind == .text &&
            $0.plainValue.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed
        }
    }

    func update(_ cutling: Cutling) {
        reloadIfChangedOnDisk()
        if let i = cutlings.firstIndex(where: { $0.id == cutling.id }) {
            var c = cutling
            c.lastModifiedDate = Date()
            c.icon = Cutling.filledSymbolName(c.icon)
            applyInputTypeDetection(&c)
            cutlings[i] = c
            save()
            schedulePurgeTimer()
            #if MAIN_APP
            SpotlightIndexer.shared.index(c)
            if let sm = syncManager { Task { await sm.enqueueSave(c); await sm.flushPendingChanges() } }
            #endif
        }
    }

    /// Pins or unpins cutlings. Saves once and syncs only the records whose flag changed;
    /// the content's `lastModifiedDate` and every `sortOrder` stay as they are.
    func setPinned(_ pinned: Bool, for ids: Set<UUID>) {
        reloadIfChangedOnDisk()
        var changed: [Cutling] = []
        for i in cutlings.indices where ids.contains(cutlings[i].id) && cutlings[i].isPinned != pinned {
            cutlings[i].pinned = pinned
            changed.append(cutlings[i])
        }
        guard !changed.isEmpty else { return }
        save()
        #if MAIN_APP
        if let sm = syncManager { Task { for c in changed { await sm.enqueueSave(c) }; await sm.flushPendingChanges() } }
        #endif
    }

    /// What a card carries when it is dragged out of the grid: the cutling, with its image bytes for an image.
    func dragPayload(for cutling: Cutling) -> CutlingPayload {
        if cutling.kind == .image, let filename = cutling.imageFilename, let data = loadImageData(named: filename) {
            return CutlingPayload(cutling: cutling, imageData: data)
        }
        return CutlingPayload(cutling: cutling, imageData: nil)
    }

    /// Writes the sortOrder of the cutlings a drag moved, keeps the list in that order, saves once and syncs only
    /// those cutlings (`GridReorder.sortOrders` returns just the changed ones).
    func setSortOrders(_ orders: [UUID: Int]) {
        reloadIfChangedOnDisk()
        var changed: [Cutling] = []
        for i in cutlings.indices {
            guard let order = orders[cutlings[i].id] else { continue }
            cutlings[i].sortOrder = order
            changed.append(cutlings[i])
        }
        guard !changed.isEmpty else { return }
        cutlings = cutlings.enumerated()
            .sorted { ($0.element.sortOrder, $0.offset) < ($1.element.sortOrder, $1.offset) }
            .map(\.element)
        save()
        #if MAIN_APP
        if let sm = syncManager { Task { for c in changed { await sm.enqueueSave(c) }; await sm.flushPendingChanges() } }
        #endif
    }

    func delete(_ cutling: Cutling) {
        reloadIfChangedOnDisk()
        cutlings.removeAll { $0.id == cutling.id }
        // Recorded as deleted before the list is saved: the save's notice wakes the app, which must find it in the queue.
        softDelete([cutling])
        save()
        #if MAIN_APP
        if let sm = syncManager { Task { await sm.flushPendingChanges() } }
        #endif
    }

    /// The one rule for a cutling leaving the list, deleted or expired, in every process: it goes to Recently Deleted with its
    /// picture kept, and iCloud deletes it on the other devices. The app does both here; another process (the keyboard) queues
    /// it for the app (`DeletedElsewhere`), which does them the next time it reads the list.
    private func softDelete(_ removed: [Cutling]) {
        guard !removed.isEmpty else { return }
        let deleted = removed.map { DeletedCutling(cutling: $0, deletedAt: Date()) }
        #if MAIN_APP
        moveToRecentlyDeleted(deleted)
        #else
        DeletedElsewhere.append(deleted, in: listsDirectory)
        #endif
    }

    #if MAIN_APP
    private func moveToRecentlyDeleted(_ deleted: [DeletedCutling]) {
        guard !deleted.isEmpty else { return }
        let ids = Set(deleted.map(\.id))
        recentlyDeleted.removeAll { ids.contains($0.id) }
        recentlyDeleted.insert(contentsOf: deleted.sorted { $0.deletedAt > $1.deletedAt }, at: 0)
        saveRecentlyDeleted()
        for id in ids { SpotlightIndexer.shared.remove(id: id) }
        if let sm = syncManager { Task { for id in ids { await sm.enqueueDelete(id) } } }
    }

    /// Takes in what the keyboard deleted or let expire since the app last looked. A queued cutling that is back in the list
    /// (synced in again by a newer edit elsewhere) stays there.
    ///
    /// A queued cutling that is live here again goes by the same rule as a remote record for a deleted card: it stays live
    /// only when it was changed after the keyboard deleted it (another device recovered or edited it); otherwise the
    /// deletion wins and it leaves the list.
    private func adoptDeletionsFromElsewhere() {
        let queued = DeletedElsewhere.drain(in: listsDirectory)
        guard !queued.isEmpty else { return }
        var adopted: [DeletedCutling] = []
        var removedLive = false
        for item in queued {
            if let live = cutlings.first(where: { $0.id == item.id }) {
                guard !Self.changedAfterDelete(live.lastModifiedDate, deletedAt: item.deletedAt) else { continue }
                cutlings.removeAll { $0.id == item.id }
                removedLive = true
            }
            adopted.append(item)
        }
        if removedLive { save() }
        moveToRecentlyDeleted(adopted)
    }

    /// Whether a copy changed at `modified` was changed after a delete at `deletedAt` on another device: with five minutes of
    /// allowance, since the two clocks differ, a recovery on a device whose clock runs behind still counts. Within that
    /// window the card is kept: losing a recovery is worse than keeping a card someone deleted.
    nonisolated static func changedAfterDelete(_ modified: Date, deletedAt: Date) -> Bool {
        Cutling.isNewer(modified, than: deletedAt.addingTimeInterval(-300))
    }
    #endif

    #if MAIN_APP
    /// Restore a soft-deleted cutling back to the active list.
    /// A recovered cutling stays: an Auto-Delete date already past is cleared (it would expire again at the next load), a
    /// future one is kept. It takes a slot like any other, so it must fit every limit (`restoreBlockReason`); false when not.
    @discardableResult
    func restore(_ deleted: DeletedCutling) -> Bool {
        reloadIfChangedOnDisk()
        if cutlings.contains(where: { $0.id == deleted.id }) {
            // Already back (a newer edit from another device brought it): only the Recently Deleted entry goes.
            recentlyDeleted.removeAll { $0.id == deleted.id }
            saveRecentlyDeleted()
            return true
        }
        guard restoreBlockReason(deleted) == nil else { return false }
        var cutling = deleted.cutling
        if cutling.isExpired { cutling.expiresAt = nil }
        cutling.sortOrder = cutlings.count
        cutling.lastModifiedDate = Date()
        cutlings.append(cutling)
        save()
        recentlyDeleted.removeAll { $0.id == deleted.id }
        saveRecentlyDeleted()
        schedulePurgeTimer()
        SpotlightIndexer.shared.index(cutling)
        if let sm = syncManager { Task { await sm.enqueueSave(cutling); await sm.flushPendingChanges() } }
        return true
    }

    /// Why this cutling cannot be recovered now (the free limit, a count cap, the character caps), or nil when it can.
    func restoreBlockReason(_ deleted: DeletedCutling) -> String? {
        guard !cutlings.contains(where: { $0.id == deleted.id }) else { return nil }
        let check = canAdd(deleted.cutling)
        // canAdd names a reason whenever it refuses; the fallback is never reached.
        return check.allowed ? nil : (check.reason ?? String(localized: "Cannot add text cutling"))
    }

    /// Permanently delete a soft-deleted cutling (no recovery).
    func permanentlyDelete(_ deleted: DeletedCutling) {
        if let filename = deleted.cutling.imageFilename {
            deleteImageFile(named: filename)
        }
        recentlyDeleted.removeAll { $0.id == deleted.id }
        saveRecentlyDeleted()
    }

    /// Permanently delete all recently deleted cutlings.
    func emptyRecentlyDeleted() {
        for item in recentlyDeleted {
            if let filename = item.cutling.imageFilename {
                deleteImageFile(named: filename)
            }
        }
        recentlyDeleted.removeAll()
        saveRecentlyDeleted()
    }

    /// Remove items past their 30-day retention.
    func purgeExpiredDeletions() {
        let expired = recentlyDeleted.filter { $0.isPermanentlyExpired }
        guard !expired.isEmpty else { return }
        for item in expired {
            if let filename = item.cutling.imageFilename {
                deleteImageFile(named: filename)
            }
        }
        recentlyDeleted.removeAll { $0.isPermanentlyExpired }
        saveRecentlyDeleted()
    }

    private func loadRecentlyDeleted() {
        guard let data = read(.recentlyDeleted),
              let decoded = try? JSONDecoder().decode([DeletedCutling].self, from: data)
        else { return }
        recentlyDeleted = decoded
        purgeExpiredDeletions()
    }

    private func saveRecentlyDeleted() {
        guard let encoded = try? JSONEncoder().encode(recentlyDeleted) else { return }
        write(encoded, to: .recentlyDeleted)
    }

    /// Called by CloudKitSyncManager after moving remote deletions to recently deleted.
    @MainActor
    func saveRecentlyDeletedFromSync() {
        saveRecentlyDeleted()
    }
    #endif

    // MARK: - Image File Management

    /// Stores a picture as `<id>.png` (see `storeImage`).
    @discardableResult
    func saveImageData(_ data: Data, for cutlingID: UUID) -> String? {
        storeImage(data, named: cutlingID.uuidString + ".png")
    }

    /// The one way a picture reaches the Images folder (the editors, the keyboard, the Share sheet, the intents, history): the file
    /// is written and its square thumbnail is made beside it at the same moment, off the main thread, so nothing that shows a
    /// picture ever decodes the original. A replaced picture keeps its filename, so its old thumbnail goes first.
    /// The keyboard (77 MB) makes the thumbnail of a picture up to 6 megapixels; a larger one gets its thumbnail the next time the
    /// app launches (`makeMissingThumbnails`).
    @discardableResult
    func storeImage(_ data: Data, named filename: String) -> String? {
        let fileURL = imagesDirectory.appendingPathComponent(filename)
        do {
            // Atomic: a process killed mid-write (the keyboard at its memory limit) leaves the old picture, not half of one.
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved image: \(fileURL.path) (\(data.count) bytes)")
        } catch {
            print("❌ Failed to save image: \(error)")
            return nil
        }
        makeThumbnail(for: filename)
        return filename
    }

    /// `storeImage` for a picture already in a file (a synced asset), copied rather than read into memory.
    @discardableResult
    func storeImage(copying source: URL, named filename: String) -> String? {
        let fileURL = imagesDirectory.appendingPathComponent(filename)
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) { try FileManager.default.removeItem(at: fileURL) }
            try FileManager.default.copyItem(at: source, to: fileURL)
        } catch {
            print("❌ Failed to copy image: \(error)")
            return nil
        }
        makeThumbnail(for: filename)
        return filename
    }

    func loadImageData(named filename: String) -> Data? {
        let fileURL = imagesDirectory.appendingPathComponent(filename)
        do {
            // Mapped, so a large file's pages come from disk as they are read instead of all landing in
            // memory at once: the keyboard copies image files whole and has 77 MB in all.
            let data = try Data(contentsOf: fileURL, options: .alwaysMapped)
            return data
        } catch {
            print("❌ Failed to load image \(filename): \(error)")
            return nil
        }
    }

    /// The thumbnail file's picture, never the original's: a card, a key or a row only reads the few kilobytes made when the
    /// picture was stored. nil (the photo's placeholder) until the file exists.
    #if os(iOS)
    func loadThumbnail(named filename: String) -> UIImage? {
        if let cached = thumbnailCache.object(forKey: filename as NSString) { return cached }
        guard let cgImage = Self.readThumbnail(at: thumbnailFileURL(for: filename)) else { return nil }
        let image = UIImage(cgImage: cgImage)
        let cost = cgImage.bytesPerRow * cgImage.height
        thumbnailCache.setObject(image, forKey: filename as NSString, cost: cost)
        return image
    }
    #endif
    #if os(macOS)
    func loadThumbnail(named filename: String) -> NSImage? {
        if let cached = thumbnailCache.object(forKey: filename as NSString) { return cached }
        guard let cgImage = Self.readThumbnail(at: thumbnailFileURL(for: filename)) else { return nil }
        let image = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        thumbnailCache.setObject(image, forKey: filename as NSString)
        return image
    }
    #endif

    nonisolated private static func readThumbnail(at url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }

    /// Makes `filename`'s thumbnail file off the main thread, replacing any old one, then lets the cards waiting for it draw it.
    func makeThumbnail(for filename: String) {
        let thumbnailURL = thumbnailFileURL(for: filename)
        try? FileManager.default.removeItem(at: thumbnailURL)
        thumbnailCache.removeObject(forKey: filename as NSString)
        #if KEYBOARD_EXTENSION
        // The keyboard has 77 MB: it makes the thumbnail only of a picture small enough that decoding it whole cannot reach that
        // (a PNG is decoded whole before it is scaled); a larger one waits for the app (`makeMissingThumbnails`).
        let sourcePixelLimit: CGFloat? = Self.keyboardThumbnailPixelLimit
        #else
        let sourcePixelLimit: CGFloat? = nil
        #endif
        let fileURL = imagesDirectory.appendingPathComponent(filename), side = maxThumbnailSize
        Self.thumbnailQueue.async { [weak self] in
            let made = Self.writeThumbnail(from: fileURL, to: thumbnailURL, side: side, sourcePixelLimit: sourcePixelLimit)
            guard made else { return }
            Task { @MainActor [weak self] in self?.objectWillChange.send() }
        }
    }

    /// 6 megapixels: 24 MB decoded at 4 bytes a pixel, a third of the keyboard's 77 MB. A screenshot or a picture copied from a
    /// chat is under it; a camera original is over it and waits for the app.
    nonisolated private static let keyboardThumbnailPixelLimit: CGFloat = 6_000_000

    /// A list saved before previews were stored has made them in memory as it decoded; writes them once, so the keyboard reads them.
    /// Bump `version` when `DisplayPreview`'s limits change.
    func backfillPreviewsIfNeeded() {
        let version = 1, key = "cutlingPreviewsStoredVersion"
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        guard defaults?.integer(forKey: key) != version else { return }
        save()
        defaults?.set(version, forKey: key)
    }

    /// One background pass for the pictures stored before thumbnails were made at storing (and the keyboard's, which cannot):
    /// every picture without a thumbnail file gets one. The app runs it at launch.
    func makeMissingThumbnails() {
        #if !KEYBOARD_EXTENSION
        var filenames = Set(cutlings.compactMap(\.imageFilename)).union(historyCutlings.compactMap(\.imageFilename))
        #if MAIN_APP
        filenames.formUnion(recentlyDeleted.compactMap(\.cutling.imageFilename))
        #endif
        let missing = filenames.filter { !FileManager.default.fileExists(atPath: thumbnailFileURL(for: $0).path) }
        guard !missing.isEmpty else { return }
        let directory = imagesDirectory, side = maxThumbnailSize
        let thumbnailURLs = missing.map { ($0, thumbnailFileURL(for: $0)) }
        Self.thumbnailQueue.async { [weak self] in
            for (filename, thumbnailURL) in thumbnailURLs {
                _ = Self.writeThumbnail(from: directory.appendingPathComponent(filename), to: thumbnailURL, side: side)
            }
            Task { @MainActor [weak self] in self?.objectWillChange.send() }
        }
        #endif
    }

    /// Writes the square thumbnail of a picture: the short side `side` points, the centre square cut, lossless. False when the
    /// file is no picture.
    nonisolated private static func writeThumbnail(from fileURL: URL, to thumbnailURL: URL, side targetSide: CGFloat,
                                                   sourcePixelLimit: CGFloat? = nil) -> Bool {
        guard let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              let height = properties[kCGImagePropertyPixelHeight] as? CGFloat,
              min(width, height) > 0, width * height <= (sourcePixelLimit ?? .infinity) else {
            return false
        }
        // Downsample so the short side is the thumbnail's, then crop the centre square.
        // Capped: a 1 by 20,000 strip would ask for 4,000,000 pixels on its long side.
        let downsampleSize = min(maxThumbnailLongSide, max(width, height) * targetSide / min(width, height))
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: downsampleSize
        ]
        guard let downsampled = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) else { return false }
        let side = min(downsampled.width, downsampled.height)
        let origin = CGPoint(x: (downsampled.width - side) / 2, y: (downsampled.height - side) / 2)
        // Drawn into its own bitmap: a cropped CGImage would keep the larger downsampled one alive.
        guard let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        context.draw(downsampled, in: CGRect(x: -origin.x, y: -origin.y, width: CGFloat(downsampled.width), height: CGFloat(downsampled.height)))
        guard let square = context.makeImage() else { return false }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(destination, square, nil)
        guard CGImageDestinationFinalize(destination) else { return false }
        try? FileManager.default.createDirectory(at: thumbnailURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        return (try? (data as Data).write(to: thumbnailURL, options: .atomic)) != nil
    }

    #if DEBUG && MAIN_APP
    /// Deletes every picture file, and its thumbnail, that no cutling, history item or recently deleted cutling uses.
    /// A test seed replaces the whole store, and without this the pictures of the replaced store stayed on disk: 1,720
    /// files, 13 GB, on one shared simulator, which slowed every query the UI tests made.
    func removeUnusedImageFiles() {
        let used = Set((cutlings + historyCutlings + recentlyDeleted.map(\.cutling)).compactMap(\.imageFilename))
        let files = (try? FileManager.default.contentsOfDirectory(atPath: imagesDirectory.path)) ?? []
        for name in files where !used.contains(name) {
            let url = imagesDirectory.appendingPathComponent(name)
            guard (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == false else { continue }
            deleteImageFile(named: name)
        }
    }
    #endif

    func deleteImageFile(named filename: String) {
        let fileURL = imagesDirectory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)
        try? FileManager.default.removeItem(at: thumbnailFileURL(for: filename))
        
        // Also remove from cache
        thumbnailCache.removeObject(forKey: filename as NSString)
    }
    
    /// The image's square thumbnail on disk, in the shared container so every target reads the same one.
    func thumbnailFileURL(for filename: String) -> URL {
        imagesDirectory.appendingPathComponent("Thumbnails", isDirectory: true).appendingPathComponent(filename + ".png")
    }

    /// Clear thumbnail cache to free memory if needed
    func clearThumbnailCache() {
        thumbnailCache.removeAllObjects()
    }

    // MARK: - Sync Helpers

    #if MAIN_APP
    /// What a remote merge leaves for the sync engine: copies here that must go up again, and cutlings a newer remote edit
    /// brought back after this device deleted them, whose waiting iCloud delete must be dropped.
    struct RemoteMerge {
        var reupload: [Cutling] = []
        var revived: [UUID] = []
        /// Folders whose copy here is newer than the record.
        var reuploadFolders: [UUID] = []
    }

    /// The one way records from iCloud reach the list (the engine's fetch, the quick query after another device's poke, a
    /// save conflict). It reads and writes the list in one main-actor step, starting from the file on disk, so nothing the
    /// keyboard or another change saved in between is replaced by an older snapshot.
    ///
    /// - A record for a cutling here merges by `Cutling.merging`; `pendingSaves` are the cards with a change not uploaded yet.
    /// - A record for a cutling this device deleted (Recently Deleted, or a delete still waiting to upload) does not bring it
    ///   back, unless the record was changed after the delete: another device recovered or edited it since.
    /// - `deletedIDs` (deletions from iCloud) move their cutlings to Recently Deleted, and take their folders away.
    /// - A folder merges by its date; one this device deleted, its delete still waiting, stays deleted.
    func mergeRemote(_ remote: [Cutling], folders remoteFolders: [CutlingFolder] = [], deletedIDs: Set<UUID> = [],
                     pendingSaves: Set<UUID> = [], pendingDeletes: Set<UUID> = []) -> RemoteMerge {
        reloadIfChangedOnDisk()
        // The keyboard's deletions count before any record is merged, whether or not the list file changed since.
        adoptDeletionsFromElsewhere()
        var current = cutlings
        var result = RemoteMerge()
        var deletedHere: [UUID: Date] = [:]
        for item in recentlyDeleted { deletedHere[item.id] = max(deletedHere[item.id] ?? item.deletedAt, item.deletedAt) }
        var revivedDeleted = Set<UUID>()

        for incoming in remote {
            if let index = current.firstIndex(where: { $0.id == incoming.id }) {
                let merged = Cutling.merging(remote: incoming, onto: current[index], localPending: pendingSaves.contains(incoming.id))
                if merged.needsUpload(over: incoming) { result.reupload.append(merged) }
                current[index] = merged
            } else if deletedHere[incoming.id] != nil || pendingDeletes.contains(incoming.id) {
                guard let deletedAt = deletedHere[incoming.id],
                      Self.changedAfterDelete(incoming.lastModifiedDate, deletedAt: deletedAt) else { continue }
                revivedDeleted.insert(incoming.id)
                result.revived.append(incoming.id)
                current.append(incoming)
            } else {
                current.append(incoming)
            }
        }

        var deletedNow: [DeletedCutling] = []
        current.removeAll { cutling in
            guard deletedIDs.contains(cutling.id) else { return false }
            deletedNow.append(DeletedCutling(cutling: cutling, deletedAt: Date()))
            return true
        }

        var currentFolders = folders
        for incoming in remoteFolders {
            if let index = currentFolders.firstIndex(where: { $0.id == incoming.id }) {
                let merged = CutlingFolder.merging(remote: incoming, onto: currentFolders[index])
                if merged != incoming { result.reuploadFolders.append(merged.id) }
                currentFolders[index] = merged
            } else if !pendingDeletes.contains(incoming.id) {
                currentFolders.append(incoming)
            }
        }
        currentFolders.removeAll { deletedIDs.contains($0.id) }
        if currentFolders != folders {
            folders = currentFolders
            saveFolders()
        }

        // Ties keep their order, so cards saved without a sortOrder stay where they are.
        cutlings = current.enumerated()
            .sorted { ($0.element.sortOrder, $0.offset) < ($1.element.sortOrder, $1.offset) }
            .map(\.element)
        save()
        if !revivedDeleted.isEmpty || !deletedNow.isEmpty {
            recentlyDeleted.removeAll { revivedDeleted.contains($0.id) }
            recentlyDeleted.insert(contentsOf: deletedNow, at: 0)
            saveRecentlyDeleted()
        }
        // A record that arrives already past its Auto-Delete date takes the same path as one that expires here.
        purgeExpired()
        schedulePurgeTimer()
        SpotlightIndexer.shared.reindexAll(from: self)
        return result
    }

    /// Set by the sync engine when iCloud refuses to keep this device's changes (the account's storage is full); cleared when
    /// a save succeeds again. The changes wait on this device meanwhile.
    @Published var syncProblem: SyncProblem?

    /// How many cutlings on this device came from an iCloud account that signed out or was switched away from: the person is
    /// asked once whether to keep them here or delete them, as iOS asks for Contacts and Calendars when an account leaves.
    @Published var previousAccountCount = 0

    /// Removes these cutlings from this device only: no Recently Deleted entry and no iCloud delete, since their records
    /// belong to the account that left.
    func removeFromThisDevice(_ ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        for cutling in cutlings where ids.contains(cutling.id) {
            if let filename = cutling.imageFilename { deleteImageFile(named: filename) }
        }
        cutlings.removeAll { ids.contains($0.id) }
        save()
        if folders.contains(where: { ids.contains($0.id) }) {
            folders.removeAll { ids.contains($0.id) }
            saveFolders()
        }
        SpotlightIndexer.shared.reindexAll(from: self)
    }

    /// How many of the cutlings here a previous iCloud account holds: the number its question names (folders not counted).
    func setPreviousAccount(_ held: Set<UUID>) {
        let count = cutlings.filter { held.contains($0.id) }.count
        if previousAccountCount != count { previousAccountCount = count }
    }

    /// Enqueue all cutlings for sync (used after reorder).
    private func enqueueAllForSync() {
        let ids = cutlings.map(\.id)
        if let sm = syncManager { Task { await sm.enqueueAll(ids) } }
    }
    #else
    private func enqueueAllForSync() {}
    #endif

    /// Update sortOrder to match current array positions.
    private func updateSortOrders() {
        for i in cutlings.indices {
            cutlings[i].sortOrder = i
        }
    }

    // MARK: - Migrations

    /// One-time migration to 2.0: every saved icon takes its filled version where one exists, since 1.6 saved outline
    /// names and 2.0 draws icons filled as Shortcuts does.
    func migrateIconsToFilled() {
        var changed = false
        for i in cutlings.indices {
            let filled = Cutling.filledSymbolName(cutlings[i].icon)
            if filled != cutlings[i].icon { cutlings[i].icon = filled; changed = true }
        }
        // Here only, with each card's date kept and nothing sent: every 2.0 device fills icons itself (as a fetch does),
        // and a restamped card would outrank edits other devices made before this one updated.
        if changed { save() }
    }

    /// One-time migration: detect input type categories for existing text cutlings
    /// that were created before the auto-detection feature existed.
    func migrateInputTypeTriggers() {
        var changed = false
        for i in cutlings.indices where cutlings[i].kind == .text && cutlings[i].inputTypeTriggers == nil {
            let detected = InputTypeCategory.detect(from: cutlings[i].plainValue)
            guard !detected.isEmpty else { continue }
            let triggers = detected.flatMap { $0.triggerKeys }
            cutlings[i].inputTypeTriggers = Array(Set(triggers))
            changed = true
        }
        if changed {
            save()
        }
    }

    /// Runs detection on a single cutling about to be persisted, unless the
    /// user has pinned its input types. Backstops the entry points (clipboard
    /// intents, keyboard add-from-clipboard, detail view dismissed before the
    /// 800 ms debounce) where the in-page detector might never have fired.
    private func applyInputTypeDetection(_ cutling: inout Cutling) {
        guard cutling.kind == .text, !cutling.userSetInputType else { return }
        let triggers = InputTypeCategory.detect(from: cutling.plainValue).flatMap { $0.triggerKeys }
        cutling.inputTypeTriggers = triggers.isEmpty ? nil : Array(Set(triggers))
    }

    /// Rescans every text cutling whose input types have NOT been pinned by the
    /// user and replaces `inputTypeTriggers` with the latest detection result.
    /// Covers cases where the in-page debounced detector did not get a chance
    /// to run (user exited the editor immediately after typing).
    func scanInputTypesIfNeeded() {
        var changed = false
        for i in cutlings.indices where cutlings[i].kind == .text && !cutlings[i].userSetInputType {
            let detected = InputTypeCategory.detect(from: cutlings[i].plainValue)
            let newTriggers = detected.isEmpty ? nil : Array(Set(detected.flatMap { $0.triggerKeys }))
            let oldSet = Set(cutlings[i].inputTypeTriggers ?? [])
            let newSet = Set(newTriggers ?? [])
            if oldSet != newSet {
                cutlings[i].inputTypeTriggers = newTriggers
                changed = true
            }
        }
        if changed {
            save()
        }
    }

    // MARK: - Seed

    func seedIfEmpty() {
        // No default cutlings — start with an empty list
    }

    // MARK: - Clipboard History (macOS)

    #if os(macOS)
    private func loadHistory() {
        guard let data = read(.history),
              let decoded = try? JSONDecoder().decode([Cutling].self, from: data)
        else { return }
        historyCutlings = decoded
    }

    private func saveHistory() {
        guard let encoded = try? JSONEncoder().encode(historyCutlings) else { return }
        write(encoded, to: .history)
    }

    /// Append a text item captured from the system pasteboard to the history.
    /// Dedupes against the most recent entry to avoid noise from clipboard re-copies.
    func appendHistoryText(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let last = historyCutlings.first, last.kind == .text, last.value == text { return }
        let preview = String(trimmed.prefix(60))
        let cutling = Cutling(
            id: UUID(),
            name: preview,
            value: text,
            icon: "doc.on.clipboard",
            kind: .text
        )
        historyCutlings.insert(cutling, at: 0)
        enforceHistoryCap()
        saveHistory()
    }

    /// Append an image item captured from the system pasteboard. Dedupes against
    /// the most recent image by exact data equality.
    /// `sourceFilename` carries the original file name when the user copied an
    /// image file from Finder; nil for raw clipboard captures (screenshots),
    /// in which case a macOS-style date name is synthesised.
    func appendHistoryImage(_ data: Data, sourceFilename: String? = nil) {
        guard !data.isEmpty else { return }
        if let last = historyCutlings.first, last.kind == .image,
           let filename = last.imageFilename,
           let lastData = loadImageData(named: filename), lastData == data {
            return
        }
        let id = UUID()
        guard let filename = saveImageData(data, for: id) else { return }
        let displayName = sourceFilename ?? Self.synthesizedScreenshotName(for: Date())
        var cutling = Cutling(
            id: id,
            name: displayName,
            value: "",
            icon: "photo",
            kind: .image
        )
        cutling.imageFilename = filename
        historyCutlings.insert(cutling, at: 0)
        enforceHistoryCap()
        saveHistory()
    }

    /// Mirrors the macOS desktop screenshot naming convention
    /// (`Screenshot 2026-06-16 at 00.34.16`). POSIX locale keeps the date
    /// portion stable across system languages.
    private static func synthesizedScreenshotName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return "\(String(localized: "Screenshot")) \(formatter.string(from: date))"
    }

    private func enforceHistoryCap() {
        while historyCutlings.count > Self.maxHistoryCutlings {
            let removed = historyCutlings.removeLast()
            if let filename = removed.imageFilename {
                deleteImageFile(named: filename)
            }
        }
    }

    /// What saving a history item as a cutling came to.
    enum PromoteOutcome: Equatable { case saved, shortened, refused }

    /// Saves a history item as a cutling. History keeps full text; a saved cutling holds `maxTextLength`, so a longer
    /// item is cut to it and the caller hears `.shortened`, to tell the person (the store has no screen of its own).
    @discardableResult
    func promoteHistoryToSaved(_ id: UUID) -> PromoteOutcome {
        guard let index = historyCutlings.firstIndex(where: { $0.id == id }) else { return .refused }
        var item = historyCutlings[index]
        var shortened = false
        if item.kind == .text, isTextTooLong(item.value) {
            item.value = String(item.value.prefix(Self.maxTextLength))
            shortened = true
        }
        guard canAdd(item).allowed else { return .refused }
        historyCutlings.remove(at: index)
        saveHistory()
        add(item)
        return shortened ? .shortened : .saved
    }

    func deleteHistory(_ id: UUID) {
        guard let index = historyCutlings.firstIndex(where: { $0.id == id }) else { return }
        let removed = historyCutlings.remove(at: index)
        if let filename = removed.imageFilename {
            deleteImageFile(named: filename)
        }
        saveHistory()
    }

    func clearHistory() {
        for item in historyCutlings {
            if let filename = item.imageFilename {
                deleteImageFile(named: filename)
            }
        }
        historyCutlings.removeAll()
        saveHistory()
    }
    #endif
}

// MARK: - Folders

extension CutlingStore {
    /// Reads `folders.json` again; the file is a few hundred bytes, so it is read whole whenever the cutlings are looked at.
    fileprivate func loadFolders() {
        guard let data = read(.folders), let decoded = try? JSONDecoder().decode([CutlingFolder].self, from: data) else { return }
        let ordered = CutlingFolder.ordered(decoded)
        if ordered != folders { folders = ordered }
    }

    private func saveFolders() {
        folders = CutlingFolder.ordered(folders)
        guard let encoded = try? JSONEncoder().encode(folders) else { return }
        write(encoded, to: .folders)
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("com.matsuokengo.Cutling.cutlingsChanged" as CFString), nil, nil, true)
    }

    /// The folder a cutling shows in: its own while that folder exists, else none (the top of the library).
    func folderID(of cutling: Cutling) -> UUID? {
        guard let id = cutling.folder, folders.contains(where: { $0.id == id }) else { return nil }
        return id
    }

    /// The cutlings shown in a folder, or at the top of the library for nil, in the store's order.
    func contents(of folder: UUID?) -> [Cutling] {
        let known = Set(folders.map(\.id))
        return cutlings.filter { cutling in
            let placed = cutling.folder.flatMap { known.contains($0) ? $0 : nil }
            return placed == folder
        }
    }

    /// How many cutlings each folder holds.
    var folderCounts: [UUID: Int] {
        let known = Set(folders.map(\.id))
        var counts: [UUID: Int] = [:]
        for cutling in cutlings { if let id = cutling.folder, known.contains(id) { counts[id, default: 0] += 1 } }
        return counts
    }

    func folder(_ id: UUID?) -> CutlingFolder? {
        id.flatMap { id in folders.first { $0.id == id } }
    }

    /// A new folder after the others, with the folder symbol and the app's colour until the person picks theirs.
    @discardableResult
    func addFolder(named name: String) -> CutlingFolder {
        reloadIfChangedOnDisk()
        let folder = CutlingFolder(name: name, sortOrder: (folders.map(\.sortOrder).max() ?? -1) + 1)
        folders.append(folder)
        saveFolders()
        syncFolders([folder.id])
        return folder
    }

    /// Saves a folder's name, icon or colour.
    func updateFolder(_ folder: CutlingFolder) {
        reloadIfChangedOnDisk()
        guard let index = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        var changed = folder
        changed.icon = Cutling.filledSymbolName(changed.icon)
        changed.lastModifiedDate = Date()
        folders[index] = changed
        saveFolders()
        syncFolders([folder.id])
    }

    /// The folders in the order a drag left them; only those whose place changed are saved and synced.
    func setFolderOrder(_ order: [UUID]) {
        reloadIfChangedOnDisk()
        var changed: [UUID] = []
        for (place, id) in order.enumerated() {
            guard let index = folders.firstIndex(where: { $0.id == id }), folders[index].sortOrder != place else { continue }
            folders[index].sortOrder = place
            folders[index].lastModifiedDate = Date()
            changed.append(id)
        }
        guard !changed.isEmpty else { return }
        saveFolders()
        syncFolders(changed)
    }

    /// Puts cutlings in a folder, or at the top for nil. A move keeps the content's date, as a pin does; only the cutlings
    /// that moved are saved and synced.
    func move(_ ids: Set<UUID>, to folder: UUID?) {
        reloadIfChangedOnDisk()
        var changed: [Cutling] = []
        for i in cutlings.indices where ids.contains(cutlings[i].id) && folderID(of: cutlings[i]) != folder {
            cutlings[i].folder = folder
            changed.append(cutlings[i])
        }
        guard !changed.isEmpty else { return }
        save()
        #if MAIN_APP
        if let sm = syncManager { Task { for c in changed { await sm.enqueueSave(c) }; await sm.flushPendingChanges() } }
        #endif
    }

    /// Deletes a folder; its cutlings stay, at the top of the library.
    func deleteFolder(_ id: UUID) {
        reloadIfChangedOnDisk()
        folders.removeAll { $0.id == id }
        var changed: [Cutling] = []
        for i in cutlings.indices where cutlings[i].folder == id {
            cutlings[i].folder = nil
            changed.append(cutlings[i])
        }
        saveFolders()
        if !changed.isEmpty { save() }
        #if MAIN_APP
        if let sm = syncManager {
            Task { await sm.enqueueDelete(id); for c in changed { await sm.enqueueSave(c) }; await sm.flushPendingChanges() }
        }
        #endif
    }

    #if DEBUG
    /// A test seed replaces the folders with the cutlings: one an earlier run made would stand in the next run's grid.
    func removeAllFolders() {
        folders = []
        saveFolders()
    }
    #endif

    private func syncFolders(_ ids: [UUID]) {
        #if MAIN_APP
        if let sm = syncManager { Task { for id in ids { await sm.enqueueSave(id: id) }; await sm.flushPendingChanges() } }
        #endif
    }
}

// MARK: - Data Hashing Extension

extension Data {
    /// Generate SHA256 hash for efficient image comparison
    func sha256Hash() -> String {
        let hashed = SHA256.hash(data: self)
        return hashed.map { byte in
            let hex = String(byte, radix: 16)
            return byte < 16 ? "0" + hex : hex
        }.joined()
    }
}

// MARK: - Text Replacement Import

/// System text replacements, cached by the keyboard (only it can read them).
enum TextReplacementImport {
    nonisolated static let defaultsKey = "textReplacements"
}

extension CutlingStore {
    /// Cached replacements not yet saved as cutlings.
    var pendingTextReplacements: [(shortcut: String, phrase: String)] {
        let pairs = defaults.array(forKey: TextReplacementImport.defaultsKey) as? [[String: String]] ?? []
        let existing = Set(cutlings.map { "\($0.name)\u{1F}\($0.value)" })
        return pairs.compactMap { pair in
            guard let shortcut = pair["shortcut"], let phrase = pair["phrase"],
                  !phrase.isEmpty, phrase.count <= Self.maxTextLength,
                  !existing.contains("\(shortcut)\u{1F}\(phrase)")
            else { return nil }
            return (shortcut, phrase)
        }
    }

    /// Saves pending replacements as cutlings until a limit is hit; returns how many.
    @discardableResult
    func importTextReplacements() -> Int {
        var imported = 0
        for (shortcut, phrase) in pendingTextReplacements {
            guard canAdd(.text).allowed else { break }
            add(Cutling(name: shortcut, value: phrase, icon: "character.cursor.ibeam"))
            imported += 1
        }
        return imported
    }
}
