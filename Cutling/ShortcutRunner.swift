//
//  ShortcutRunner.swift
//  Cutling (app and Mac app only)
//
//  Runs one of the person's Shortcuts and reads back what it returns, where the platform allows it:
//  - macOS: an Apple Event to Shortcuts Events, which runs the shortcut in the background and replies with its result
//    (its `run` command in access group com.apple.shortcuts.run; the sandboxed build carries the scripting-targets
//    entitlement for it). The event is sent from a background task, since NSAppleScript is main-thread only and a cold
//    first run takes up to about six seconds. Proved on macOS 27.2 with a sandboxed test app.
//  - iOS: Shortcuts' x-callback-url. Shortcuts opens, runs the shortcut and opens `cutling://shortcut-result` with its
//    text in `result`. iOS has no API that hands a shortcut's output to an app without that hop, and none at all for
//    an extension (iOS 27.2 SDK), so the keyboard and the sheets never call this.
//  Every result is kept as the latest value (ShortcutResults.swift). Full account: docs/plans/programmable-cutlings/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if os(macOS)
import AppKit
import CoreServices
#else
import UIKit
#endif

@MainActor
final class ShortcutRunner {
    static let shared = ShortcutRunner()

    /// How long a run is waited for: longer on iOS, where the person may be looking at Shortcuts.
    #if os(macOS)
    static let timeout: TimeInterval = 20
    #else
    static let timeout: TimeInterval = 60
    #endif

    /// Runs `name` with `input` and keeps a value it returns as the latest.
    func run(_ name: String, input: String?) async -> ShortcutRun {
        let outcome = await platformRun(name, input: input)
        if case .value(let value) = outcome { ShortcutResults.save(value, name: name, input: input) }
        return outcome
    }

    /// Runs every Shortcut result among `fields` whose input is filled and that has no value yet, one after another,
    /// in order; `update` hears each one as it starts and ends.
    func runAll(_ fields: [Placeholders.Field], values: [String: String],
                update: (Placeholders.Field, ShortcutRun?) -> Void) async -> [String: ShortcutRun] {
        var out: [String: ShortcutRun] = [:]
        for field in fields {
            guard let ref = field.shortcut, values[field.key] == nil else { continue }
            let input = ShortcutResults.input(of: field, values: values)
            if ref.input != nil, input?.isEmpty != false { continue }
            update(field, nil)
            let outcome = await run(ref.name, input: input)
            out[field.key] = outcome
            update(field, outcome)
        }
        return out
    }

    #if os(macOS)

    // MARK: macOS

    nonisolated enum Permission: Sendable { case allowed, denied, notAsked, unavailable }

    nonisolated private static let bundleID = "com.apple.shortcuts.events"

