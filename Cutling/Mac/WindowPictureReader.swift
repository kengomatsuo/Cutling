//
//  WindowPictureReader.swift
//  Cutling: reads the words in a picture of the window that was in front, for apps that share no text and for the App Store build.
//
//  One picture, in memory, of one window, only after the person said yes to the picture question and macOS has allowed Screen &
//  System Audio Recording; nothing is written to disk and the picture is released when recognition returns. This file holds the
//  only ScreenCaptureKit calls in the app: `Tests/NoEarlyCapture/run.sh` fails if one appears elsewhere. Values found in a picture
//  are listed, never filled (a window's sidebar can hold another customer's number).
//  Full account: docs/plans/smart-fill-ins/README.md, SF5
//

#if os(macOS)
import AppKit
import ScreenCaptureKit
import Vision

enum WindowPictureReader {
    /// The person's yes to the picture question (set by Turn On, cleared by the Settings switch).
    static let enabledKey = "suggestFromPicture"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) && !FillInManaged.blocked }

    /// A capture that takes longer than this adds no rows.
    static let deadline: Duration = .seconds(2)

    enum Failure: Error { case notAllowed, notYetReopened, noWindow, timedOut }

    /// Whether macOS lets this process capture: false until the person turns Cutling on in Screen & System Audio Recording.
    static var allowed: Bool { CGPreflightScreenCaptureAccess() }

    /// macOS's own prompt, once per install; later calls only deep-link. Called only after the second card's Continue.
    static func requestAccess() { _ = CGRequestScreenCaptureAccess() }

    static func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") { NSWorkspace.shared.open(url) }
    }

    /// Set once Vision has answered a request in this launch; its first answer after install takes minutes (README, W17).
    nonisolated(unsafe) static private(set) var warm = false

    /// The lines of text in the top window of `pid`, in reading order.
    static func read(pid: pid_t) async throws -> [String] {
        guard enabled else { throw Failure.notAllowed }
        guard allowed else { throw Failure.notAllowed }
        let image = try await withThrowingTaskGroup(of: CGImage.self) { group in
            group.addTask { try await capture(pid: pid) }
            group.addTask { try await Task.sleep(for: deadline); throw Failure.timedOut }
            defer { group.cancelAll() }
            return try await group.next()!
        }
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        let supported = request.supportedRecognitionLanguages.map(\.maximalIdentifier)
        request.recognitionLanguages = FillInFinder.readingLanguages(supported: supported).map { Locale.Language(identifier: $0) }
        let observations = try await request.perform(on: image)
        warm = true
        return observations.compactMap { $0.topCandidates(1).first?.string }
    }

    private static func capture(pid: pid_t) async throws -> CGImage {
        let content: SCShareableContent
        do { content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true) } catch { throw Failure.notYetReopened }
        guard let window = content.windows.first(where: { $0.owningApplication?.processID == pid && $0.windowLayer == 0 && $0.frame.width > 100 && $0.frame.height > 100 })
        else { throw Failure.noWindow }
        let configuration = SCStreamConfiguration()
        configuration.width = Int(min(window.frame.width * 2, 3_000))
        configuration.height = Int(min(window.frame.height * 2, 3_000))
        configuration.showsCursor = false
        do {
            return try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: window), configuration: configuration)
        } catch {
            throw Failure.notYetReopened
        }
    }
}
#endif
