//
//  SearchDictation.swift
//  Cutling
//
//  Speaking into Cutling's search fields, on this device only. No public API puts iOS's own mic in a third-party
//  search field (docs/research/search-field-dictation.md), so Cutling listens itself.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import AVFAudio
import Combine
import Speech
import SwiftUI

/// One dictation into one search field: the words heard so far join what the field held when it began.
@MainActor @Observable final class SearchDictation {
    enum Phase: Equatable {
        case idle
        /// Asking for permission, or readying the model.
        case starting
        case listening
        /// The microphone or speech recognition was refused; Settings can allow them.
        case refused
    }

    private(set) var phase: Phase = .idle
    private var session: (any DictationSession)?
    /// Which dictation is current: what one that was stopped still says or ends with is not the next one's.
    private var run = 0

    /// Whether this device recognises speech in the person's language without the network: the mic shows only then.
    /// Asked once; SFSpeechRecognizer answers at once, and every language iOS 26's dictation model knows it knows too.
    static let canListen: Bool = SFSpeechRecognizer(locale: .current)?.supportsOnDeviceRecognition ?? false

    /// Starts listening, or stops when already listening. `write` receives the field's whole text each time the words change.
    func toggle(from text: String, write: @escaping (String) -> Void) {
        switch phase {
        case .listening, .starting:
            stop()
        case .idle, .refused:
            phase = .starting
            Task { await start(base: text, write: write) }
        }
    }

    func stop() {
        run += 1
        session?.stop()
        session = nil
        if phase != .refused { phase = .idle }
    }

    private func start(base: String, write: @escaping (String) -> Void) async {
        let mine = run
        let speech = await withCheckedContinuation { (done: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { @Sendable status in done.resume(returning: status) }
        }
        let allowed = speech == .authorized ? await AVAudioApplication.requestRecordPermission() : false
        guard run == mine else { return }
        guard allowed else {
            phase = .refused
            return
        }
        let joined: @MainActor (String) -> Void = { [weak self] heard in
            guard self?.run == mine else { return }
            // A search wants the words, not the sentence's last stop.
            let words = heard.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            write(base.isEmpty || words.isEmpty ? base + words : base + " " + words)
        }
        let ended: @MainActor () -> Void = { [weak self] in if self?.run == mine { self?.stop() } }
        do {
            let started: any DictationSession
            if #available(iOS 26, *), let locale = await DictationTranscriber.supportedLocale(equivalentTo: .current) {
                started = try await AnalyzerSession.start(locale: locale, heard: joined, ended: ended)
            } else {
                started = try RecognizerSession(locale: .current, heard: joined, ended: ended)
            }
            guard run == mine else {
                started.stop()
                return
            }
            session = started
            phase = .listening
        } catch {
            if run == mine { phase = .idle }
        }
    }
}

/// A running dictation: the microphone open and its words coming in.
@MainActor private protocol DictationSession: AnyObject {
    func stop()
}

/// The microphone, opened for dictation: the audio session set to record, and the input's buffers handed to `feed` on the
/// audio thread.
private enum Microphone {
    struct NoInput: Error {}