    /// Whether Cutling may control Shortcuts Events, without asking. With `ask`, macOS shows its question when it was
    /// never answered; it is asked off the main thread since macOS waits for the person.
    nonisolated static func permission(ask: Bool) async -> Permission {
        await Task.detached(priority: .userInitiated) {
            let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)
            guard let desc = unsafe target.aeDesc else { return .unavailable }
            let status = unsafe AEDeterminePermissionToAutomateTarget(desc, typeWildCard, typeWildCard, ask)
            switch Int(status) {
            case Int(noErr): return .allowed
            case Int(errAEEventNotPermitted): return .denied
            case Int(errAEEventWouldRequireUserConsent): return .notAsked
            default:
                // procNotFound: Shortcuts Events is not running yet; it launches on the first event, so ask again after one.
                return status == OSStatus(procNotFound) ? (ask ? .allowed : .notAsked) : .unavailable
            }
        }.value
    }

    private func platformRun(_ name: String, input: String?) async -> ShortcutRun {
        let timeout = Self.timeout
        return await Task.detached(priority: .userInitiated) {
            var outcome = Self.send(name: name, input: input, timeout: timeout)
            // A cold first run can reply before the shortcut's output is in (`missing value`); one more try reads it.
            if outcome == .nothing { outcome = Self.send(name: name, input: input, timeout: timeout) }
            return outcome
        }.value
    }

    /// `run shortcut "<name>" with input "<input>"` to Shortcuts Events, waiting for the reply.
    nonisolated private static func send(name: String, input: String?, timeout: TimeInterval) -> ShortcutRun {
        let event = NSAppleEventDescriptor(eventClass: fourCC("srct"), eventID: fourCC("run "),
                                           targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: bundleID),
                                           returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        event.setParam(specifier(class: "srct", form: "name", data: NSAppleEventDescriptor(string: name)), forKeyword: keyDirectObject)
        if let input { event.setParam(NSAppleEventDescriptor(string: input), forKeyword: fourCC("inpt")) }
        do {
            let reply = try event.sendEvent(options: [.waitForReply, .canInteract], timeout: timeout)
            // An error the shortcut or Shortcuts Events raised comes back inside the reply, not as a thrown error.
            if let code = reply.paramDescriptor(forKeyword: fourCC("errn"))?.int32Value, code != 0 {
                let message = reply.paramDescriptor(forKeyword: fourCC("errs"))?.stringValue
                switch Int(code) {
                case Int(errAENoSuchObject): return .missing
                case Int(errAEEventNotPermitted), Int(errAEEventWouldRequireUserConsent): return .notAllowed
                case Int(errAETimeout): return .timedOut
                default: return .failed(message)
                }
            }
            return result(of: reply.paramDescriptor(forKeyword: keyDirectObject))
        } catch {
            let code = (error as NSError).code
            switch code {
            case Int(errAEEventNotPermitted), Int(errAEEventWouldRequireUserConsent): return .notAllowed
            case Int(errAETimeout): return .timedOut
            case Int(errAENoSuchObject): return .missing
            default: return .failed((error as NSError).userInfo[NSLocalizedDescriptionKey] as? String)
            }
        }
    }

    /// The text of a reply: Shortcuts Events answers with a list of the shortcut's outputs.
    nonisolated private static func result(of descriptor: NSAppleEventDescriptor?) -> ShortcutRun {
        guard let descriptor else { return .nothing }
        var parts: [String] = []
        if descriptor.descriptorType == typeAEList {
            if descriptor.numberOfItems > 0 {
                for index in 1...descriptor.numberOfItems {
                    if let text = descriptor.atIndex(index)?.stringValue { parts.append(text) }
                }
            }
        } else if let text = descriptor.stringValue {
            parts.append(text)
        }
        return ShortcutResults.clean(parts.joined(separator: "\n")).map { .value($0) } ?? .nothing
    }

    /// The person's shortcut names, for the editor's list, or nil when they cannot be read.
    nonisolated static func names() async -> [String]? {
        await Task.detached(priority: .userInitiated) {
            let every = specifier(class: "srct", form: "indx", data: NSAppleEventDescriptor(enumCode: fourCC("all ")))
            let names = specifier(class: "prop", form: "prop", data: NSAppleEventDescriptor(typeCode: fourCC("pnam")), container: every)
            let event = NSAppleEventDescriptor(eventClass: fourCC("core"), eventID: fourCC("getd"),
                                               targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: bundleID),
                                               returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
            event.setParam(names, forKeyword: keyDirectObject)
            guard let reply = try? event.sendEvent(options: [.waitForReply, .canInteract], timeout: 20),
                  let list = reply.paramDescriptor(forKeyword: keyDirectObject), list.numberOfItems > 0 else { return nil }
            return (1...list.numberOfItems).compactMap { list.atIndex($0)?.stringValue }
        }.value
    }

    nonisolated private static func specifier(class code: String, form: String, data: NSAppleEventDescriptor,
                                              container: NSAppleEventDescriptor = .null()) -> NSAppleEventDescriptor {
        let spec = NSAppleEventDescriptor.record().coerce(toDescriptorType: fourCC("obj "))!
        spec.setDescriptor(NSAppleEventDescriptor(typeCode: fourCC(code)), forKeyword: fourCC("want"))
        spec.setDescriptor(NSAppleEventDescriptor(enumCode: fourCC(form)), forKeyword: fourCC("form"))
        spec.setDescriptor(data, forKeyword: fourCC("seld"))
        spec.setDescriptor(container, forKeyword: fourCC("from"))
        return spec
    }

    nonisolated private static func fourCC(_ text: String) -> FourCharCode {
        text.utf8.reduce(0) { ($0 << 8) | FourCharCode($1) }
    }

    #else

    // MARK: iOS

    private var waiting: [String: CheckedContinuation<ShortcutRun, Never>] = [:]
    /// The shortcut each waiting run asked for, to tell its error apart: Shortcuts' "not found" names it.
    private var asked: [String: String] = [:]

    private func platformRun(_ name: String, input: String?) async -> ShortcutRun {
        let id = UUID().uuidString
        var query: [(String, String)] = [("name", name)]
        if let input { query += [("input", "text"), ("text", input)] }
        // The callbacks name the shortcut and its input, so a result that comes back after iOS ended Cutling, or after the
        // wait timed out, is still kept as the latest value the keyboard types.
        Self.started(id, name: name, input: input)
        func callback(_ host: String) -> String {
            var parts = URLComponents()
            parts.scheme = "cutling"
            parts.host = host
            parts.queryItems = [URLQueryItem(name: "id", value: id)]
            return parts.string ?? "cutling://\(host)?id=\(id)"
        }
        query += [("x-success", callback("shortcut-result")), ("x-error", callback("shortcut-error")),
                  ("x-cancel", callback("shortcut-cancel"))]
        guard let url = URL(string: "shortcuts://x-callback-url/run-shortcut?" + query.map { "\($0)=\(Self.encode($1))" }.joined(separator: "&")),
              await UIApplication.shared.open(url) else { return .failed(nil) }
        return await withCheckedContinuation { continuation in
            waiting[id] = continuation
            asked[id] = name
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(Self.timeout))
                self?.finish(id, .timedOut)
            }
        }
    }

    /// Shortcuts coming back: `cutling://shortcut-result?id=…&result=…`, `shortcut-error?…&errorMessage=…`, `shortcut-cancel`.
    /// Returns whether the link was one of these.
    @discardableResult
    func handle(_ url: URL) -> Bool {
        guard url.scheme == "cutling", let host = url.host, host.hasPrefix("shortcut-") else { return false }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func item(_ name: String) -> String? { items.first { $0.name == name }?.value }
        guard let id = item("id") else { return true }
        switch host {
        case "shortcut-result":
            let value = ShortcutResults.clean(item("result"))
            // Kept here, not only by the run that waits: that run is gone if iOS ended the app or the wait timed out. Only
            // for a run Cutling started (its id was recorded), so another app's link cannot set what the keyboard types.
            if let value, let run = Self.takeStarted(id) { ShortcutResults.save(value, name: run.name, input: run.input) }
            finish(id, value.map { .value($0) } ?? .nothing)
        case "shortcut-error":
            let message = item("errorMessage")
            finish(id, Self.isMissing(message, name: asked[id] ?? Self.takeStarted(id)?.name) ? .missing : .failed(message))
        default: finish(id, .cancelled)
        }
        return true
    }

    /// The runs Cutling started and has not heard back from, by callback id, kept in the app's own defaults so they
    /// outlive the process; the newest 20, each for a day.
    private struct StartedRun: Codable { var name: String; var input: String?; var at: Date }
    private static let startedKey = "shortcutRunsStarted"

    private static func started(_ id: String, name: String, input: String?) {
        var all = startedRuns().filter { Date().timeIntervalSince($0.value.at) < 86_400 }
        all[id] = StartedRun(name: name, input: input, at: Date())
        if all.count > 20 { for old in all.sorted(by: { $0.value.at > $1.value.at }).dropFirst(20) { all[old.key] = nil } }
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: startedKey)
    }

    private static func takeStarted(_ id: String) -> StartedRun? {
        var all = startedRuns()
        guard let run = all.removeValue(forKey: id), Date().timeIntervalSince(run.at) < 86_400 else { return nil }
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: startedKey)
        return run
    }

    private static func startedRuns() -> [String: StartedRun] {
        UserDefaults.standard.data(forKey: startedKey).flatMap { try? JSONDecoder().decode([String: StartedRun].self, from: $0) } ?? [:]
    }

    private func finish(_ id: String, _ outcome: ShortcutRun) {
        asked[id] = nil
        waiting.removeValue(forKey: id)?.resume(returning: outcome)
    }

    /// Whether Shortcuts' error says the shortcut is not on the device. Its alert reads "The file doesn't exist. Could not
    /// find the shortcut “<name>”." (iOS 27.2 simulator), in the person's language with that language's quotes, so the
    /// name inside quotes is what tells; an error from inside a shortcut that ran names its action, and a bare word such
    /// as a shortcut called "Text" inside other words does not count.
    nonisolated static func isMissing(_ message: String?, name: String?) -> Bool {
        guard let message, !message.isEmpty else { return false }
        if let name, !name.isEmpty {
            let quotes: [(String, String)] = [("“", "”"), ("\"", "\""), ("„", "“"), ("«", "»"), ("« ", " »"), ("「", "」"), ("『", "』"), ("‘", "’"), ("'", "'"), ("‹", "›"), ("”", "”")]
            if quotes.contains(where: { message.localizedCaseInsensitiveContains($0.0 + name + $0.1) }) { return true }
        }
        return ["could not find the shortcut", "couldn’t find the shortcut", "couldn't find the shortcut"]
            .contains { message.localizedCaseInsensitiveContains($0) }
    }

    /// A query value with everything but unreserved characters escaped, so `&` and `=` inside a callback survive.
    private static func encode(_ text: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
    }

    #endif
}
