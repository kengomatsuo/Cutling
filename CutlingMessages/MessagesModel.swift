//
//  MessagesModel.swift
//  CutlingMessages
//
//  What the Messages page shows and what a tap does: the store read from the App Group, the scope, search, a fill-in,
//  the Inserted mark and the toast. It only reads the lists; the counters, fill-in memory and the paste count it moves
//  are the ones the keyboard and the app share.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Messages
import Observation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum MessagesScope: String, CaseIterable {
    case all, images, text
}

enum MessagesToast: Equatable {
    case imageMissing, insertFailed, openFailed
}

@MainActor @Observable
final class MessagesModel {
    @ObservationIgnored weak var host: MessagesViewController?
    @ObservationIgnored let store = CutlingStore()

    /// Cutlings that have not expired, in the keyboard's order (pinned first).
    private(set) var cutlings: [Cutling] = []
    /// False until the first read: neither tiles nor the empty state show before it.
    private(set) var loaded = false
    var style: MSMessagesAppPresentationStyle = .compact

    var scope: MessagesScope = MessagesScope(rawValue: UserDefaults.standard.string(forKey: "messagesScope") ?? "") ?? .all {
        didSet { UserDefaults.standard.set(scope.rawValue, forKey: "messagesScope") }
    }
    var searching = false
    var query = ""
    /// Set while search waits for the panel to expand; the field takes focus once it has.
    private(set) var wantsSearchFocus = false

    var fill: FillSession?
    /// What the person is typing for the waiting blank.
    var draft = ""
    private(set) var wantsFieldFocus = false
    @ObservationIgnored private var fillStartedExpanded = false
    @ObservationIgnored private var inserting = false

    private(set) var marked: UUID?
    private(set) var toast: MessagesToast?
    /// Which saved pictures are GIFs, read once per file from its header.
    @ObservationIgnored private var gifCache: [String: Bool] = [:]

    var hasImages: Bool { cutlings.contains { $0.kind == .image } }
    var hasText: Bool { cutlings.contains { $0.kind == .text } }

    /// The scope as shown: All when the saved scope's kind has gone.
    var shownScope: MessagesScope {
        switch scope {
        case .images where !hasImages || !hasText, .text where !hasText || !hasImages: .all
        default: scope
        }
    }

    var shown: [Cutling] {
        if searching {
            let q = query.trimmingCharacters(in: .whitespaces)
            guard !q.isEmpty else { return cutlings }
            return cutlings.filter { $0.matchesSearch(q) }
        }
        switch shownScope {
        case .all: return cutlings
        case .images: return cutlings.filter { $0.kind == .image }
        case .text: return cutlings.filter { $0.kind == .text }
        }
    }

    /// Images draws squares; search and the other scopes draw tiles with names.
    var showsSquares: Bool { !searching && shownScope == .images }

    // MARK: - Reading

    func reload() {
        store.load()
        cutlings = Cutling.pinnedOrdered(store.cutlings.filter { !$0.isExpired })
        loaded = true
        if let fill, !cutlings.contains(where: { $0.id == fill.cutlingID }) { cancelFill() }
    }

    func thumbnail(for cutling: Cutling) -> UIImage? {
        cutling.imageFilename.flatMap { store.loadThumbnail(named: $0) }
    }

    func imageURL(for cutling: Cutling) -> URL? {
        guard let name = cutling.imageFilename else { return nil }
        let url = store.imagesDirectory.appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func isGIF(_ cutling: Cutling) -> Bool {
        guard let name = cutling.imageFilename else { return false }
        if let known = gifCache[name] { return known }
        let gif = imageURL(for: cutling).flatMap(Self.imageType(at:)) == .gif
        gifCache[name] = gif
        return gif
    }

    /// The picture's real type from its header: every saved file is named .png, whatever it holds.
    private static func imageType(at url: URL) -> UTType? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let type = CGImageSourceGetType(source) else { return nil }
        return UTType(type as String)
    }

    // MARK: - Tapping

    func tap(_ cutling: Cutling) {
        guard marked != cutling.id, !inserting else { return }
        switch cutling.kind {
        case .image: insertImage(cutling)
        case .text: useText(cutling)
        }
    }

    private func insertImage(_ cutling: Cutling) {
        guard let source = imageURL(for: cutling), let file = Self.stagedCopy(of: source, named: cutling.shownName) else {
            showToast(.imageMissing)
            return
        }
        inserting = true
        host?.insertAttachment(file) { [weak self] ok in self?.inserted(cutling, ok: ok) }
    }