    static func open(feed: @escaping @Sendable (AVAudioPCMBuffer) -> Void) throws -> AVAudioEngine {
        let audio = AVAudioSession.sharedInstance()
        try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audio.setActive(true, options: .notifyOthersOnDeactivation)
        let engine = AVAudioEngine()
        do {
            // No input (a call holds it, or the device has none) reads as 0 Hz, and a tap on that raises an exception Swift cannot catch.
            let format = engine.inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw NoInput() }
            engine.inputNode.installTap(onBus: 0, bufferSize: 1024, format: format, block: tap(feed))
            engine.prepare()
            try engine.start()
            return engine
        } catch {
            close(engine)
            throw error
        }
    }

    /// Built outside the main actor: the tap runs on the audio thread, where a main-actor closure traps.
    nonisolated private static func tap(_ feed: @escaping @Sendable (AVAudioPCMBuffer) -> Void) -> AVAudioNodeTapBlock {
        { @Sendable buffer, _ in feed(buffer) }
    }

    static func close(_ engine: AVAudioEngine) {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// iOS 17 to 25, and a language iOS 26's dictation model lacks: SFSpeechRecognizer, on-device only.
@MainActor private final class RecognizerSession: DictationSession {
    private let engine: AVAudioEngine
    private let request: SFSpeechAudioBufferRecognitionRequest
    private var task: SFSpeechRecognitionTask?

    struct Unavailable: Error {}

    init(locale: Locale, heard: @escaping @MainActor (String) -> Void, ended: @escaping @MainActor () -> Void) throws {
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.supportsOnDeviceRecognition else { throw Unavailable() }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.taskHint = .search
        self.request = request
        // Appending from the audio thread is how SFSpeechAudioBufferRecognitionRequest is fed.
        nonisolated(unsafe) let fed = request
        engine = try Microphone.open { @Sendable buffer in fed.append(buffer) }
        task = recognizer.recognitionTask(with: request, resultHandler: Self.handler(heard: heard, ended: ended))
    }

    /// Built outside the main actor: Speech calls it on a queue of its own.
    nonisolated private static func handler(heard: @escaping @MainActor (String) -> Void,
                                            ended: @escaping @MainActor () -> Void) -> @Sendable (SFSpeechRecognitionResult?, (any Error)?) -> Void {
        { @Sendable result, error in
            let text = result?.bestTranscription.formattedString
            // From iOS 18 a pause closes the words with metadata, not isFinal, and what is said next would replace them
            // (developer.apple.com/forums/thread/762952): the search has its words, so it ends there.
            let done = error != nil || result?.isFinal == true || (result?.speechRecognitionMetadata?.speechDuration ?? 0) > 0
            Task { @MainActor in
                if let text { heard(text) }
                if done { ended() }
            }
        }
    }

    func stop() {
        Microphone.close(engine)
        request.endAudio()
        task?.finish()
        task = nil
    }
}

/// iOS 26 and later: SpeechAnalyzer with DictationTranscriber's short dictation, its model fetched once by iOS.
@available(iOS 26, *)
@MainActor private final class AnalyzerSession: DictationSession {
    private let engine: AVAudioEngine
    private let analyzer: SpeechAnalyzer
    private let input: AsyncStream<AnalyzerInput>.Continuation
    private let reading: Task<Void, Never>

    private init(engine: AVAudioEngine, analyzer: SpeechAnalyzer, input: AsyncStream<AnalyzerInput>.Continuation, reading: Task<Void, Never>) {
        self.engine = engine
        self.analyzer = analyzer
        self.input = input
        self.reading = reading
    }

    struct Unavailable: Error {}

    static func start(locale: Locale, heard: @escaping @MainActor (String) -> Void,
                      ended: @escaping @MainActor () -> Void) async throws -> AnalyzerSession {
        let transcriber = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        if let install = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await install.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else { throw Unavailable() }
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.prepareToAnalyze(in: format)
        let (stream, input) = AsyncStream<AnalyzerInput>.makeStream()
        let reading = Task { @MainActor in
            do {
                for try await result in transcriber.results {
                    heard(String(result.text.characters))
                    // The pause after the words ends a search's dictation.
                    if result.isFinal { break }
                }
            } catch {}
            ended()
        }
        do {
            try await analyzer.start(inputSequence: stream)
            let engine = try Microphone.open(feed: converting(to: format, into: input))
            return AnalyzerSession(engine: engine, analyzer: analyzer, input: input, reading: reading)
        } catch {
            input.finish()
            await analyzer.cancelAndFinishNow()
            throw error
        }
    }

    /// The microphone's buffers in the model's format, on the audio thread.
    nonisolated private static func converting(to format: AVAudioFormat,
                                               into input: AsyncStream<AnalyzerInput>.Continuation) -> @Sendable (AVAudioPCMBuffer) -> Void {
        nonisolated(unsafe) var converter: AVAudioConverter?
        return { @Sendable buffer in
            if buffer.format == format {
                input.yield(AnalyzerInput(buffer: buffer))
                return
            }
            if converter == nil || converter?.inputFormat != buffer.format { converter = AVAudioConverter(from: buffer.format, to: format) }
            guard let converter,
                  let converted = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(
                    (Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate).rounded(.up)) + 1) else { return }
            nonisolated(unsafe) var given = false
            converter.convert(to: converted, error: nil) { _, status in
                if given {
                    status.pointee = .noDataNow
                    return nil
                }
                given = true
                status.pointee = .haveData
                return buffer
            }
            if converted.frameLength > 0 { input.yield(AnalyzerInput(buffer: converted)) }
        }
    }

    func stop() {
        Microphone.close(engine)
        input.finish()
        let analyzer = analyzer
        Task { try? await analyzer.finalizeAndFinishThroughEndOfInput() }
    }
}

/// The mic for Choose Icon's own search field, since iOS gives a third-party field none. It listens while lit; pressed again, or
/// once the person stops speaking, it stops. Where this device cannot listen on its own it takes no place. The screen holding
/// the field owns the `SearchDictation`, so the field can know while it listens.
struct DictationMicButton: View {
    @Binding var text: String
    let dictation: SearchDictation

