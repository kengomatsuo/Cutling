//
//  CloudKitSyncManager.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 08/03/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import CloudKit
import Foundation
import os.log

/// Why iCloud is not keeping this device's changes, for the app to tell the person.
enum SyncProblem: Equatable, Sendable {
    /// The iCloud account's storage is full: changes wait on this device until there is room.
    case iCloudFull
}

/// Manages CloudKit synchronization using CKSyncEngine.
/// Designed as an actor to isolate all CloudKit work from the main thread,
/// avoiding the "Publishing changes from background threads" issue.
final actor CloudKitSyncManager {

    // MARK: - Constants

    private static let log = Logger(subsystem: "com.matsuokengo.Cutling", category: "CloudKitSync")
    static let containerID = "iCloud.com.matsuokengo.Cutling"
    static let zoneName = "CutlingZone"
    static let cutlingRecordType = "Cutling"

    // MARK: - Properties

    private let container: CKContainer
    private let store: CutlingStore
    private var _syncEngine: CKSyncEngine?
    private let stateURL: URL
    private let imagesDirectory: URL

    private var syncEngine: CKSyncEngine {
        if _syncEngine == nil {
            initializeSyncEngine()
        }
        return _syncEngine!
    }

    /// Track the last known server record metadata for conflict resolution.
    /// Maps Cutling UUID string → encoded CKRecord system fields.
    private var lastKnownRecordMetadata: [String: Data] = [:]
    private let metadataURL: URL

    /// Cards that belong to an iCloud account no longer signed in here, by that account's user record name. They stay on the
    /// device and never upload to another account; they go up again only when their own account signs back in. Apple's
    /// CKSyncEngine guidance: data of the previous account must not reach the next one (CKSyncEngineEvent.h, sign out and
    /// switch accounts).
    private var heldByAccount: [String: HeldAccount] = [:]
    private let heldURL: URL

    /// What this device knew of an account when it left: its cards, its record metadata and picture dates (so that when it
    /// returns, cards it already holds are not taken for new ones and sent again, which would bring back cards another device
    /// deleted meanwhile), and when it left (the engine forgets its waiting changes on an account change, CKSyncEngine.h
    /// "resets its internal state", so cards edited since are sent again on return).
    private struct HeldAccount: Codable {
        var ids: Set<UUID> = []
        var metadata: [String: Data] = [:]
        var imageDates: [String: Date] = [:]
        var leftAt = Date()
        /// Cards held for this account that were saved while it was away, whatever their content date says: a pin or a
        /// drag keeps the content's date, so `leftAt` alone missed them. Optional so a file written before it still reads.
        var touched: Set<UUID>?
    }

    /// Each picture's file date when it last reached iCloud, so a save that changes only a name, a pin or the order sends the
    /// record without its picture (an unset field stays as the server has it); `attaching` holds the dates of saves in flight.
    private var uploadedImageDates: [String: Date] = [:]
    private var attachingImageDates: [String: Date] = [:]
    private let imageDatesURL: URL

    /// Saves iCloud refused for room (storage full, a request too large): kept here rather than lost, and offered again when
    /// the app next starts or comes to the front, not in a loop while the account is still full.
    private var heldSaves: Set<String> = []
    private let heldSavesURL: URL

    // MARK: - Init

    init(store: CutlingStore) {
        self.store = store
        self.container = CKContainer(identifier: Self.containerID)
        self.imagesDirectory = store.imagesDirectory

        // Persist sync engine state and record metadata in the app group container
        let baseURL: URL
        if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.matsuokengo.Cutling"
        ) {
            baseURL = containerURL
        } else {
            baseURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        }

        let syncDir = baseURL.appendingPathComponent("CloudKitSync", isDirectory: true)
        if !FileManager.default.fileExists(atPath: syncDir.path) {
            try? FileManager.default.createDirectory(at: syncDir, withIntermediateDirectories: true)
        }
        self.stateURL = syncDir.appendingPathComponent("SyncEngineState.json")
        self.metadataURL = syncDir.appendingPathComponent("RecordMetadata.json")
        self.heldURL = syncDir.appendingPathComponent("HeldByAccount.json")
        self.imageDatesURL = syncDir.appendingPathComponent("UploadedImageDates.json")
        self.heldSavesURL = syncDir.appendingPathComponent("HeldSaves.json")
    }

    private var sideStateLoaded = false

    /// Must be called after init to load persisted metadata.
    private func ensureMetadataLoaded() {
        if lastKnownRecordMetadata.isEmpty {
            loadRecordMetadata()
        }
        guard !sideStateLoaded else { return }
        sideStateLoaded = true
        heldByAccount = Self.read([String: HeldAccount].self, from: heldURL) ?? [:]
        let held = heldByAccount.values.reduce(into: Set<UUID>()) { $0.formUnion($1.ids) }
        Task { @MainActor [store] in store.setPreviousAccount(held) }
        uploadedImageDates = Self.read([String: Date].self, from: imageDatesURL) ?? [:]
        heldSaves = Self.read(Set<String>.self, from: heldSavesURL) ?? []
    }

    private static func read<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private static func write<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private var heldIDs: Set<UUID> { heldByAccount.values.reduce(into: Set<UUID>()) { $0.formUnion($1.ids) } }

    /// The cards with a change waiting to upload, and those waiting to be deleted from iCloud.
    private func pendingIDs() -> (saves: Set<UUID>, deletes: Set<UUID>) {
        guard let engine = _syncEngine else { return ([], []) }
        var saves = Set<UUID>(), deletes = Set<UUID>()
        for change in engine.state.pendingRecordZoneChanges {
            switch change {
            case .saveRecord(let id): if let uuid = UUID(uuidString: id.recordName) { saves.insert(uuid) }
            case .deleteRecord(let id): if let uuid = UUID(uuidString: id.recordName) { deletes.insert(uuid) }
            @unknown default: break
            }
        }
        return (saves, deletes)
    }

    /// Merges records from iCloud through the store's one merge, then queues what it says must go up again and drops the
    /// waiting delete of a card a newer remote edit brought back.
    private func merge(_ remote: [Cutling], folders: [CutlingFolder] = [], deletedIDs: Set<UUID> = []) async {
        let pending = pendingIDs()
        let outcome = await MainActor.run {
            store.mergeRemote(remote, folders: folders, deletedIDs: deletedIDs, pendingSaves: pending.saves, pendingDeletes: pending.deletes)
        }
        let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
        if !outcome.revived.isEmpty {
            syncEngine.state.remove(pendingRecordZoneChanges: outcome.revived.map {
                .deleteRecord(CKRecord.ID(recordName: $0.uuidString, zoneID: zoneID))
            })
        }
        for cutling in outcome.reupload { enqueueSave(cutling) }
        for id in outcome.reuploadFolders { enqueueSave(id: id) }
    }

    /// Offers again the saves iCloud refused for room.
    private func retryHeldSaves() {
        guard !heldSaves.isEmpty else { return }
        let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
        syncEngine.state.add(pendingRecordZoneChanges: heldSaves.map { .saveRecord(CKRecord.ID(recordName: $0, zoneID: zoneID)) })
        heldSaves.removeAll()
        Self.write(heldSaves, to: heldSavesURL)
    }

    // MARK: - KVS Poke (fast cross-device notification)

    private static let kvsPokeKey = "lastChangeTimestamp"
    private var kvsObserver: NSObjectProtocol?

    private func startKVSObserver() {
        Task { @MainActor in
            let kvs = NSUbiquitousKeyValueStore.default
            kvs.synchronize()
            let observer = NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                object: kvs,
                queue: .main
            ) { [weak self] notification in
                print("📡 KVS didChangeExternally received")
                guard let self else { return }
                Task {
                    await self.directFetchFromCloudKit()
                }
            }
            await self.setKVSObserver(observer)
            print("📡 KVS observer registered")
        }
    }

    private func setKVSObserver(_ observer: NSObjectProtocol) {
        kvsObserver = observer
    }

    private func stopKVSObserver() {
        if let obs = kvsObserver {
            NotificationCenter.default.removeObserver(obs)
            kvsObserver = nil
        }
    }

    /// Notify other devices that we made a change, via KVS (faster than waiting for CK silent push).
    private func pokeOtherDevices() {
        Task { @MainActor in
            let kvs = NSUbiquitousKeyValueStore.default
            kvs.set(Date().timeIntervalSince1970, forKey: CloudKitSyncManager.kvsPokeKey)
            kvs.synchronize()
            print("📡 KVS poke sent: \(Date())")
        }
    }

    // MARK: - Lifecycle

    /// Enabling iCloud with pre-existing local cutlings is a union, never a
    /// replace. Two independent halves cooperate, following CKSyncEngine's
    /// change-tracking model:
    ///
    /// - `uploadUnsyncedCutlings()` pushes every local cutling not yet on the
    ///   server (on first enable, all of them).
    /// - The engine's first fetch has no persisted change token, so the server
    ///   returns every existing record as a *modification* (not a deletion),
    ///   and `applyRemoteChanges` merges those in additively.
    ///
    /// The result is local ∪ remote — no local data is dropped. Deletions are
    /// never inferred from a record's absence; they arrive only as explicit
    /// tombstone events in `handleFetchedRecordZoneChanges`, keyed off the
    /// server change token. That is why we can safely upload absent-locals
    /// without resurrecting remotely-deleted records or deleting fresh locals.
    func start() {
        ensureMetadataLoaded()
        _ = syncEngine // Triggers lazy init
        startKVSObserver()
        Self.log.log("CloudKitSyncManager started")

        // Upload any local cutlings the keyboard extension added while we weren't running
        Task {
            await uploadUnsyncedCutlings()
            await enqueueOutstandingDeletes()
        }
        retryHeldSaves()
    }

    /// Queues the iCloud delete of every card in Recently Deleted that iCloud may still hold (its record is known here and
    /// no delete has succeeded since: a successful delete forgets the record). Read from what is on disk rather than kept in
    /// memory, so a deletion made before the engine existed (the keyboard's, taken in by the app's launch, or an expiry
    /// purged by a background task first) still reaches the other devices.
    private func enqueueOutstandingDeletes() async {
        let deleted = await MainActor.run { store.recentlyDeleted.map(\.id) }
        let held = heldIDs
        for id in deleted where lastKnownRecordMetadata[id.uuidString] != nil && !held.contains(id) {
            enqueueDelete(id)
        }
    }

    func stop() {
        stopKVSObserver()
        _syncEngine = nil
        Self.log.log("CloudKitSyncManager stopped")
    }

    /// Manually trigger a fetch — call on app foreground for faster sync.
    func fetchChanges() async {
        guard _syncEngine != nil else { return }
        retryHeldSaves()
        try? await syncEngine.fetchChanges()
    }

    /// Forces an immediate send of pending local changes instead of waiting
    /// for CKSyncEngine's system-scheduled sync. Called right after a local
    /// mutation and on backgrounding so a freshly created or edited cutling
    /// isn't stranded on-device if the user force-quits before the scheduler
    /// fires — the exact window that previously let the keyboard's fetch see
    /// an empty server zone and wipe local data.
    func flushPendingChanges() async {
        guard _syncEngine != nil else { return }
        try? await syncEngine.sendChanges()
    }

    /// Finds local cutlings never uploaded to CloudKit and enqueues them.
    ///
    /// "Never uploaded" means absent from `lastKnownRecordMetadata` — the set
    /// of record ids we have successfully synced at least once. A missing id is
    /// treated as a local-only creation to push, *not* as a remote deletion to
    /// honor; genuine deletions come through the change-token-driven tombstone
    /// path instead (see `start()`).
    private func uploadUnsyncedCutlings() async {
        ensureMetadataLoaded()
        let localIDs = await MainActor.run { store.cutlings.map(\.id) + store.folders.map(\.id) }
        let syncedIDs = Set(lastKnownRecordMetadata.keys)
        let held = heldIDs
        let unsynced = localIDs.filter { !syncedIDs.contains($0.uuidString) && !held.contains($0) }

        guard !unsynced.isEmpty else { return }
        Self.log.log("Found \(unsynced.count) unsynced cutlings and folders — enqueuing upload")

        syncEngine.state.add(pendingDatabaseChanges: [
            .saveZone(CKRecordZone(zoneName: Self.zoneName))
        ])
        for id in unsynced {
            enqueueSave(id: id)
        }
    }

    /// Full bidirectional sync for BGAppRefreshTask / BGProcessingTask.
    func performBackgroundSync() async {
        Self.log.log("Background sync: starting")

        // 1. Reload store to pick up keyboard-written changes
        await MainActor.run { store.load() }

        // 2. Upload cutlings that have never been synced to CloudKit, and deletions not yet sent
        await uploadUnsyncedCutlings()
        await enqueueOutstandingDeletes()

        // 3. Send pending changes (uploads + any explicitly-enqueued deletes)
        try? await syncEngine.sendChanges()

        // 4. Fetch remote changes
        try? await syncEngine.fetchChanges()

        Self.log.log("Background sync: completed")
    }

    // MARK: - Engine Init

    private func initializeSyncEngine() {
        let stateSerialization = loadStateSerialization()
        var config = CKSyncEngine.Configuration(
            database: container.privateCloudDatabase,
            stateSerialization: stateSerialization,
            delegate: self
        )
        config.automaticallySync = true
        let engine = CKSyncEngine(config)
        _syncEngine = engine
        Self.log.log("Initialized CKSyncEngine")
    }

    // MARK: - Public: Enqueue Local Changes

    func enqueueSave(_ cutling: Cutling) { enqueueSave(id: cutling.id) }

    /// Queues the record of a cutling or a folder for upload, by its id.
    func enqueueSave(id: UUID) {
        let recordID = CKRecord.ID(
            recordName: id.uuidString,
            zoneID: CKRecordZone.ID(zoneName: Self.zoneName)
        )
        syncEngine.state.add(pendingDatabaseChanges: [
            .saveZone(CKRecordZone(zoneName: Self.zoneName))
        ])
        // The latest intent wins: a recovered card's waiting delete goes, and the other way round below.
        syncEngine.state.remove(pendingRecordZoneChanges: [.deleteRecord(recordID)])
        syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        // A card held for an account that is away: the engine drops this waiting change on an account change, so the card is
        // also noted for that account and sent when it signs back in (`resume`).
        ensureMetadataLoaded()
        var noted = false
        for (account, entry) in heldByAccount where entry.ids.contains(id) && entry.touched?.contains(id) != true {
            heldByAccount[account]?.touched = (entry.touched ?? []).union([id])
            noted = true
        }
        if noted { saveHeld() }
    }

    func enqueueDelete(_ cutlingID: UUID) {
        let recordID = CKRecord.ID(
            recordName: cutlingID.uuidString,
            zoneID: CKRecordZone.ID(zoneName: Self.zoneName)
        )
        syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
        syncEngine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
    }

    /// Queues the records of these cutlings and folders, by id.
    func enqueueAll(_ ids: [UUID]) {
        let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
        syncEngine.state.add(pendingDatabaseChanges: [
            .saveZone(CKRecordZone(zoneName: Self.zoneName))
        ])
        let saves: [CKSyncEngine.PendingRecordZoneChange] = ids.map {
            .saveRecord(CKRecord.ID(recordName: $0.uuidString, zoneID: zoneID))
        }
        syncEngine.state.add(pendingRecordZoneChanges: saves)
    }

    // MARK: - State Persistence

    /// Direct CloudKit query, bypassing CKSyncEngine (for KVS-triggered fast sync).
    /// Merges remote records INTO local — adds missing and updates existing, but NEVER deletes.
    /// Deletions are only handled through CKSyncEngine's proper change-tracking mechanism.
    private func directFetchFromCloudKit() async {
        print("📡 directFetchFromCloudKit: starting")
        setSyncing(true)
        let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
        let query = CKQuery(recordType: Self.cutlingRecordType, predicate: NSPredicate(value: true))
        
        do {
            let (results, _) = try await container.privateCloudDatabase.records(
                matching: query,
                inZoneWith: zoneID
            )
            
            var remoteCutlings: [Cutling] = []
            var remoteFolders: [CutlingFolder] = []
            for (_, result) in results {
                if case .success(let record) = result {
                    setLastKnownRecord(record, for: record.recordID.recordName)
                    if let f = folder(from: record) {
                        remoteFolders.append(f)
                    } else if let c = await cutling(from: record) {
                        remoteCutlings.append(c)
                    }
                }
            }
            print("📡 directFetchFromCloudKit: got \(remoteCutlings.count) cutlings")
            
            // Merge remote into local: add missing, update existing, never delete (a query can return part of the zone),
            // and never bring back what this device deleted.
            await merge(remoteCutlings, folders: remoteFolders)
        } catch {
            Self.log.error("directFetchFromCloudKit failed: \(error)")
        }
        setSyncing(false)
    }

    private func loadStateSerialization() -> CKSyncEngine.State.Serialization? {
        guard let data = try? Data(contentsOf: stateURL) else { return nil }
        return try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data)
    }

    private func saveStateSerialization(_ state: CKSyncEngine.State.Serialization) {
        do {
            let data = try JSONEncoder().encode(state)
            try data.write(to: stateURL, options: .atomic)
        } catch {
            Self.log.error("Failed to save engine state: \(error)")
        }
    }

    // MARK: - Record Metadata Persistence

    private func loadRecordMetadata() {
        guard let data = try? Data(contentsOf: metadataURL),
              let decoded = try? JSONDecoder().decode([String: Data].self, from: data) else {
            return
        }
        lastKnownRecordMetadata = decoded
    }

    private func saveRecordMetadata() {
        guard let data = try? JSONEncoder().encode(lastKnownRecordMetadata) else { return }
        try? data.write(to: metadataURL, options: .atomic)
    }

    private func setLastKnownRecord(_ record: CKRecord, for id: String) {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        coder.finishEncoding()
        lastKnownRecordMetadata[id] = coder.encodedData
        saveRecordMetadata()
    }

    private func lastKnownRecord(for id: String) -> CKRecord? {
        guard let data = lastKnownRecordMetadata[id] else { return nil }
        guard let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        coder.requiresSecureCoding = true
        return CKRecord(coder: coder)
    }

    private func removeLastKnownRecord(for id: String) {
        lastKnownRecordMetadata[id] = nil
        saveRecordMetadata()
    }

    // MARK: - Cutling ↔ CKRecord Conversion

    private func record(for cutling: Cutling) -> CKRecord {
        let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
        let recordID = CKRecord.ID(recordName: cutling.id.uuidString, zoneID: zoneID)

        // Reuse last known server record to include server change tag
        let known = lastKnownRecord(for: cutling.id.uuidString)
        let record = known ?? CKRecord(recordType: Self.cutlingRecordType, recordID: recordID)

        record["name"] = cutling.name as CKRecordValue
        record["value"] = cutling.value as CKRecordValue
        CutlingIcon.write(cutling.icon, into: record, imagesDirectory: imagesDirectory)
        record["kind"] = cutling.kind.rawValue as CKRecordValue
        record["sortOrder"] = cutling.sortOrder as CKRecordValue
        record["lastModifiedDate"] = cutling.lastModifiedDate as CKRecordValue
        if let expiresAt = cutling.expiresAt {
            record["expiresAt"] = expiresAt as CKRecordValue
        } else {
            record["expiresAt"] = nil
        }
        if let color = cutling.color {
            record["color"] = color as CKRecordValue
        } else {
            record["color"] = nil
        }
        if let triggers = cutling.inputTypeTriggers, !triggers.isEmpty {
            record["inputTypeTriggers"] = triggers as CKRecordValue
        } else {
            record["inputTypeTriggers"] = nil
        }
        if CloudKitSchema.writesMetadataFields {
            record["createdDate"] = cutling.createdDate as CKRecordValue
            record["userSetInputType"] = (cutling.userSetInputType ? 1 : 0) as CKRecordValue
            record["format"] = cutling.format?.rawValue as CKRecordValue?
        }
        if CloudKitSchema.writesPinnedField {
            record["pinned"] = (cutling.isPinned ? 1 : 0) as CKRecordValue
        }
        if CloudKitSchema.writesFolders {
            record["folder"] = cutling.folder?.uuidString as CKRecordValue?
        }

        // Image asset: sent with a new record or a changed picture only; otherwise the field is left unset and the server
        // keeps the picture it has, so sorting 500 photos does not upload 500 photos.
        if cutling.kind == .image, let filename = cutling.imageFilename {
            let imageURL = imagesDirectory.appendingPathComponent(filename)
            let id = cutling.id.uuidString
            if let fileDate = (try? imageURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate,
               known == nil || uploadedImageDates[id] != fileDate {
                record["imageAsset"] = CKAsset(fileURL: imageURL)
                attachingImageDates[id] = fileDate
            }
        } else {
            record["imageAsset"] = nil
        }

        return record
    }

    /// A folder's record: the `Cutling` record type with kind "folder", its name, icon, colour, place and date in the fields a
    /// cutling uses, and an empty value (a 2.0 client reads name, value, icon and kind, fails on the kind and skips it).
    private func record(for folder: CutlingFolder) -> CKRecord {
        let recordID = CKRecord.ID(recordName: folder.id.uuidString, zoneID: CKRecordZone.ID(zoneName: Self.zoneName))
        let record = lastKnownRecord(for: folder.id.uuidString) ?? CKRecord(recordType: Self.cutlingRecordType, recordID: recordID)
        record["name"] = folder.name as CKRecordValue
        record["value"] = "" as CKRecordValue
        CutlingIcon.write(folder.icon, into: record, imagesDirectory: imagesDirectory)
        record["kind"] = CutlingFolder.recordKind as CKRecordValue
        record["sortOrder"] = folder.sortOrder as CKRecordValue
        record["lastModifiedDate"] = folder.lastModifiedDate as CKRecordValue
        record["color"] = folder.color as CKRecordValue?
        return record
    }

    /// The folder a record holds, or nil for a cutling's record.
    private func folder(from record: CKRecord) -> CutlingFolder? {
        guard record["kind"] as? String == CutlingFolder.recordKind, let id = UUID(uuidString: record.recordID.recordName) else { return nil }
        return CutlingFolder(
            id: id,
            name: record["name"] as? String ?? "",
            icon: CutlingIcon.read(from: record, symbol: record["icon"] as? String ?? CutlingFolder.defaultIcon, imagesDirectory: imagesDirectory),
            color: record["color"] as? String,
            sortOrder: record["sortOrder"] as? Int ?? 0,
            lastModifiedDate: record["lastModifiedDate"] as? Date ?? (record.modificationDate ?? Date())
        )
    }

    private func cutling(from record: CKRecord) async -> Cutling? {
        guard let name = record["name"] as? String,
              let value = record["value"] as? String,
              let icon = record["icon"] as? String,
              let kindRaw = record["kind"] as? String,
              let kind = CutlingKind(rawValue: kindRaw) else {
            Self.log.error("Failed to decode cutling from record \(record.recordID)")
            return nil
        }

        guard let id = UUID(uuidString: record.recordID.recordName) else {
            Self.log.error("Invalid UUID in record name: \(record.recordID.recordName)")
            return nil
        }

        let sortOrder = record["sortOrder"] as? Int ?? 0
        let lastModified = record["lastModifiedDate"] as? Date ?? (record.modificationDate ?? Date())
        let expiresAt = record["expiresAt"] as? Date
        let color = record["color"] as? String
        let inputTypeTriggers = record["inputTypeTriggers"] as? [String]
        // Absent on records saved before these fields synced.
        let createdDate = record["createdDate"] as? Date ?? lastModified
        let userSetInputType = (record["userSetInputType"] as? Int ?? 0) != 0
        let format = (record["format"] as? String).flatMap(TextFormat.init(rawValue:))
        let pinned = (record["pinned"] as? Int).map { $0 != 0 }
        let folder = (record["folder"] as? String).flatMap(UUID.init(uuidString:))

        // A picture icon's file is stored before the cutling that names it.
        let storedIcon = CutlingIcon.read(from: record, symbol: icon, imagesDirectory: imagesDirectory)
        var imageFilename: String? = nil
        // A newer copy here keeps its own picture: the merge keeps the local cutling, whose file is named by its id, so
        // copying an older remote asset over that file first would hand the old picture back under the newer date.
        // Icons are drawn filled as Shortcuts draws them, whatever an older build saved; no device restamps a card to do it.
        let (localIsNewer, filledIcon) = await MainActor.run {
            (store.cutlings.first { $0.id == id }.map { Cutling.isNewer($0.lastModifiedDate, than: lastModified) } ?? false,
             Cutling.filledSymbolName(storedIcon))
        }
        if kind == .image, localIsNewer {
            imageFilename = id.uuidString + ".png"
        } else if kind == .image, let asset = record["imageAsset"] as? CKAsset, let fileURL = asset.fileURL {
            // Stored like any picture: the file and its thumbnail together.
            imageFilename = await store.storeImage(copying: fileURL, named: id.uuidString + ".png")
            if imageFilename == nil { Self.log.error("Failed to copy image asset") }
        }

        return Cutling(
            id: id,
            name: name,
            value: value,
            icon: filledIcon,
            kind: kind,
            imageFilename: imageFilename,
            sortOrder: sortOrder,
            createdDate: createdDate,
            lastModifiedDate: lastModified,
            expiresAt: expiresAt,
            color: color,
            inputTypeTriggers: inputTypeTriggers,
            userSetInputType: userSetInputType,
            format: format,
            pinned: pinned,
            folder: folder
        )
    }

    // MARK: - Apply Remote Changes to Local Store

    private func applyRemoteChanges(
        modifications: [CKDatabase.RecordZoneChange.Modification],
        deletions: [CKDatabase.RecordZoneChange.Deletion]
    ) async {
        print("📡 Applying \(modifications.count) remote modifications, \(deletions.count) deletions")

        // Process modifications: decode records and update metadata (actor-isolated work)
        var modifiedCutlings: [(String, Cutling)] = []
        var modifiedFolders: [CutlingFolder] = []
        for modification in modifications {
            let record = modification.record
            let id = record.recordID.recordName
            setLastKnownRecord(record, for: id)
            if let f = folder(from: record) {
                modifiedFolders.append(f)
            } else if let c = await cutling(from: record) {
                modifiedCutlings.append((id, c))
            }
        }

        // Process deletions: clean up metadata and image files (actor-isolated work)
        let deletedIDs = Set(deletions.map { $0.recordID.recordName })
        for id in deletedIDs {
            removeLastKnownRecord(for: id)
        }

        await merge(modifiedCutlings.map(\.1), folders: modifiedFolders, deletedIDs: Set(deletedIDs.compactMap(UUID.init(uuidString:))))
    }

    // MARK: - Sync Status

    private func setProblem(_ problem: SyncProblem?) async {
        await MainActor.run { if store.syncProblem != problem { store.syncProblem = problem } }
    }

    private func setSyncing(_ value: Bool) {
        Task { @MainActor in
            self.store.isSyncing = value
        }
    }
}