    /// The saved file under the cutling's name and its real extension, in the extension's temporary folder, so Messages
    /// names the attachment well and reads a GIF as a GIF.
    private static func stagedCopy(of source: URL, named name: String) -> URL? {
        let type = imageType(at: source) ?? .png
        let safe = name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined().trimmingCharacters(in: .whitespaces)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let target = folder.appendingPathComponent(safe.isEmpty ? "Cutling" : String(safe.prefix(60)))
            .appendingPathExtension(type.preferredFilenameExtension ?? "png")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: target)
            return target
        } catch {
            return nil
        }
    }

    private func useText(_ cutling: Cutling) {
        guard let template = cutling.placeholders else {
            // Typed as written, less Cutling's invisible fill-in markers, as the keyboard types it.
            insert(cutling.filled(.now()).cutling.plainValue, for: cutling)
            return
        }
        let clipboard = template.usesClipboard ? UIPasteboard.general.string : nil
        // As the keyboard starts one (FillInRules.swift): Ifs ask only for their arm's blanks, and a Shortcut result types
        // its latest value while it is fresh and is asked for like any blank once it is old or missing.
        var session = FillSession(cutlingID: cutling.id, chunks: [], fields: [], smartSpacing: false,
                                  source: cutling.plainValue, clipboard: clipboard ?? "", auto: [])
        session.refresh()
        guard !session.fields.isEmpty else {
            insert(FillInText.render(session.chunks, values: template.effectiveValues(session.values)).text, for: cutling)
            return
        }
        fillStartedExpanded = style == .expanded
        draft = ""
        fill = session
        announceBlank()
    }

    private func insert(_ text: String, for cutling: Cutling, values: [String: String]? = nil) {
        inserting = true
        host?.insertText(text) { [weak self] ok in
            guard let self else { return }
            if ok, let values { FillInMemory.remember(values) }
            if ok { self.fill = nil; self.draft = "" }
            self.inserted(cutling, ok: ok)
        }
    }

    private func inserted(_ cutling: Cutling, ok: Bool) {
        inserting = false
        guard ok else {
            showToast(.insertFailed)
            return
        }
        FillInCounters.advance(after: cutling)
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        defaults?.set((defaults?.integer(forKey: "keyboardPasteCount") ?? 0) + 1, forKey: "keyboardPasteCount")
        UIAccessibility.post(notification: .announcement, argument: String(localized: "Inserted"))
        let id = cutling.id
        withAnimation(.smooth(duration: 0.3)) { marked = id }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            guard let self, self.marked == id else { return }
            withAnimation(.smooth(duration: 0.3)) { self.marked = nil }
        }
        if style == .expanded { host?.collapse() }
    }

    // MARK: - Search

    func beginSearch() {
        withAnimation(.easeInOut(duration: 0.2)) { searching = true }
        wantsSearchFocus = true
        host?.expand()
    }

    func endSearch() {
        guard searching else { return }
        query = ""
        wantsSearchFocus = false
        withAnimation(.easeInOut(duration: 0.2)) { searching = false }
    }

    func didTransition() {
        if style == .compact { endSearch(); wantsFieldFocus = false }
        if style == .expanded, searching { wantsSearchFocus = true }
    }

    func searchFocused() { wantsSearchFocus = false }

    // MARK: - Fill-ins

    func typeBlank() {
        wantsFieldFocus = true
        host?.expand()
    }

    func fieldFocused() { wantsFieldFocus = false }

    /// A value key: sets the waiting blank and moves on.
    func pick(_ value: String) {
        guard var session = fill, let field = session.field else { return }
        session.values[field.key] = value
        var suggested = session.suggested ?? []
        if FillInValues.isSuggestion(value, for: field) { suggested.insert(field.key) } else { suggested.remove(field.key) }
        session.suggested = suggested
        draft = ""
        advance(session)
    }

    func paste() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else { return }
        pick(String(text.prefix(FillInMemory.maxValueLength)))
    }

    /// Return or the green button: what is typed, or the chosen value, or the blank's default.
    func next() {
        guard var session = fill, let field = session.field else { return }
        let typed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty {
            session.values[field.key] = String(typed.prefix(FillInMemory.maxValueLength))
            session.suggested?.remove(field.key)
        }
        draft = ""
        advance(session)
    }

    private func advance(_ start: FillSession) {
        var session = start
        // Ifs and Shortcut results follow the value just given.
        session.refresh()
        if session.isLast {
            finish(session)
        } else {
            session.index += 1
            fill = session
            announceBlank()
        }
    }

    private func finish(_ session: FillSession) {
        guard let cutling = cutlings.first(where: { $0.id == session.cutlingID }) else { cancelFill(); return }
        fill = session
        insert(FillInText.render(session.chunks, values: session.finishedValues).text, for: cutling, values: session.rememberedValues)
    }

    func cancelFill() {
        fill = nil
        draft = ""
        wantsFieldFocus = false
        if !fillStartedExpanded { host?.collapse() }
    }

    /// The waiting blank with what is being typed in it, as the sentence shows it.
    var shownFill: FillSession? {
        guard var session = fill, let field = session.field else { return fill }
        let typed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty { session.values[field.key] = typed }
        return session
    }

    private func announceBlank() {
        guard let session = fill, let field = session.field else { return }
        UIAccessibility.post(notification: .announcement, argument: String(localized: "\(field.label), \(session.index + 1) of \(session.fields.count)"))
    }

    // MARK: - Leaving for the app

    func create(_ kind: CutlingKind) {
        guard let url = URL(string: kind == .image ? "cutling://addImage" : "cutling://addText") else { return }
        host?.openApp(url)
    }

    func showToast(_ kind: MessagesToast) {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        UIAccessibility.post(notification: .announcement, argument: kind.text)
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { toast = kind }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard let self, self.toast == kind else { return }
            withAnimation(.easeOut(duration: 0.25)) { self.toast = nil }
        }
    }
}

extension MessagesToast {
    var text: String {
        switch self {
        case .imageMissing: String(localized: "Open Cutling to load this image")
        case .insertFailed: String(localized: "Couldn’t add this to your message")
        case .openFailed: String(localized: "Open Cutling")
        }
    }

    var icon: String {
        switch self {
        case .imageMissing: "photo"
        case .insertFailed, .openFailed: "exclamationmark.triangle.fill"
        }
    }
}