    var body: some View {
        if SearchDictation.canListen {
            Button {
                dictation.toggle(from: text) { text = $0 }
            } label: {
                Image(systemName: dictation.phase == .listening ? "mic.fill" : "mic")
                    .symbolEffect(.variableColor.iterative, isActive: dictation.phase == .listening)
                    .foregroundStyle(dictation.phase == .listening ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.secondary))
            }
            .accessibilityLabel(dictation.phase == .listening ? Text("Stop Dictation") : Text("Dictate"))
            .accessibilityIdentifier("searchDictation")
            .modifier(DictationEnds(dictation: dictation))
        }
    }
}

extension View {
    /// The mic inside a `.searchable` field, at its trailing end while the field is empty and while it listens, as iOS's own search
    /// fields have it. `.searchable` offers no place for one and iOS hides the bar's buttons while an iPhone searches, so it is the
    /// right view of the UISearchTextField that `.searchable` puts in the navigation item.
    @ViewBuilder func searchFieldMic(text: Binding<String>, dictation: SearchDictation) -> some View {
        if SearchDictation.canListen {
            background(SearchFieldMic(text: text, dictation: dictation, phase: dictation.phase).accessibilityHidden(true))
                .modifier(DictationEnds(dictation: dictation))
        } else {
            self
        }
    }
}

/// What ends a dictation beside the person's own press, and the question when Settings refused it.
private struct DictationEnds: ViewModifier {
    let dictation: SearchDictation
    @State private var askSettings = false
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content
            .onChange(of: dictation.phase) { _, phase in askSettings = phase == .refused }
            .onDisappear { dictation.stop() }
            // A call or Siri taking the microphone, another input plugged in, or the app left: each has stopped the engine.
            .onReceive(Publishers.MergeMany([AVAudioSession.interruptionNotification, .AVAudioEngineConfigurationChange,
                                             UIApplication.didEnterBackgroundNotification]
                .map { NotificationCenter.default.publisher(for: $0) }).receive(on: DispatchQueue.main)) { _ in dictation.stop() }
            .alert("Allow Dictation", isPresented: $askSettings) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("To search by speaking, allow Microphone and Speech Recognition for Cutling in Settings.")
            }
    }
}

/// Puts the mic in the search field of the page it stands in.
private struct SearchFieldMic: UIViewControllerRepresentable {
    @Binding var text: String
    let dictation: SearchDictation
    /// Read by the caller's body, so a change of phase draws the mic again.
    let phase: SearchDictation.Phase

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.pressed = { dictation.toggle(from: text) { text = $0 } }
        controller.show(listening: phase == .listening, empty: text.isEmpty)
    }

    final class Controller: UIViewController {
        var pressed: () -> Void = {}
        private var listening = false, empty = true
        private lazy var mic: UIButton = {
            let button = UIButton(type: .system, primaryAction: UIAction { [weak self] _ in self?.pressed() })
            button.accessibilityIdentifier = "searchDictation"
            button.widthAnchor.constraint(equalToConstant: 40).isActive = true
            return button
        }()

        /// The search field of the page this stands in.
        private var field: UISearchTextField? {
            sequence(first: self as UIViewController, next: \.parent).lazy.compactMap(\.navigationItem.searchController).first?.searchBar.searchTextField
        }

        func show(listening: Bool, empty: Bool) {
            (self.listening, self.empty) = (listening, empty)
            place()
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            // The closed iPhone Duo shows the search as a button and makes its field when the button is pressed.
            NotificationCenter.default.addObserver(self, selector: #selector(began), name: UITextField.textDidBeginEditingNotification, object: nil)
        }

        @objc private func began(_ note: Notification) {
            if note.object as? UITextField === field { place() }
        }

        // The page has its field only once it is in the navigation stack.
        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            place()
        }

        private func place() {
            guard let field else { return }
            mic.setImage(UIImage(systemName: listening ? "mic.fill" : "mic"), for: .normal)
            mic.tintColor = listening ? nil : .secondaryLabel
            mic.accessibilityLabel = listening ? String(localized: "Stop Dictation") : String(localized: "Dictate")
            if listening { mic.imageView?.addSymbolEffect(.variableColor.iterative) } else { mic.imageView?.removeAllSymbolEffects() }
            if field.rightView !== mic { field.rightView = mic }
            // The clear button's place: the mic stands there while there is nothing to clear, and while it listens.
            field.rightViewMode = empty || listening ? .always : .never
        }
    }
}
#endif