// MARK: - CKSyncEngineDelegate

extension CloudKitSyncManager: CKSyncEngineDelegate {

    nonisolated func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        print("📡 CKSyncEngine event: \(event)")
        switch event {

        case .stateUpdate(let stateUpdate):
            await saveStateSerialization(stateUpdate.stateSerialization)

        case .accountChange(let accountChange):
            await handleAccountChange(accountChange)

        case .fetchedDatabaseChanges(let fetched):
            await handleFetchedDatabaseChanges(fetched)

        case .fetchedRecordZoneChanges(let fetched):
            await handleFetchedRecordZoneChanges(fetched)

        case .sentRecordZoneChanges(let sent):
            await handleSentRecordZoneChanges(sent)

        case .sentDatabaseChanges:
            break

        case .willFetchChanges, .willFetchRecordZoneChanges:
            await setSyncing(true)

        case .didFetchRecordZoneChanges:
            break

        case .didFetchChanges:
            await setSyncing(false)

        case .willSendChanges:
            await setSyncing(true)

        case .didSendChanges:
            await setSyncing(false)

        @unknown default:
            Self.log.info("Unknown sync event: \(event)")
        }
    }

    nonisolated func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let scope = context.options.scope
        let pendingChanges = syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }

        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pendingChanges) { recordID in
            await self.recordForPendingChange(recordID)
        }
    }

    // MARK: - Internal Event Handlers

    private func recordForPendingChange(_ recordID: CKRecord.ID) async -> CKRecord? {
        let id = recordID.recordName
        let (cutling, folder) = await MainActor.run {
            (store.cutlings.first { $0.id.uuidString == id }, store.folders.first { $0.id.uuidString == id })
        }
        // The one gate every upload passes: a card held for another iCloud account never goes up to this one, and a folder
        // goes up only once the schema has its cutlings' field.
        if let cutling, !heldIDs.contains(cutling.id) {
            return record(for: cutling)
        } else if let folder, CloudKitSchema.writesFolders, !heldIDs.contains(folder.id) {
            return record(for: folder)
        } else {
            syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return nil
        }
    }

    private func handleAccountChange(_ event: CKSyncEngine.Event.AccountChange) async {
        ensureMetadataLoaded()
        switch event.changeType {
        case .signIn(let current):
            // Its own account back: what it knew of it returns. Another account: the last account's records mean nothing to it.
            // Then only cards never uploaded to it go up; re-sending every card would bring back cards another device deleted.
            if !(await resume(account: current.recordName)), !heldByAccount.isEmpty { forgetAccountRecords() }
            saveHeld()
            await uploadUnsyncedCutlings()
            await enqueueOutstandingDeletes()

        case .switchAccounts(let previous, let current):
            await holdCards(for: previous.recordName)
            if !(await resume(account: current.recordName)) { forgetAccountRecords() }
            saveHeld()
            await uploadUnsyncedCutlings()
            await enqueueOutstandingDeletes()

        case .signOut(let previous):
            // The records stay known in case the same account signs back in; another account clears them then.
            await holdCards(for: previous.recordName)
            saveHeld()

        @unknown default:
            Self.log.info("Unknown account change: \(event)")
        }
    }

    /// Every card here not already held for an account is held for `account`, the one that just left this device, with
    /// what this device knew of that account's records.
    private func holdCards(for account: String) async {
        let local = await MainActor.run { store.cutlings.map(\.id) + store.folders.map(\.id) }
        let heldElsewhere = heldByAccount.filter { $0.key != account }.values.reduce(into: Set<UUID>()) { $0.formUnion($1.ids) }
        var entry = heldByAccount[account] ?? HeldAccount()
        entry.ids.formUnion(local.filter { !heldElsewhere.contains($0) })
        entry.metadata.merge(lastKnownRecordMetadata) { _, current in current }
        entry.imageDates.merge(uploadedImageDates) { _, current in current }
        entry.leftAt = min(entry.leftAt, Date())
        heldByAccount[account] = entry
    }

    /// When `account` held cards here, makes what this device knew of it current again, releases its cards and sends the ones
    /// edited while it was away. False when it held nothing here.
    private func resume(account: String) async -> Bool {
        guard let entry = heldByAccount.removeValue(forKey: account) else { return false }
        lastKnownRecordMetadata = entry.metadata
        saveRecordMetadata()
        uploadedImageDates = entry.imageDates
        Self.write(uploadedImageDates, to: imageDatesURL)
        let editedSince = await MainActor.run {
            store.cutlings.filter { entry.ids.contains($0.id)
                && (Cutling.isNewer($0.lastModifiedDate, than: entry.leftAt) || entry.touched?.contains($0.id) == true) }.map(\.id)
            + store.folders.filter { entry.ids.contains($0.id)
                && (Cutling.isNewer($0.lastModifiedDate, than: entry.leftAt) || entry.touched?.contains($0.id) == true) }.map(\.id)
        }
        for id in editedSince { enqueueSave(id: id) }
        return true
    }

    private func saveHeld() {
        Self.write(heldByAccount, to: heldURL)
        let held = heldIDs
        Task { @MainActor [store] in store.setPreviousAccount(held) }
    }

    /// The person's answer to "keep the previous account's cutlings?". Keep: they become this device's own and go up to the
    /// account signed in now, or the next one (their old records are forgotten, so they are sent as new). Delete: they leave
    /// this device only; the account they came from keeps them.
    func resolvePreviousAccount(keep: Bool) async {
        ensureMetadataLoaded()
        let ids = heldIDs
        heldByAccount.removeAll()
        if keep {
            forgetAccountRecords()
            saveHeld()
            await uploadUnsyncedCutlings()
        } else {
            saveHeld()
            await MainActor.run { store.removeFromThisDevice(ids) }
        }
    }

    private func forgetAccountRecords() {
        lastKnownRecordMetadata.removeAll()
        saveRecordMetadata()
        uploadedImageDates.removeAll()
        Self.write(uploadedImageDates, to: imageDatesURL)
        heldSaves.removeAll()
        Self.write(heldSaves, to: heldSavesURL)
    }

    private func handleFetchedDatabaseChanges(_ event: CKSyncEngine.Event.FetchedDatabaseChanges) {
        for deletion in event.deletions {
            if deletion.zoneID.zoneName == Self.zoneName {
                Self.log.log("Zone deleted — clearing metadata but preserving local cutlings")
                lastKnownRecordMetadata.removeAll()
                saveRecordMetadata()
                // Re-upload all local cutlings to recreate the zone
                Task {
                    let ids = await MainActor.run { self.store.cutlings.map(\.id) + self.store.folders.map(\.id) }
                    if !ids.isEmpty {
                        self.enqueueAll(ids)
                    }
                }
            }
        }
    }

    private func handleFetchedRecordZoneChanges(_ event: CKSyncEngine.Event.FetchedRecordZoneChanges) async {
        if !event.modifications.isEmpty || !event.deletions.isEmpty {
            await applyRemoteChanges(modifications: event.modifications, deletions: event.deletions)
        }
    }

    private func handleSentRecordZoneChanges(_ event: CKSyncEngine.Event.SentRecordZoneChanges) async {
        var newPendingZoneChanges = [CKSyncEngine.PendingRecordZoneChange]()
        var newPendingDBChanges = [CKSyncEngine.PendingDatabaseChange]()

        // Handle successful saves
        for savedRecord in event.savedRecords {
            let id = savedRecord.recordID.recordName
            setLastKnownRecord(savedRecord, for: id)
            if let date = attachingImageDates.removeValue(forKey: id) { uploadedImageDates[id] = date }
        }
        for deletedID in event.deletedRecordIDs {
            removeLastKnownRecord(for: deletedID.recordName)
            uploadedImageDates[deletedID.recordName] = nil
        }
        if !event.savedRecords.isEmpty || !event.deletedRecordIDs.isEmpty {
            Self.write(uploadedImageDates, to: imageDatesURL)
        }
        var heldChanged = false
        // A delete of a record iCloud no longer has is done: the record is forgotten, so it is not sent again at every start.
        for (recordID, error) in event.failedRecordDeletes where error.code == .unknownItem {
            removeLastKnownRecord(for: recordID.recordName)
        }

        // Poke other devices now that records are on the server
        if !event.savedRecords.isEmpty || !event.deletedRecordIDs.isEmpty {
            pokeOtherDevices()
        }

        // Handle failed saves
        for failure in event.failedRecordSaves {
            let failedRecord = failure.record
            let id = failedRecord.recordID.recordName

            switch failure.error.code {
            case .serverRecordChanged:
                // Conflict: the server copy merges through the store's one merge, with this card's save counted as waiting;
                // when the result still differs from the server, it goes up again on the server's change tag.
                guard let serverRecord = failure.error.serverRecord else {
                    Self.log.error("No server record for conflict on \(id)")
                    continue
                }
                setLastKnownRecord(serverRecord, for: id)
                attachingImageDates[id] = nil
                if let remoteFolder = folder(from: serverRecord) {
                    // With the deletes still waiting: a folder deleted here since this save was sent stays deleted.
                    let deletes = pendingIDs().deletes
                    let outcome = await MainActor.run { store.mergeRemote([], folders: [remoteFolder], pendingDeletes: deletes) }
                    if outcome.reuploadFolders.contains(remoteFolder.id) { newPendingZoneChanges.append(.saveRecord(failedRecord.recordID)) }
                    continue
                }
                guard let remoteCutling = await cutling(from: serverRecord), let uuid = UUID(uuidString: id) else { continue }
                let outcome = await MainActor.run {
                    store.mergeRemote([remoteCutling], pendingSaves: [uuid])
                }
                if outcome.reupload.contains(where: { $0.id == uuid }) {
                    // Sent whole, picture included, as before a conflict: the server's picture may be another device's.
                    uploadedImageDates[id] = nil
                    newPendingZoneChanges.append(.saveRecord(failedRecord.recordID))
                }

            case .zoneNotFound:
                let zone = CKRecordZone(zoneID: failedRecord.recordID.zoneID)
                newPendingDBChanges.append(.saveZone(zone))
                newPendingZoneChanges.append(.saveRecord(failedRecord.recordID))
                removeLastKnownRecord(for: id)

            case .unknownItem:
                newPendingZoneChanges.append(.saveRecord(failedRecord.recordID))
                removeLastKnownRecord(for: id)

            case .networkFailure, .networkUnavailable, .zoneBusy, .serviceUnavailable,
                 .notAuthenticated, .operationCancelled, .requestRateLimited, .accountTemporarilyUnavailable:
                // Transient: CKSyncEngine retries these itself (CKSyncEngine.h, Error Handling), after retryAfterSeconds for a rate limit.
                Self.log.debug("Retryable error for \(id): \(failure.error)")

            case .batchRequestFailed, .assetFileNotFound:
                // Another record failed the batch, or the picture changed while it uploaded: sent again (a picture whose file
                // is gone goes without it).
                attachingImageDates[id] = nil
                newPendingZoneChanges.append(.saveRecord(failedRecord.recordID))

            case .quotaExceeded:
                attachingImageDates[id] = nil
                heldSaves.insert(id)
                heldChanged = true
                await setProblem(.iCloudFull)

            default:
                // Not lost: kept and offered again at the next start or foreground.
                Self.log.fault("Unhandled error saving \(id): \(failure.error)")
                attachingImageDates[id] = nil
                heldSaves.insert(id)
                heldChanged = true
            }
        }
        if heldChanged {
            Self.write(heldSaves, to: heldSavesURL)
            // Out of the engine's waiting list, or every edit's send would carry the held pictures up again and fail again;
            // `retryHeldSaves` puts them back. A card edited meanwhile is queued by its edit as usual.
            let zoneID = CKRecordZone.ID(zoneName: Self.zoneName)
            syncEngine.state.remove(pendingRecordZoneChanges: heldSaves.map { .saveRecord(CKRecord.ID(recordName: $0, zoneID: zoneID)) })
        }
        // iCloud took a save and none waits for room: the full state is over.
        if !event.savedRecords.isEmpty, heldSaves.isEmpty { await setProblem(nil) }

        if !newPendingDBChanges.isEmpty {
            syncEngine.state.add(pendingDatabaseChanges: newPendingDBChanges)
        }
        if !newPendingZoneChanges.isEmpty {
            syncEngine.state.add(pendingRecordZoneChanges: newPendingZoneChanges)
        }
    }
}
