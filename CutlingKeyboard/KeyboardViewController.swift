//
//  KeyboardViewController.swift
//  CutlingKeyboard
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import UIKit
import SwiftUI
import Combine
import ImageIO
import UniformTypeIdentifiers
import os

#if DEBUG
@MainActor private var snapshotBundle: Bundle?
#else
@MainActor private let snapshotBundle: Bundle? = nil
#endif

// MARK: - Hex Color Extension

extension Color {
    init(hex: Int) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// Near-invisible fill used to guarantee hit-testing on otherwise transparent views.
    /// `.contentShape` alone is unreliable with `DragGesture` in some SwiftUI versions.
    static let keyHitTest = Color.white.opacity(0.001)
}

// MARK: - Adaptive Key Color

extension UIColor {
    /// Light: rgb(254,254,254)  Dark: rgb(59,59,59)
    static let keyBackground = UIColor { traits in
        traits.userInterfaceStyle == .dark
        ? UIColor(white: 145/255, alpha: 0.32)
        : UIColor(white: 1.05, alpha: 0.75)
    }
}

// MARK: - Reactive Keyboard State

/// Shared between UIKit (KeyboardViewController) and SwiftUI (KeyboardView).
/// The VC writes; the SwiftUI view observes.
final class KeyboardState: ObservableObject {
    @Published var returnKeyType: UIReturnKeyType = .default
    /// The space bar is held as a trackpad: every key shows its blank cap, as Apple's keyboard does.
    @Published var trackpad = false
    @Published var hasFullAccess: Bool = false
    @Published var needsInputModeSwitchKey: Bool = false
    @Published var keyboardType: UIKeyboardType = .default
    @Published var textContentType: UITextContentType?
    /// Letters/digits typed right before the cursor.
    @Published var wordBeforeCursor: String = ""
    /// The cutlings whose words fit the words before the cursor, best first (CutlingWords.swift).
    @Published var wordSuggested: [UUID] = []
    /// A cutling with fill-ins waiting at a blank.
    @Published var fill: FillSession?
    /// The Look in Copied Text key for this fill-in: absent, ready, or tapped and nothing found.
    @Published var look: LookKeyState = .hidden
    /// Values Look in Copied Text found, and values Fill a Cutling shared in the last 10 minutes.
    @Published var lookedValues: [FillInCandidate] = []
    @Published var sharedValues: [FillInSharedValues.Entry] = []
    /// The cutling whose text was just typed, for the Inserted mark on its key.
    @Published var applied: UUID?
    /// The free limit stopped a clip: the top row shows the hand-off to the app's unlock sheet until the
    /// keyboard hides or a cutling is typed.
    @Published var handOff = false
    /// An image cutling was tapped with Full Access off: the top row shows "Enable Full Access for Clipboard" until the
    /// keyboard hides, a cutling is typed or Full Access is turned on. Held in memory only.
    @Published var needsFullAccess = false
    /// Moves when the keyboard's measured heights change (KeyStyle.layoutHeight), so the view lays out again.
    @Published var layoutTick = 0
}

// MARK: - Keyboard Sound

/// The key click, through `UIDevice.current.playInputClick()` on the input view that adopts UIInputViewAudioFeedback
/// (AudioFeedbackInputView): the one route iOS gives a custom keyboard that obeys Settings > Sounds & Haptics > Keyboard
/// Feedback > Sound and the Ring/Silent switch, which no API lets a keyboard read. It has one sound, key_press_click, so
/// delete and space no longer play Apple's own lower clicks (system sounds 1155 and 1156, which AudioServicesPlaySystemSound
/// played whatever the switch said): silence when the person turned clicks off outweighs the two sounds.
enum KeyboardSound {
    case standard   // character and cutling keys
    case delete     // backspace
    case modifier   // space, return, globe

    func play() {
        UIDevice.current.playInputClick()
    }
}

// MARK: - Instant Press Modifier

/// Lights on touch-down, as Apple's keys do, and fires on lift; read from UIKit (KeyTouchSurface.swift), since a
/// SwiftUI DragGesture lights late on iOS 27. Cancels when the finger drags more than a threshold, when vertical
/// scrolling is detected, or when the system takes the touch.
struct InstantPress: ViewModifier {
    let cornerRadius: CGFloat
    let fill: Color?
    let sound: KeyboardSound
    let onPress: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isPressed = false

    private static let cancelThreshold: CGFloat = 40
    private static let scrollDetectionThreshold: CGFloat = 8
    private static let haptic = UIImpactFeedbackGenerator(style: .light)

    private var highlightColor: Color {
        if let fill { return fill }
        return colorScheme == .dark
            ? Color.white.opacity(0.3)
            : Color.black.opacity(0.25)
    }

    private func shouldCancelForScroll(_ offset: CGSize) -> Bool {
        // Cancel if vertical movement exceeds threshold (user is trying to scroll)
        abs(offset.height) > Self.scrollDetectionThreshold &&
        abs(offset.height) > abs(offset.width)
    }

    private func isInsideBounds(_ offset: CGSize) -> Bool {
        max(abs(offset.width), abs(offset.height)) < Self.cancelThreshold
    }

    /// One touch, one click: a key gives its haptic and sound on touch-down only, and a touch that turned into a scroll
    /// stays cancelled, where drifting back over the key pressed it again with a second click and fired on lift.
    @State private var clicked = false
    @State private var scrolled = false

    private func track(_ offset: CGSize, down: Bool = false) {
        if down { clicked = false; scrolled = false }
        // Cancel immediately if user is trying to scroll
        if scrolled || shouldCancelForScroll(offset) {
            scrolled = true
            isPressed = false
            return
        }
        let inside = isInsideBounds(offset)
        if inside && !isPressed && !clicked {
            clicked = true
            Self.haptic.impactOccurred()
            sound.play()
        }
        isPressed = inside
    }

    func body(content: Content) -> some View {
        content
            .background(Color.keyHitTest)
            .overlay(
                isPressed
                    ? RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(highlightColor)
                    : nil
            )
            .overlay(
                KeyTouchSurface(
                    onDown: { track(.zero, down: true) },
                    onMove: { track($0) },
                    onUp: { offset in
                        let shouldFire = isPressed && !scrolled && isInsideBounds(offset) && !shouldCancelForScroll(offset)
                        isPressed = false
                        if shouldFire { onPress() }
                    },
                    onCancel: { isPressed = false }
                )
            )
    }
}

extension View {
    func instantPress(
        cornerRadius: CGFloat = KeyStyle.cornerRadius,
        fill: Color? = nil,
        sound: KeyboardSound = .standard,
        action: @escaping () -> Void
    ) -> some View {
        modifier(InstantPress(cornerRadius: cornerRadius, fill: fill, sound: sound, onPress: action))
    }
}

/// The space bar: a tap types a space, and a hold turns the space key alone into a trackpad for the cursor (it stays
/// lit while held; sliding moves the cursor a character per 9 pt across and a line per 24 pt up or down, lifting ends
/// it), the rest of the keyboard left as it is. Lights on touch-down like every key; during a fill-in it only types.
struct SpaceTrackpad: ViewModifier {
    let enabled: Bool
    let onSpace: () -> Void
    let onMove: (_ characters: Int, _ lines: Int) -> Void
    /// The trackpad starts (true) and ends (false): the keyboard blanks its keys meanwhile.
    var onTrackpad: (Bool) -> Void = { _ in }

    @Environment(\.colorScheme) private var colorScheme
    @State private var isPressed = false
    @State private var isActive = false
    @State private var hold: Task<Void, Never>?
    /// The finger's offset from where it landed, where it was when the trackpad started, and the steps sent since.
    @State private var offset = CGSize.zero
    @State private var origin = CGSize.zero
    @State private var sent = (across: 0, lines: 0)

    /// Apple's keyboard, filmed on an iPhone at 60 fps (iOS 27): the space key darkens on touch-down and lets go of its
    /// grey 23 frames later, as the keys start going blank. At 500 ms Cutling's key stayed pressed-grey while Apple's had
    /// already blanked.
    private static let holdTime: Duration = .milliseconds(383)
    private static let cancelThreshold: CGFloat = 40
    /// Apple's keyboard, measured (TrackpadParityUITests, iOS 27.2, iPhone): the cursor moves one character for each
    /// whole 5 pt the finger slides across (3 pt: none, 5 and 8 pt: one, 12 pt: two, 40 pt: eight, 80 pt: sixteen) and
    /// one wrapped row for each whole 12 pt up or down (14 pt: one row, 26 pt: two), keeping its x. An extension can move
    /// the caret only by characters (`UITextDocumentProxy` has no floating cursor, iOS 27.2 SDK), so it lays the text out
    /// as the field does and steps by those amounts.
    static let stepAcross: CGFloat = 5
    static let stepDown: CGFloat = 12
    private static let press = UIImpactFeedbackGenerator(style: .light)
    private static let start = UIImpactFeedbackGenerator(style: .medium)

    private var highlight: Color { colorScheme == .dark ? Color.white.opacity(0.3) : Color.black.opacity(0.25) }

    private func down() {
        isPressed = true
        offset = .zero
        Self.press.impactOccurred()
        KeyboardSound.modifier.play()
        guard enabled else { return }
        hold = Task { @MainActor in
            try? await Task.sleep(for: Self.holdTime)
            guard !Task.isCancelled, isPressed, !isActive else { return }
            isActive = true
            origin = offset
            sent = (0, 0)
            Self.start.impactOccurred()
            onTrackpad(true)
        }
    }

    private func move(_ to: CGSize) {
        offset = to
        guard isActive else {
            if max(abs(to.width), abs(to.height)) >= Self.cancelThreshold { isPressed = false; hold?.cancel() }
            return
        }
        let across = Int((to.width - origin.width) / Self.stepAcross)
        let lines = Int((to.height - origin.height) / Self.stepDown)
        guard across != sent.across || lines != sent.lines else { return }
        onMove(across - sent.across, lines - sent.lines)
        sent = (across, lines)
    }

    private func end(typesSpace: Bool) {
        hold?.cancel()
        hold = nil
        if isActive {
            isActive = false
            onTrackpad(false)
        } else if typesSpace, isPressed {
            onSpace()
        }
        isPressed = false
    }

    func body(content: Content) -> some View {
        content
            .background(Color.keyHitTest)
            // Lit while pressed; once the trackpad starts the space key is a blank cap like every other key.
            .overlay(isPressed && !isActive ? RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous).fill(highlight) : nil)
            .overlay(
                KeyTouchSurface(
                    onDown: { down() },
                    onMove: { move($0) },
                    onUp: { move($0); end(typesSpace: max(abs($0.width), abs($0.height)) < Self.cancelThreshold) },
                    onCancel: { end(typesSpace: false) }
                )
            )
    }
}

/// A key's cap: its label over its fill, both turning to Apple's blank cap while the space bar is a trackpad. The
/// animation sits on the key itself, so it also plays in the grid's cells, which a `withAnimation` around the state
/// change never reached (UIHostingConfiguration takes the new value without the transaction).
struct KeyCap: ViewModifier {
    let blank: Bool
    var fill: AnyShapeStyle = AnyShapeStyle(KeyStyle.keyColor)

    func body(content: Content) -> some View {
        content
            .opacity(blank ? 0 : 1)
            .background {
                RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                    .fill(fill)
                    .opacity(blank ? KeyStyle.blankCapOpacity : 1)
            }
            .animation(KeyStyle.blankAnimation(blank), value: blank)
    }
}

extension View {
    func keyCap(blank: Bool, fill: AnyShapeStyle = AnyShapeStyle(KeyStyle.keyColor)) -> some View {
        modifier(KeyCap(blank: blank, fill: fill))
    }
}

/// The globe key as Apple's guide builds it: a UIKit control whose every touch goes to `handleInputModeList(from:with:)`,
/// so a tap moves to the next keyboard and a hold shows the keyboard list. It lights and clicks on touch-down like the
/// other modifier keys, and turns blank with them while the space bar is a trackpad.
struct GlobeKey: View {
    let width: CGFloat
    let height: CGFloat
    let blank: Bool
    let onTouch: (UIView, UIEvent) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isPressed = false
    private static let haptic = UIImpactFeedbackGenerator(style: .light)

    var body: some View {
        Image(systemName: "globe")
            .font(.system(size: 20, weight: .light))
            .frame(width: width, height: height)
            .keyCap(blank: blank)
            .overlay(isPressed ? RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                .fill(colorScheme == .dark ? Color.white.opacity(0.3) : Color.black.opacity(0.25)) : nil)
            .overlay(GlobeTouches(onTouch: onTouch, onPress: { down in
                if down, !isPressed { Self.haptic.impactOccurred(); KeyboardSound.modifier.play() }
                isPressed = down
            }))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Next keyboard", bundle: snapshotBundle))
            .accessibilityAddTraits(.isButton)
    }
}

/// A clear UIControl over the globe key that hands each touch event to the input view controller.
private struct GlobeTouches: UIViewRepresentable {
    let onTouch: (UIView, UIEvent) -> Void
    let onPress: (Bool) -> Void

    func makeUIView(context: Context) -> UIControl {
        let control = UIControl()
        control.backgroundColor = .clear
        control.addTarget(context.coordinator, action: #selector(Coordinator.touch(_:event:)), for: .allTouchEvents)
        return control
    }

    func updateUIView(_ control: UIControl, context: Context) { context.coordinator.parent = self }
    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject {
        var parent: GlobeTouches
        init(parent: GlobeTouches) { self.parent = parent }
        @objc func touch(_ sender: UIControl, event: UIEvent) {
            parent.onTouch(sender, event)
            if let phase = event.allTouches?.first?.phase {
                parent.onPress(phase == .began || phase == .moved || phase == .stationary)
            }
        }
    }
}

// MARK: - Keyboard Button Style

/// Shared button style for keyboard elements - matches InstantPress visual feedback
/// The Add key's press: lights on touch-down with the bottom row's overlay (black 25 % light, white 30 % dark, as the
/// space bar) and clicks as a modifier key; the menu then opens from the system.
struct AddKeyStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    private let haptic = UIImpactFeedbackGenerator(style: .light)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(
                RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.3) : Color.black.opacity(0.25))
                    .opacity(configuration.isPressed ? 1 : 0)
                    .transaction { $0.animation = nil }
            )
            .onChange(of: configuration.isPressed) {
                if configuration.isPressed {
                    haptic.impactOccurred()
                    KeyboardSound.modifier.play()
                }
            }
    }
}

struct KeyboardButtonStyle: ButtonStyle {
    let cornerRadius: CGFloat
    /// The click and tap on touch down, as Apple's keys give them; off for the cutling cards, which lie in a scroll view:
    /// a finger that lands on a card to scroll the grid pressed it and clicked, so a card clicks when its tap lands instead.
    var feedbackOnPress = true
    
    @Environment(\.colorScheme) private var colorScheme
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    
    private var highlightColor: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.18)
            : Color.black.opacity(0.12)
    }
    
    init(cornerRadius: CGFloat = KeyStyle.cornerRadius, feedbackOnPress: Bool = true) {
        self.cornerRadius = cornerRadius
        self.feedbackOnPress = feedbackOnPress
    }

    /// A key's click and tap, for a key that gives them when its tap lands.
    @MainActor static func feedback() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        KeyboardSound.standard.play()
    }
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(
                // On and off at once, as Apple's keys: the tap's own spring (showCopied) must not fade it out.
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(highlightColor)
                    .opacity(configuration.isPressed ? 1 : 0)
                    .transaction { $0.animation = nil }
            )
            .onChange(of: configuration.isPressed) {
                if configuration.isPressed, feedbackOnPress {
                    haptic.impactOccurred()
                    KeyboardSound.standard.play()
                }
            }
    }
}

// MARK: - Audio-Feedback-Enabled Input View

/// A UIInputView subclass that adopts UIInputViewAudioFeedback
/// so `UIDevice.current.playInputClick()` produces the standard
/// keyboard click sound (when the user has enabled it in Settings).
final class AudioFeedbackInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

// MARK: - Keyboard View Controller

/// Milliseconds since this process started, for the launch-timing log (subsystem com.matsuokengo.Cutling, category launch).
private func msSinceProcessStart() -> Int {
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    guard sysctl(&mib, 4, &info, &size, nil, 0) == 0 else { return -1 }
    let start = info.kp_proc.p_starttime
    var now = timeval()
    gettimeofday(&now, nil)
    return Int((now.tv_sec - start.tv_sec) * 1000 + Int(now.tv_usec - start.tv_usec) / 1000)
}
private let launchLog = Logger(subsystem: "com.matsuokengo.Cutling", category: "launch")
/// How long the keyboard's own work takes for a card tap, a trackpad step and a suggestion refresh, at debug level (kept
/// only while something streams it, as scripts/keyboard-speed.sh does), so its speed with a full store can be read.
private let speedLog = Logger(subsystem: "com.matsuokengo.Cutling", category: "speed")
@MainActor private func timed<T>(_ what: StaticString, _ work: () -> T) -> T {
    let start = DispatchTime.now().uptimeNanoseconds
    let result = work()
    let micros = (DispatchTime.now().uptimeNanoseconds - start) / 1000
    speedLog.debug("\(what, privacy: .public) \(micros, privacy: .public) us")
    return result
}

/// Logs each step of the keyboard's start once, so a cold switch can be timed step by step from the launch log.
@MainActor
private enum LaunchMarks {
    private static var seen = Set<String>()
    static func once(_ step: String) {
        guard seen.insert(step).inserted else { return }
        launchLog.log("\(step, privacy: .public) at \(msSinceProcessStart()) ms")
    }
}

/// The display link's target: holds the controller weakly and ends the link when the controller is gone.
@MainActor private final class FrameTarget: NSObject {
    private weak var controller: KeyboardViewController?
    init(_ controller: KeyboardViewController) { self.controller = controller }
    @objc func tick(_ link: CADisplayLink) {
        guard let controller else { link.invalidate(); return }
        controller.frameTick()
    }
}

/// The keyboard controller as the keys' closures hold it: weakly, so the closures (kept alive by the hosting controller the
/// controller itself holds) make no cycle. Every call does nothing once the controller is gone.
@MainActor private final class ControllerRef {
    private weak var controller: KeyboardViewController?
    init(_ controller: KeyboardViewController) { self.controller = controller }

    var proxy: UITextDocumentProxy? { controller?.textDocumentProxy }
    func insertText(_ text: String) {
        controller?.textDocumentProxy.insertText(text)
        controller?.refreshWordBeforeCursor()
    }
    func refreshWordBeforeCursor() { controller?.refreshWordBeforeCursor() }
    func moveCursor(characters: Int, lines: Int) { timed("step") { controller?.moveCursor(characters: characters, lines: lines) } }
    func use(_ cutling: Cutling, replacingCount: Int, smartSpacing: Bool) {
        timed("tap") { controller?.use(cutling, replacingCount: replacingCount, smartSpacing: smartSpacing) }
    }
    func fillPick(_ value: String) { controller?.fillPick(value) }
    func fillPaste() { controller?.fillPaste() }
    func fillLook() { controller?.fillLook() }
    func fillNext() { controller?.fillNext() }
    func fillTypeOnOwnKeyboard() { controller?.fillTypeOnOwnKeyboard() }
    func fillCancel() { controller?.fillCancel() }
    func advanceToNextInputMode() { controller?.advanceToNextInputMode() }
    /// Apple's globe-key handler: a tap moves to the next keyboard, a hold shows the list of keyboards.
    func inputModeList(from view: UIView, with event: UIEvent) { controller?.handleInputModeList(from: view, with: event) }
}

class KeyboardViewController: UIInputViewController {

    private var hostingController: UIHostingController<KeyboardView>?
    private let keyboardState = KeyboardState()
    
    // CRITICAL: Reuse the shared store instance to avoid duplicate loading
    private let store: CutlingStore = {
        launchLog.log("store load starts at \(msSinceProcessStart()) ms")
        let store = CutlingStore.shared
        launchLog.log("store loaded at \(msSinceProcessStart()) ms")
        return store
    }()

    override func loadView() {
        launchLog.log("loadView at \(msSinceProcessStart()) ms")
        #if DEBUG
        if let snapshotLang = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.string(forKey: "snapshotLanguage") {
            let langCode = snapshotLang.components(separatedBy: "-").first ?? snapshotLang
            if let path = Bundle.main.path(forResource: snapshotLang, ofType: "lproj")
                        ?? Bundle.main.path(forResource: langCode, ofType: "lproj") {
                snapshotBundle = Bundle(path: path)
            }
        }
        #endif

        // Replace the default inputView with our audio-feedback-enabled subclass
        let audioView = AudioFeedbackInputView(
            frame: .zero,
            inputViewStyle: .keyboard
        )
        audioView.allowsSelfSizing = true
        inputView = audioView
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        LaunchMarks.once("viewWillAppear")
        defer { LaunchMarks.once("viewWillAppear done") }
        // Told before iOS shows the keyboard, so the app knows the frame change that follows is Cutling's (posted again on
        // appearing, for a notice missed while the app was not listening).
        postKeyboardNotice(SystemKeyboardHeight.cutlingShownNotice)
        // iOS keeps a keyboard suspended between uses, and a suspended keyboard misses the change notice: what the app or a
        // test saved meanwhile is read here, only when the file changed.
        store.reloadIfChangedOnDisk()
        CutlingWordsLive.shared.rebuildIfChangedOnDisk()
        // Apple's key heights follow the phone's size (KeyStyle.phoneScreenHeight).
        let screen = view.window?.windowScene?.screen.bounds ?? UIScreen.main.bounds
        KeyStyle.phoneScreenHeight = max(screen.width, screen.height)
        loadMeasuredHeights(for: screen.size)
        // Suggest by Keywords may have been switched off (or on) in the app while the keyboard slept: the row is ranked
        // again, since the text alone did not change.
        refreshWordSuggestions(textDocumentProxy.documentContextBeforeInput ?? "", force: true)
        followFieldAppearance()

        // Sync full-access state to shared UserDefaults AND observable state
        let fullAccess = hasFullAccess
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(fullAccess, forKey: "hasFullAccess")
        // Without Full Access the write above is dropped, so the app is told instead (KeyboardStatus.listenForLostFullAccess).
        if !fullAccess {
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                CFNotificationName("com.matsuokengo.Cutling.keyboardWithoutFullAccess" as CFString), nil, nil, true)
        }
        keyboardState.hasFullAccess = fullAccess
        if fullAccess { keyboardState.needsFullAccess = false }
        // The last answer, not a read of the system's: needsInputModeSwitchKey asks UIKit for the field's state, which a keyboard
        // shown again soon after it hid can still hold freed (the crash in `readField`'s note, seen here on a restart after the
        // Full Access switch). It belongs to the device; viewDidAppear reads it and saves it in the keyboard's own defaults (the shared ones take no write without Full Access).
        // Before any answer is saved (the first show after install), the device's usual one: iPad draws no globe of its own.
        keyboardState.needsInputModeSwitchKey = UserDefaults.standard.object(forKey: "needsInputModeSwitchKey") as? Bool
            ?? (UIDevice.current.userInterfaceIdiom == .pad)
        cacheTextReplacements()
        // Back from typing a blank on the person's own keyboard: the session is picked up here, its typed value read from
        // the field in viewDidAppear. Only a session that left for that keyboard (it has an anchor) is picked up: a saved one
        // that never did showed its old panel in another field after the keyboard restarted (KeyboardJourneyUITests, iPad).
        // A session iOS cut short by restarting the keyboard (on iOS 17, around Look in Copied Text's read of the pasteboard)
        // is picked up by the same rule as a hide: back in its field, or an empty field within moments.
        if keyboardState.fill == nil, let session = FillSession.load(),
           session.anchor != nil
            || session.survivesHide(into: textDocumentProxy.documentIdentifier, before: textDocumentProxy.documentContextBeforeInput,
                                    hiddenFor: session.savedAt.map { Date().timeIntervalSince($0) } ?? .infinity) {
            keyboardState.fill = session
            announceFillIn()
        }
        // The same keyboard process shown in another field or app: a session left open there goes, with its saved copy.
        if let session = keyboardState.fill,
           !session.survivesHide(into: textDocumentProxy.documentIdentifier, before: textDocumentProxy.documentContextBeforeInput,
                                 hiddenFor: hiddenAt.map { Date().timeIntervalSince($0) } ?? 0) {
            keyboardState.fill = nil
            announceFillIn()
            FillSession.save(nil)
        }
        installKeyboardView()
        updateHeight()
    }

    /// What the keyboard reads from the field as it appears. Read in viewDidAppear, never viewWillAppear: when the keyboard
    /// shows again soon after it hid (Open Cutling, then back to the app), UIKit can still hold the freed state of the
    /// last field, and a trait read there crashed in `-[_UITextDocumentInterface _controllerState]`
    /// (KeyboardJourneyUITests on iOS 27.2; the same race is reported in Apple forum threads 804509 and 808049 and fixed
    /// this way in Cranpose PR 2585). textDidChange keeps these current while the keyboard is up.
    private func readField() {
        keyboardState.returnKeyType = textDocumentProxy.returnKeyType ?? .default
        keyboardState.keyboardType = textDocumentProxy.keyboardType ?? .default
        let contentType: UITextContentType? = textDocumentProxy.textContentType
        keyboardState.textContentType = contentType
        refreshWordBeforeCursor()
        pickUpTypedValue()
    }

    // The keyboard is built and sized as the controller loads, not when it is about to appear: a cold
    // launch then shows it at full height from its first frame instead of at height 0 snapping up.
    override func viewDidLoad() {
        super.viewDidLoad()
        launchLog.log("viewDidLoad at \(msSinceProcessStart()) ms")
        installKeyboardView()
        watchWords()
        watchHeights()
        heightConstraint = view.heightAnchor.constraint(equalToConstant: currentHeight)
        // Below required, so the system's own height constraint wins for a moment when it must.
        heightConstraint?.priority = UILayoutPriority(999)
        heightConstraint?.isActive = true
        // A display link holds its target: this one holds a stand-in that holds the controller weakly, so a keyboard switched away
        // before its third frame is not kept (and drawn for) for ever.
        frameLink = CADisplayLink(target: FrameTarget(self), selector: #selector(FrameTarget.tick(_:)))
        frameLink?.add(to: .main, forMode: .common)
        launchLog.log("viewDidLoad done at \(msSinceProcessStart()) ms")
    }

    /// Times the keyboard's first frames on screen for the launch log, then stops.
    private var frameLink: CADisplayLink?
    /// The block observer of memory warnings: NotificationCenter holds it until it is removed, so it goes with the controller.
    nonisolated(unsafe) private var memoryWarningObserver: NSObjectProtocol?

    deinit {
        if let memoryWarningObserver { NotificationCenter.default.removeObserver(memoryWarningObserver) }
        // The heights observer holds the controller unretained: removed before it goes.
        CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(), Unmanaged.passUnretained(self).toOpaque())
    }
    private var framesInWindow = 0
    fileprivate func frameTick() {
        guard view.window != nil else { return }
        framesInWindow += 1
        LaunchMarks.once("frame \(framesInWindow) in a window")
        if framesInWindow >= 3 {
            frameLink?.invalidate()
            frameLink = nil
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Told as the switch away begins, before the next keyboard's frame reaches the app.
        postKeyboardNotice(SystemKeyboardHeight.cutlingHiddenNotice)
        fillInAnnounced = false
    }

    private func postKeyboardNotice(_ name: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName(name as CFString), nil, nil, true)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        frameLink?.invalidate()
        frameLink = nil
        // The clip stays in Pending/ (the bar's link may have just opened the app); only the bar goes.
        keyboardState.handOff = false
        keyboardState.needsFullAccess = false
        // A space bar held as the keyboard went away never sees its touch end; the next show starts with its keys drawn.
        keyboardState.trackpad = false
        hiddenAt = Date()
    }

    /// Debug: whether the host app handed the keyboard a conversation context (iOS 18.4, for Smart Reply), as booleans and counts only.
    private func logConversationContext(_ place: String) {
        #if DEBUG
        if #available(iOS 18.4, *) {
            let context = textDocumentProxy.conversationContext.flatMap { $0 }
            let participants = context.map { $0.participantNameByIdentifier.count } ?? 0
            let entries = context.map { $0.entries.count } ?? 0
            let recipients = context.map { $0.responsePrimaryRecipientIdentifiers.count } ?? 0
            Logger(subsystem: "com.matsuokengo.Cutling.fillin", category: "context").notice("\(place): conversationContext nil=\(context == nil) participants=\(participants) entries=\(entries) recipients=\(recipients)")
        } else {
            Logger(subsystem: "com.matsuokengo.Cutling.fillin", category: "context").notice("\(place): iOS older than 18.4, no conversationContext")
        }
        #endif
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        launchLog.log("viewDidAppear at \(msSinceProcessStart()) ms, height \(self.view.bounds.height)")
        // iOS's own height constraint on the keyboard (the default it sizes every custom keyboard to: docs/research/keyboard-height.md),
        // beside Cutling's, with the screen it is on, so a run shows what iOS gives each device.
        let heights = (view.constraints + (view.superview?.constraints ?? []))
            .filter { ($0.firstItem as? UIView) === view && $0.firstAttribute == .height }
            .map { "\($0 === heightConstraint ? "cutling" : "system") \($0.constant)@\(Int($0.priority.rawValue))" }
        let screen = (view.window?.windowScene?.screen ?? UIScreen.main).bounds.size
        launchLog.log("height constraints \(heights.joined(separator: ", "), privacy: .public) on \(Int(screen.width))x\(Int(screen.height))")
        logGeometry("appeared")
        measureHeights(on: view.window?.windowScene?.screen ?? UIScreen.main)
        postKeyboardNotice(SystemKeyboardHeight.cutlingShownNotice)
        let needsSwitchKey = needsInputModeSwitchKey
        keyboardState.needsInputModeSwitchKey = needsSwitchKey
        UserDefaults.standard.set(needsSwitchKey, forKey: "needsInputModeSwitchKey")
        readField()
        // The first tap of a keyboard process built the blank parser's patterns and the date formatters (82 ms with 5,000
        // cutlings, later taps 3 ms, scripts/keyboard-speed.sh): built here, off the main thread, before a card is touched.
        if !warmedUp, let sample = store.cutlings.first(where: { $0.kind == .text }) {
            warmedUp = true
            DispatchQueue.global(qos: .userInitiated).async { _ = sample.placeholders; _ = sample.filled(.now()) }
        }
        deliverTouchesAtOnce()
        logConversationContext("viewDidAppear")
    }

    /// The keyboard window's system gesture gates (_UISystemGestureGate, _UIHomeAffordanceGate) hold a touch's start
    /// and end until they rule out a system swipe: filmed on the iOS 27.2 simulator (ASG159), a cutling key at the
    /// screen's edge lit about 120 ms after touch-down and delete once stayed lit and repeating 0.5 s after the finger
    /// left. Apple's keys answer at once; letting the gates watch without holding the touch does the same (touches
    /// then reach the keys within 20 ms), as azooKey's keyboard does for the start (MIT, github.com/azooKey/azooKey,
    /// Keyboard/Display/KeyboardViewController.swift, viewDidAppear). A touch a gate then claims arrives cancelled,
    /// which InstantPress and BackspaceRepeat clear (KeyTouchSurface.swift).
    private func deliverTouchesAtOnce() {
        view.window?.gestureRecognizers?.forEach {
            $0.delaysTouchesBegan = false
            $0.delaysTouchesEnded = false
        }
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        LaunchMarks.once("first layout")
        updateHeight()
    }

    private var heightConstraint: NSLayoutConstraint?
    /// The keys' own height, kept while iOS holds the input view shorter (see installKeyboardView).
    private var hostHeightConstraint: NSLayoutConstraint?

    /// The height for the current size class and orientation; before the host's traits arrive,
    /// read from the device and the screen.
    private var currentHeight: CGFloat {
        let traits = view.traitCollection
        let idiom = traits.userInterfaceIdiom == .unspecified ? UIDevice.current.userInterfaceIdiom : traits.userInterfaceIdiom
        // The screen the keyboard is on: on an iPhone Duo UIScreen.main stays on the cover screen while the keyboard
        // can be on the inner one (Divvun's keyboard, github.com/divvun/giellakbd-ios PR #290, Apache-2.0). Before the
        // view is in a window there is no other screen to read.
        let screen = (view.window?.windowScene?.screen ?? UIScreen.main).bounds.size
        // An iPhone in landscape reports the regular width class on wide phones, but its keyboard is a phone's: phone keys
        // and rows, as Apple's keyboard keeps them (iPad metrics stood the keyboard 328 pt tall in iPhone landscape).
        let regular: Bool = Self.usesPadMetrics(idiom: idiom, horizontal: traits.horizontalSizeClass, screen: screen)
        let landscape: Bool = traits.verticalSizeClass == .unspecified
            ? screen.width > screen.height
            : traits.verticalSizeClass == .compact
        return KeyStyle.keyboardHeight(for: regular ? .regular : .compact, isLandscape: landscape)
    }

    /// Whether the keyboard lays out with the iPad's keys and rows: an iPad, or a wide screen standing upright (the iPhone
    /// Duo's inner screen); never an iPhone on its side.
    static func usesPadMetrics(idiom: UIUserInterfaceIdiom, horizontal: UIUserInterfaceSizeClass, screen: CGSize) -> Bool {
        if idiom == .pad { return true }
        if screen.width > screen.height { return false }
        return horizontal == .regular
    }

    /// The SwiftUI keys read the width class from their environment: on an iPhone on its side they are given the compact
    /// class, so every key and card takes the phone's size there too.
    private func applyWidthClass() {
        guard let hc = hostingController else { return }
        let idiom = traitCollection.userInterfaceIdiom == .unspecified ? UIDevice.current.userInterfaceIdiom : traitCollection.userInterfaceIdiom
        let screen = (view.window?.windowScene?.screen ?? UIScreen.main).bounds.size
        if idiom == .phone, screen.width > screen.height, traitCollection.horizontalSizeClass == .regular {
            hc.traitOverrides.horizontalSizeClass = .compact
        } else if hc.traitOverrides.contains(UITraitHorizontalSizeClass.self) {
            hc.traitOverrides.remove(UITraitHorizontalSizeClass.self)
        }
    }

    private func updateHeight() {
        let height = currentHeight
        if let constraint = heightConstraint, constraint.constant != height { constraint.constant = height }
        if let constraint = hostHeightConstraint, constraint.constant != height { constraint.constant = height }
    }

    /// This screen's records from the app (Apple's keyboard frame and the screen's bottom inset), and iOS's default height
    /// from the keyboard's own defaults (they take a write without Full Access).
    private func loadMeasuredHeights(for size: CGSize) {
        let key = SystemKeyboardHeight.key(for: size)
        KeyStyle.appleKeyboardFrame = SystemKeyboardHeight.recorded(SystemKeyboardHeight.appleKey, for: size)
        KeyStyle.screenBottomInset = SystemKeyboardHeight.recorded(SystemKeyboardHeight.insetKey, for: size)
        KeyStyle.frameAroundView = SystemKeyboardHeight.recorded(SystemKeyboardHeight.aroundKey, for: size)
        KeyStyle.systemDefaultHeight = UserDefaults.standard.object(forKey: "systemDefault-\(key)") as? CGFloat
        keyboardState.layoutTick &+= 1
        updateHeight()
    }

    /// The app posts when it records a new height (SystemKeyboardHeight.changedNotice): a keyboard on the screen stands at
    /// it at once instead of on its next showing.
    private func watchHeights() {
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), observer, { _, observer, _, _, _ in
            guard let observer else { return }
            let me = Unmanaged<KeyboardViewController>.fromOpaque(observer).takeUnretainedValue()
            DispatchQueue.main.async {
                guard let screen = me.view.window?.windowScene?.screen else { return }
                me.loadMeasuredHeights(for: screen.bounds.size)
                launchLog.log("heights changed: now \(KeyStyle.layoutHeight ?? -1)")
            }
        }, SystemKeyboardHeight.changedNotice as CFString, nil, .deliverImmediately)
    }

    /// What the keyboard can read of its own place, at debug level: the traits that pick its layout, the screen and window
    /// it is in and the insets there (docs/research/keyboard-height.md, landscape).
    private func logGeometry(_ place: String) {
        func size(_ rect: CGRect) -> String { "\(rect.width)x\(rect.height)" }
        let traits = view.traitCollection
        let window = view.window
        let screen = size((window?.windowScene?.screen ?? UIScreen.main).bounds)
        let facts = "horizontal \(traits.horizontalSizeClass.rawValue) vertical \(traits.verticalSizeClass.rawValue) idiom \(traits.userInterfaceIdiom.rawValue) device idiom \(UIDevice.current.userInterfaceIdiom.rawValue) screen \(screen) window \(size(window?.bounds ?? .zero)) view \(size(view.frame)) superview \(size(view.superview?.frame ?? .zero)) view insets \(view.safeAreaInsets.bottom) window insets \(window?.safeAreaInsets.bottom ?? -1) current \(currentHeight)"
        launchLog.log("traits \(place, privacy: .public): \(facts, privacy: .public)")
    }

    /// Once the keyboard is on the screen: iOS's own height constraint the first time, before it takes Cutling's; and the
    /// app's records read again a moment later, in case the app has just recorded Apple's keyboard.
    private func measureHeights(on screen: UIScreen) {
        let key = SystemKeyboardHeight.key(for: screen.bounds.size)
        if KeyStyle.systemDefaultHeight == nil,
           let system = (view.constraints + (view.superview?.constraints ?? []))
            .first(where: { ($0.firstItem as? UIView) === view && $0.firstAttribute == .height && $0 !== heightConstraint }),
           system.constant > 100, system.constant != heightConstraint?.constant {
            KeyStyle.systemDefaultHeight = system.constant
            UserDefaults.standard.set(system.constant, forKey: "systemDefault-\(key)")
        }
        launchLog.log("measured: view \(self.view.bounds.height), Apple's frame \(KeyStyle.appleKeyboardFrame ?? -1), inset \(KeyStyle.screenBottomInset ?? -1), around \(KeyStyle.frameAroundView ?? -1), iOS default \(KeyStyle.systemDefaultHeight ?? -1)")
        let size = screen.bounds.size
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            guard let self, self.view.window != nil else { return }
            let before = KeyStyle.layoutHeight
            self.logGeometry("after 0.8 s")
            self.loadMeasuredHeights(for: size)
            if KeyStyle.layoutHeight != before { launchLog.log("height now \(KeyStyle.layoutHeight ?? -1)") }
        }
    }

    private func installKeyboardView() {
        // Only create the hosting controller once
        if hostingController == nil {
            // The keys' closures live in the hosting controller this controller holds, so they hold it only weakly: a strong
            // reference made a cycle, and every keyboard the system showed again stayed in memory (about 5 MB each: filmed on the
            // iPad simulator, the footprint rose 45 to 88 MB over ten switches away from Cutling and back). Weak, not unowned: a
            // backspace that repeats can outlive the controller by a tick, and then does nothing.
            let inputVC = ControllerRef(self)

            // Type-safe hosting controller — no AnyView overhead
            let keyboardView = KeyboardView(
                store: store,
                state: keyboardState,
                onInsertText: { inputVC.insertText($0) },
                onMoveCursor: { inputVC.moveCursor(characters: $0, lines: $1) },
                onUseCutling: { inputVC.use($0, replacingCount: $1, smartSpacing: $2) },
                onFillPick: { inputVC.fillPick($0) },
                onFillPaste: { inputVC.fillPaste() },
                onFillLook: { inputVC.fillLook() },
                onFillNext: { inputVC.fillNext() },
                onFillTypeOnOwnKeyboard: { inputVC.fillTypeOnOwnKeyboard() },
                onFillCancel: { inputVC.fillCancel() },
                onCopyImage: { data in
                    // Set the raw image bytes directly without decoding to UIImage.
                    // UIImage(data:) decompresses to a bitmap that can be 10-30x the
                    // file size, OOM-ing the keyboard extension on large images.
                    let uti: String
                    if let source = CGImageSourceCreateWithData(data as CFData, nil),
                       let type = CGImageSourceGetType(source) {
                        uti = type as String
                    } else {
                        uti = UTType.png.identifier
                    }
                    UIPasteboard.general.setData(data, forPasteboardType: uti)
                },
                onBackspace: {
                    guard let proxy = inputVC.proxy else { return false }
                    // Sent to an empty field too, as Apple's keyboard sends it: Mail's To field and Cutling's keyword field
                    // select and remove a token on Delete with nothing typed. Only text before the cursor keeps the key
                    // repeating: at the field's start, with text after the cursor, a hold clicked and buzzed for 2 s on
                    // nothing. A field that hides its context (nil) is judged by whether it has any text.
                    let hadText = proxy.documentContextBeforeInput.map { !$0.isEmpty } ?? proxy.hasText
                    proxy.deleteBackward()
                    inputVC.refreshWordBeforeCursor()
                    return hadText
                },
                onDeleteWord: { wordCount in
                    guard let proxy = inputVC.proxy, proxy.hasText else { return false }

                    func isWordChar(_ ch: Character) -> Bool {
                        ch.isLetter || ch.isNumber || ch == "_"
                    }

                    var didDelete = false
                    for _ in 0..<wordCount {
                        guard let before = proxy.documentContextBeforeInput, !before.isEmpty else { break }

                        var count = 0
                        let chars = Array(before)
                        var i = chars.count - 1

                        while i >= 0 && !isWordChar(chars[i]) {
                            count += 1
                            i -= 1
                        }

                        while i >= 0 && isWordChar(chars[i]) {
                            count += 1
                            i -= 1
                        }

                        if count == 0 { count = 1 }
                        for _ in 0..<count {
                            proxy.deleteBackward()
                        }
                        didDelete = true
                    }
                    inputVC.refreshWordBeforeCursor()
                    return didDelete
                },
                onSwitchKeyboard: { view, event in inputVC.inputModeList(from: view, with: event) }
            )

            let hc = UIHostingController(rootView: keyboardView)
            hc.view.translatesAutoresizingMaskIntoConstraints = false
            hc.view.backgroundColor = .clear
            hc.safeAreaRegions = []

            addChild(hc)
            view.addSubview(hc.view)
            hc.didMove(toParent: self)
            #if DEBUG
            // A store capture gives the keyboard its language's strings (snapshotLanguage) while the extension keeps the
            // simulator's English layout; an Arabic or Hebrew capture must read right to left, as it does for that buyer.
            if let lang = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.string(forKey: "snapshotLanguage"),
               Locale.Language(identifier: lang).characterDirection == .rightToLeft {
                setOverrideTraitCollection(UITraitCollection(layoutDirection: .rightToLeft), forChild: hc)
            }
            #endif

            // The keys keep their own height and sit on the bottom edge; only their top yields. On a cold switch iOS
            // holds the input view at its default 245 pt before taking Cutling's height, and a view stretched to
            // the input view's bounds laid the keys out at 245 pt and then moved every one of them as it grew. Pinned
            // to the bottom, the keys stand where they end from the first frame and the growing view uncovers the
            // bar above them, as Divvun's keyboard does (github.com/divvun/giellakbd-ios, Apache-2.0,
            // Keyboard/Controllers/KeyboardViewController.swift, setupKeyboardContainer and initHeightConstraint).
            let hostHeight = hc.view.heightAnchor.constraint(equalToConstant: currentHeight)
            hostHeight.priority = UILayoutPriority(999)
            let hostTop = hc.view.topAnchor.constraint(equalTo: view.topAnchor)
            hostTop.priority = .defaultHigh
            NSLayoutConstraint.activate([
                hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                hostTop,
                hostHeight,
            ])
            hostHeightConstraint = hostHeight

            hostingController = hc
            applyWidthClass()
            registerForTraitChanges([UITraitVerticalSizeClass.self, UITraitHorizontalSizeClass.self]) { (self: Self, _: UITraitCollection) in
                self.applyWidthClass()
            }
            
            // Listen for memory warnings and clear image cache
            memoryWarningObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.didReceiveMemoryWarningNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                print("⚠️ Memory warning received - clearing thumbnail cache")
                Task { @MainActor in
                    self?.store.clearThumbnailCache()
                }
            }
        }
    }
    
    // Called every time the text input context changes — new text field,
    // keyboard type change, return key type change, etc.
    override func textDidChange(_ textInput: UITextInput?) {
        logConversationContext("textDidChange")
        super.textDidChange(textInput)
        followFieldAppearance()
        let newReturnType = textDocumentProxy.returnKeyType ?? .default
        if keyboardState.returnKeyType != newReturnType {
            keyboardState.returnKeyType = newReturnType
        }
        let newKeyboardType = textDocumentProxy.keyboardType ?? .default
        if keyboardState.keyboardType != newKeyboardType {
            keyboardState.keyboardType = newKeyboardType
        }
        let newContentType: UITextContentType? = textDocumentProxy.textContentType
        if keyboardState.textContentType != newContentType {
            keyboardState.textContentType = newContentType
        }
        refreshWordBeforeCursor()
    }

    // MARK: - Completion

    fileprivate func refreshWordBeforeCursor() {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let word = Self.trailingWord(in: before)
        if keyboardState.wordBeforeCursor != word {
            keyboardState.wordBeforeCursor = word
        }
        refreshWordSuggestions(before)
    }

    /// The words before the cursor, last read: the ranking runs again only when they change or the index does.
    private var rankedContext: String?
    private var wordsWatch: AnyCancellable?

    /// At most one row of cutlings whose words fit what is being written. The word being typed counts only once it is finished,
    /// so the row does not jump on every letter.
    private func refreshWordSuggestions(_ before: String, force: Bool = false) {
        let finished = before.last.map { !($0.isLetter || $0.isNumber) } ?? true
        let context = CutlingWords.lastWords(of: finished ? before : String(before.dropLast(Self.trailingWord(in: before).count)))
        guard force || context != rankedContext else { return }
        rankedContext = context
        let ranked = timed("suggest") { CutlingWordsLive.shared.rank(context, limit: Self.wordSuggestionLimit) }
        if keyboardState.wordSuggested != ranked { keyboardState.wordSuggested = ranked }
    }

    static let wordSuggestionLimit = 2

    private func watchWords() {
        wordsWatch = CutlingWordsLive.shared.$index.dropFirst().sink { [weak self] _ in
            guard let self else { return }
            DispatchQueue.main.async { [weak self] in self?.refreshWordSuggestions(self?.textDocumentProxy.documentContextBeforeInput ?? "", force: true) }
        }
    }

    static func trailingWord(in context: String) -> String {
        String(context.reversed().prefix { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }.reversed())
    }

    /// Types a cutling, optionally replacing the typed word and spacing it from the text before.
    /// Stamps and the clipboard are filled in; a cutling with blanks asks for them first (FillInPanel.swift).
    fileprivate func use(_ cutling: Cutling, replacingCount: Int, smartSpacing: Bool) {
        let proxy = textDocumentProxy
        // The words typed before it, less a name being completed, are what this cutling answers next time. Learned after
        // the text goes in and off the main thread: the coordinated write of words.json held the tap's text back.
        if cutling.kind == .text, let before = proxy.documentContextBeforeInput {
            let context = String(before.dropLast(replacingCount)), id = cutling.id, lists = store.listsDirectory
            DispatchQueue.global(qos: .utility).async { CutlingWords.learn(context, for: id, in: lists) }
        }
        for _ in 0..<replacingCount { proxy.deleteBackward() }
        guard let template = cutling.placeholders else {
            // filled(_:) types the text as written, less Cutling's invisible fill-in markers when fill-ins are off.
            insert(cutling.filled(.now()).cutling.plainValue, smartSpacing: smartSpacing, charactersAfterCursor: nil)
            markApplied(cutling.id)
            return
        }
        fillCancel()
        let clipboard = template.usesClipboard && hasFullAccess ? UIPasteboard.general.string : nil
        // Without Full Access the {clipboard} blank types nothing: the top row says why, as it does for a picture card,
        // from now until the next cutling or the keyboard hides (markApplied keeps it for this cutling).
        clipboardHintFor = template.usesClipboard && !hasFullAccess ? cutling.id : nil
        if clipboardHintFor != nil { keyboardState.needsFullAccess = true }
        // The keyboard can't run a shortcut (App Review 4.4.1, and iOS has no API for it): a Shortcut result types its
        // latest value while it is fresh, and is asked for like any blank once it is old or missing.
        var session = FillSession(cutlingID: cutling.id, chunks: [], fields: [], smartSpacing: smartSpacing,
                                  source: cutling.plainValue, clipboard: clipboard ?? "", auto: [])
        session.document = textDocumentProxy.documentIdentifier
        session.contextTail = (textDocumentProxy.documentContextBeforeInput ?? "").suffix(40).description
        session.refresh()
        guard !session.fields.isEmpty else {
            let rendered = Self.render(session.chunks, values: template.effectiveValues(session.values))
            insert(rendered.text, smartSpacing: smartSpacing, charactersAfterCursor: rendered.afterCursor)
            FillInCounters.advance(after: cutling)
            markApplied(cutling.id)
            return
        }
        // A word typed just before the cutling fills its first blank (a choice only takes one of its options).
        if replacingCount == 0, let first = session.fields.first, first.shortcut == nil,
           let typed = FillSession.wordTypedFirst(in: proxy.documentContextBeforeInput ?? "") {
            let option = first.options.count > 1 ? first.options.first { $0.localizedCaseInsensitiveCompare(typed.word) == .orderedSame } : typed.word
            if let option {
                session.values[first.key] = option
                session.typed = String((proxy.documentContextBeforeInput ?? "").suffix(typed.length))
                session.refresh()
            }
        }
        show(session)
        beginSuggesting(session)
    }

    /// What is on offer for this fill-in without reading anything the person copied: values Fill a Cutling shared in the last 10 minutes,
    /// and whether the Look in Copied Text key shows. Only `hasStrings` and `detectPatterns` look at the pasteboard here: neither exposes
    /// the text and neither shows iOS's paste notice; the text is read on the tap (`fillLook`).
    private func beginSuggesting(_ session: FillSession) {
        keyboardState.lookedValues = []
        keyboardState.look = .hidden
        keyboardState.sharedValues = FillInShared.read() ?? []
        // Values one press read from the screen fill their blanks when each has one sure value (iphone-context IC5): drawn filled,
        // typed only by the green key. An iPad screenshot can hold two apps, so there they are only offered.
        let fromScreen = keyboardState.sharedValues.filter { $0.picture == true }.map { FillInCandidate(kind: $0.kind, value: $0.value, quote: "", route: .picture) }
        if !fromScreen.isEmpty, UIDevice.current.userInterfaceIdiom == .phone, var current = keyboardState.fill, current.cutlingID == session.cutlingID {
            var suggested = current.suggested ?? []
            for (key, value) in FillInFinder.fill(current.fields, with: fromScreen, pictures: true) where (current.values[key] ?? "").isEmpty {
                current.values[key] = value
                suggested.insert(key)
            }
            current.suggested = suggested
            show(current)
        }
        let hasStrings = UIPasteboard.general.hasStrings
        #if DEBUG
        Logger(subsystem: "com.matsuokengo.Cutling.fillin", category: "look").notice("begin: fullAccess=\(self.hasFullAccess) blanksWithKind=\(session.fields.contains { $0.valueKind != nil }) hasStrings=\(hasStrings)")
        #endif
        guard hasFullAccess, session.fields.contains(where: { $0.valueKind != nil }), hasStrings else { return }
        Task { @MainActor in
            // detectPatterns can answer late or not at all in an extension: a second is waited, then the blanks alone decide.
            let matched: Set<UIPasteboard.DetectionPattern> = await withTaskGroup(of: Set<UIPasteboard.DetectionPattern>.self) { group in
                group.addTask {
                    await withCheckedContinuation { continuation in
                        UIPasteboard.general.detectPatterns(for: [.number]) { result in continuation.resume(returning: (try? result.get()) ?? []) }
                    }
                }
                group.addTask { try? await Task.sleep(for: .seconds(1)); return [] }
                let first = await group.next() ?? []
                group.cancelAll()
                return first
            }
            let wantsName = session.fields.contains { $0.valueKind == .name }
            #if DEBUG
            Logger(subsystem: "com.matsuokengo.Cutling.fillin", category: "look").notice("matched=\(matched.count) wantsName=\(wantsName) sameFill=\(self.keyboardState.fill?.cutlingID == session.cutlingID)")
            #endif
            if keyboardState.fill?.cutlingID == session.cutlingID, !matched.isEmpty || wantsName {
                keyboardState.look = .available
                if FillInShared.lookAuto { fillLook() }
            }
        }
    }

    /// Look in Copied Text: the one place the copied text is read, once, on the person's tap. Values found come first with a clipboard mark;
    /// the sure ones fill their blanks. Nothing found turns the key into Nothing Found in Copied Text for this fill-in. No setting changes.
    fileprivate func fillLook() {
        // `string` can come back empty where `strings` and the first item provider's text still answer (iOS 27.2 simulator): the text is read once, on the tap.
        let board = UIPasteboard.general
        guard var session = keyboardState.fill, let text = [board.string, board.strings?.first].compactMap({ $0 }).first(where: { !$0.isEmpty }) else {
            keyboardState.look = .nothing; return
        }
        Task { @MainActor in
            let found = await FillInFinder.find(in: text, route: .copied)
            guard keyboardState.fill?.cutlingID == session.cutlingID else { return }
            guard !found.isEmpty else { keyboardState.look = .nothing; return }
            keyboardState.lookedValues = found
            var suggested = session.suggested ?? []
            for (key, value) in FillInFinder.fill(session.fields, with: found) where (session.values[key] ?? "").isEmpty {
                session.values[key] = value
                suggested.insert(key)
            }
            session.suggested = suggested
            keyboardState.look = .hidden
            show(session)
        }
    }

    /// The cutling's text with these values, and how many characters follow `{cursor}`.
    static func render(_ chunks: [Placeholders.Chunk], values: [String: String]) -> (text: String, afterCursor: Int?) {
        FillInText.render(chunks, values: values)
    }

    /// Types finished text, spaced from the text before, and puts the cursor where `{cursor}` was.
    private func insert(_ text: String, smartSpacing: Bool, charactersAfterCursor: Int?) {
        let proxy = textDocumentProxy
        let before = proxy.documentContextBeforeInput ?? ""
        let spaced = smartSpacing ? Self.spaced(text, after: before, keyboardType: proxy.keyboardType ?? .default, contentType: proxy.textContentType) : text
        proxy.insertText(spaced)
        if let after = charactersAfterCursor, after > 0 {
            proxy.adjustTextPosition(byCharacterOffset: -after)
        }
        refreshWordBeforeCursor()
    }

    /// Whether the app was last told the fill-in screen is open (the Fill a Blank lesson's line follows it).
    private var fillInAnnounced = false

    private func announceFillIn() {
        let up = keyboardState.fill != nil
        guard up != fillInAnnounced else { return }
        fillInAnnounced = up
        postKeyboardNotice(up ? SystemKeyboardHeight.fillInShownNotice : SystemKeyboardHeight.fillInHiddenNotice)
    }

    private func show(_ session: FillSession?) {
        keyboardState.fill = session
        announceFillIn()
        FillSession.save(session)
        refreshWordBeforeCursor()
        if let field = session?.field, let session {
            UIAccessibility.post(notification: .announcement, argument: String(localized: "\(field.label), \(session.index + 1) of \(session.fields.count)", bundle: snapshotBundle ?? .main))
        }
    }

    /// The `adjustTextPosition(byCharacterOffset:)` offset that steps back over `text`.
    static func cursorLength(_ text: String) -> Int { FillInText.cursorLength(text) }

    /// A choice, a value used before or the clipboard fills the waiting blank, and the next one comes up.
    fileprivate func fillPick(_ value: String) {
        guard var session = keyboardState.fill, let field = session.field else { return }
        session.values[field.key] = value
        // The clock's dates are suggestions: used, not remembered. Anything else the person picked or typed is theirs.
        let isSuggestion = FillInValues.isSuggestion(value, for: field, looked: keyboardState.lookedValues, shared: keyboardState.sharedValues)
        var suggested = session.suggested ?? []
        if isSuggestion { suggested.insert(field.key) } else { suggested.remove(field.key) }
        session.suggested = suggested
        advance(session)
    }

    fileprivate func fillPaste() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else { return }
        // The whole value goes in, up to a cutling's own text limit; only remembering it as a recent value stops at
        // FillInMemory.maxValueLength. A pasted address block was cut at 200 characters mid-word.
        fillPick(String(text.prefix(CutlingStore.maxTextLength)))
    }

    /// The return key: the next blank, or on the last one the finished text.
    fileprivate func fillNext() {
        guard let session = keyboardState.fill, session.field != nil else { return }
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
            show(session)
        }
    }

    /// Takes out what the person typed for the blanks, then types the finished text.
    private func finish(_ session: FillSession) {
        let proxy = textDocumentProxy
        if !session.typed.isEmpty, (proxy.documentContextBeforeInput ?? "").hasSuffix(session.typed) {
            for _ in session.typed { proxy.deleteBackward() }
        }
        var values = session.values
        for field in session.fields where values[field.key] == nil { values[field.key] = field.options.first ?? "" }
        FillInMemory.remember(values.filter { !$0.value.isEmpty && !(session.suggested ?? []).contains($0.key) })
        let rendered = Self.render(session.chunks, values: values)
        show(nil)
        insert(rendered.text, smartSpacing: session.smartSpacing, charactersAfterCursor: rendered.afterCursor)
        let lists = store.listsDirectory
        DispatchQueue.global(qos: .utility).async { LessonMarks.write(LessonMarks.filled, in: lists) }
        if let cutling = store.cutlings.first(where: { $0.id == session.cutlingID }) { FillInCounters.advance(after: cutling) }
        markApplied(session.cutlingID)
    }

    /// Whether this process has built the parser and formatters a first tap needs (viewDidAppear).
    private var warmedUp = false

    /// The cutling whose {clipboard} blank typed nothing for want of Full Access, while its hint shows.
    private var clipboardHintFor: UUID?

    /// Shows the Inserted mark on the key whose text was just typed, for a moment.
    private func markApplied(_ id: UUID) {
        // The app reads this as Use a Cutling done, whichever app the person typed in.
        let lists = store.listsDirectory
        DispatchQueue.global(qos: .utility).async { LessonMarks.write(LessonMarks.tapped, in: lists) }
        keyboardState.applied = id
        keyboardState.handOff = false
        keyboardState.needsFullAccess = clipboardHintFor == id
        clipboardHintFor = nil
        // Each tap gets its full 1.2 s: a second tap on the same card restarts the mark rather than losing it to the
        // first tap's timer.
        appliedClear?.cancel()
        appliedClear = Task { @MainActor [keyboardState] in
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            if keyboardState.applied == id { keyboardState.applied = nil }
        }
    }
    private var appliedClear: Task<Void, Never>?

    /// The space bar's trackpad: moves the cursor `characters` across and `lines` up (negative) or down.
    fileprivate func moveCursor(characters: Int, lines: Int) {
        let proxy = textDocumentProxy
        // A keyboard is not told the field's width or font. Apple's own wraps the setup guide's field (body text, 17 pt)
        // at the keyboard's width less 104 pt: its first row ends at "lazy " on a 440 pt iPhone, iOS 27.2.
        let before = proxy.documentContextBeforeInput ?? ""
        let here = (before as NSString).length
        // The column up and down keep: kept while the caret is still where the last move left it.
        var goalX = trackpadGoal?.at == here ? trackpadGoal?.x : nil
        let offset = Self.cursorOffset(characters: characters, lines: lines, width: max(120, view.bounds.width - 104),
                                       font: .preferredFont(forTextStyle: .body),
                                       before: before, after: proxy.documentContextAfterInput ?? "", goalX: &goalX)
        trackpadGoal = goalX.map { (x: $0, at: here + offset) }
        guard offset != 0 else { return }
        proxy.adjustTextPosition(byCharacterOffset: offset)
        refreshWordBeforeCursor()
    }
    /// When the keyboard last went away, so a fill-in can tell a quick hide and show in one field from a move elsewhere.
    private var hiddenAt: Date?

    /// The x up and down keep across the rows a trackpad slide passes, and the caret position it belongs to.
    private var trackpadGoal: (x: CGFloat, at: Int)?

    /// The `adjustTextPosition(byCharacterOffset:)` offset (UTF-16) that moves the cursor `lines` rows up or down and
    /// `characters` across in the text the proxy shows around it, laid out with TextKit as the field wraps it (by words,
    /// at `width`, in `font`). Up and down keep the cursor's x, as Apple's does (from the end of "A second line to move
    /// into", two rows up lands after "dog and keeps running pa"); across, it stops at its row's start or end.
    /// `goalX` is the column up and down aim for: a row shorter than it stops the caret at its end, and the next row
    /// still aims for the column, as Apple's does (from the end of "A second line to move into", up past the short row
    /// "barn" lands after "dog and keeps running pa", not under "barn"); a move across shifts it.
    static func cursorOffset(characters: Int, lines: Int, width: CGFloat, font: UIFont, before: String, after: String,
                             goalX: inout CGFloat?) -> Int {
        let text = before + after
        let length = (text as NSString).length
        let start = (before as NSString).length
        guard length > 0 else { return 0 }
        let storage = NSTextStorage(string: text, attributes: [.font: font])
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)

        /// The row a caret at `index` sits on: its rect and the characters on it, without the newline or wrapping space
        /// that ends it, so the caret stays on the row.
        func row(_ index: Int) -> (rect: CGRect, range: NSRange) {
            if index >= length, text.last?.isNewline == true {
                let r = layout.extraLineFragmentRect
                return (r, NSRange(location: length, length: 0))
            }
            let glyph = layout.glyphIndexForCharacter(at: min(index, length - 1))
            var glyphs = NSRange()
            let rect = unsafe layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &glyphs)
            var chars = unsafe layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
            let ns = text as NSString
            if chars.length > 0, let last = Unicode.Scalar(ns.character(at: NSMaxRange(chars) - 1)),
               CharacterSet.whitespacesAndNewlines.contains(last), NSMaxRange(chars) < length || CharacterSet.newlines.contains(last) {
                chars.length -= 1
            }
            return (rect, chars)
        }
        func caretX(_ index: Int) -> CGFloat {
            let line = row(index)
            guard index < length, index < NSMaxRange(line.range) || line.range.length == 0 else {
                // At a row's end: just past its last glyph.
                guard line.range.length > 0 else { return line.rect.minX }
                let lastGlyph = layout.glyphIndexForCharacter(at: NSMaxRange(line.range) - 1)
                return layout.boundingRect(forGlyphRange: NSRange(location: lastGlyph, length: 1), in: container).maxX
            }
            return layout.location(forGlyphAt: layout.glyphIndexForCharacter(at: index)).x + line.rect.minX
        }

        var index = start
        if lines != 0 {
            let here = row(index)
            let x = goalX ?? caretX(index)
            goalX = x
            let y = here.rect.midY + CGFloat(lines) * here.rect.height
            let top = unsafe layout.lineFragmentRect(forGlyphAt: 0, effectiveRange: nil).midY
            let bottom = layout.extraLineFragmentRect.isEmpty
                ? unsafe layout.lineFragmentRect(forGlyphAt: max(0, layout.numberOfGlyphs - 1), effectiveRange: nil).midY
                : layout.extraLineFragmentRect.midY
            let target = CGPoint(x: x, y: min(max(y, top), bottom))
            let targetRow: (rect: CGRect, range: NSRange)
            if !layout.extraLineFragmentRect.isEmpty, target.y >= layout.extraLineFragmentRect.minY {
                targetRow = (layout.extraLineFragmentRect, NSRange(location: length, length: 0))
            } else {
                var fraction: CGFloat = 0
                let glyph = unsafe layout.glyphIndex(for: target, in: container, fractionOfDistanceThroughGlyph: &fraction)
                let char = layout.characterIndexForGlyph(at: glyph)
                targetRow = row(char)
                index = fraction > 0.5 ? char + 1 : char
            }
            if targetRow.range.length == 0 { index = targetRow.range.location }
            index = min(max(index, targetRow.range.location), NSMaxRange(targetRow.range))
        }
        if characters != 0 {
            let line = row(index)
            // The finger moves on screen: in a right-to-left paragraph (Arabic, Hebrew, Persian, Urdu) a slide right is a
            // step back through the text, as Apple's caret follows the finger.
            let wanted = index + (Self.isRightToLeft(paragraphOf: index, in: text) ? -characters : characters)
            index = min(max(wanted, line.range.location), NSMaxRange(line.range))
            // Across moves the column too, past the row's end when the row is short: sliding up and right from the end
            // of "A second line to move into" crosses the short row "barn" and still lands to the right, as Apple's.
            // Stopped at a row's edge, the column the slide was aiming for moves on from where it was, not from the edge.
            let step = ("n" as NSString).size(withAttributes: [.font: font]).width
            goalX = wanted == index ? caretX(index) : (goalX ?? caretX(index)) + CGFloat(characters) * step
        }
        index = min(max(index, 0), length)
        // Never split a composed character (emoji, accents): move to the nearest whole one.
        let ns = text as NSString
        if index > 0, index < length { index = ns.rangeOfComposedCharacterSequence(at: index).location }
        return index - start
    }

    /// A field that asks for a dark keyboard (`keyboardAppearance = .dark`, as a dark sheet's search field does) gets one
    /// in light mode, and a light one gets light, as Apple's keyboard follows the field; the default follows the system.
    func followFieldAppearance() {
        let style: UIUserInterfaceStyle
        switch textDocumentProxy.keyboardAppearance ?? .default {
        case .dark: style = .dark
        case .light: style = .light
        default: style = .unspecified
        }
        if inputView?.overrideUserInterfaceStyle != style { inputView?.overrideUserInterfaceStyle = style }
    }

    /// Whether the paragraph holding `index` reads right to left: its first strong letter is Hebrew, Arabic, Syriac,
    /// Thaana or N'Ko, as the Unicode bidi algorithm picks a paragraph's direction (rule P2).
    static func isRightToLeft(paragraphOf index: Int, in text: String) -> Bool {
        let ns = text as NSString
        let paragraph = ns.paragraphRange(for: NSRange(location: min(max(index, 0), max(ns.length - 1, 0)), length: 0))
        for scalar in ns.substring(with: paragraph).unicodeScalars where scalar.properties.isAlphabetic {
            switch scalar.value {
            case 0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF, 0x10800...0x10FFF, 0x1E800...0x1EFFF: return true
            default: return false
            }
        }
        return false
    }

    /// Type with Your Keyboard: remembers where the cursor was, then goes to the person's keyboard.
    fileprivate func fillTypeOnOwnKeyboard() {
        guard var session = keyboardState.fill else { return }
        session.anchor = String((textDocumentProxy.documentContextBeforeInput ?? "").suffix(40))
        FillSession.save(session)
        keyboardState.fill = session
        advanceToNextInputMode()
    }

    /// Back from the person's keyboard: what they typed since leaving fills the waiting blank.
    private func pickUpTypedValue() {
        guard var session = keyboardState.fill, let anchor = session.anchor, let field = session.field else { return }
        session.anchor = nil
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        if let typed = FillSession.typed(after: anchor, in: context), !typed.isEmpty {
            let value = typed.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty {
                session.values[field.key] = String(value.prefix(CutlingStore.maxTextLength))
                session.typed += typed
            }
        }
        show(session)
    }

    /// Leaves what the person typed and forgets the cutling.
    fileprivate func fillCancel() {
        show(nil)
    }

    /// Adds a space after a word, and drops a doubled one.
    static func spaced(_ value: String, after before: String, keyboardType: UIKeyboardType, contentType: UITextContentType?) -> String {
        // Spaces would break URLs, emails, usernames and codes.
        let spacelessTypes: [UIKeyboardType] = [.URL, .emailAddress, .webSearch, .numberPad, .decimalPad, .numbersAndPunctuation, .asciiCapableNumberPad]
        let spacelessContent: [UITextContentType] = [.URL, .emailAddress, .username, .oneTimeCode]
        if spacelessTypes.contains(keyboardType) { return value }
        if let contentType, spacelessContent.contains(contentType) { return value }
        guard let last = before.last, let first = value.first else { return value }
        if last == " " && first == " " { return String(value.dropFirst()) }
        if FillInText.spaceBetween(last, first) { return " " + value }
        return value
    }

    /// Caches the user's system text replacements for the app to import.
    private func cacheTextReplacements() {
        // UIKit calls this on a background XPC queue, not the main actor.
        requestSupplementaryLexicon { @Sendable lexicon in
            let pairs = lexicon.entries
                .filter { $0.userInput.caseInsensitiveCompare($0.documentText) != .orderedSame }
                .map { ["shortcut": $0.userInput, "phrase": $0.documentText] }
            UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(pairs, forKey: TextReplacementImport.defaultsKey)
        }
    }
}

// MARK: - Key Styling

enum KeyStyle {
    /// Fitted to Apple's keys on an iPhone 18 Pro Max (8.5 against a nominal 10's 11.0) and an iPad Air 13-inch
    /// (13.0 against 11.5): Apple's keys are squarer on iPhone and rounder on iPad. The idiom stands in for the size
    /// class, which this static default cannot read.
    @MainActor static var cornerRadius: CGFloat { UIDevice.current.userInterfaceIdiom == .pad ? 11.5 : 7.8 }

    /// Key edge to panel side: Apple's letter rows end 3.5 from the iPad's sides and 6.5 from the iPhone's.
    static func horizontalPadding(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular { return 3.5 }
        // iOS 27's keys stand 6.5 pt in, on the pixel grid (6.67 at 3x); iOS 17's 3.
        if #available(iOS 26, *) { return 6.5 }
        return 3
    }
    static let keyColor = Color(UIColor.keyBackground)

    /// Apple's blank caps while the space bar is a trackpad, filmed on iOS 27.2 at 60 fps: a key's fill falls to about
    /// 55 % over the keyboard (white 255 to 239,240,245 on 221,222,229) as its label goes, in 9 frames easing out on the
    /// way in and 8 frames easing in and out on the way back.
    static let blankCapOpacity: Double = 0.55
    static func blankAnimation(_ blank: Bool) -> Animation { blank ? .easeOut(duration: 0.15) : .easeInOut(duration: 0.135) }
    
    /// The phone's screen height in portrait, set by the keyboard when it shows: Apple's key heights and the room under
    /// the bottom row follow it (scripts/keyboard-geometry.py, iOS 27.2: 45 pt keys on the 956 pt tall phones, 43 on the
    /// 844 to 874 pt ones, 42 on the 667 pt iPhone SE; 43 on iOS 17 at 852).
    @MainActor static var phoneScreenHeight: CGFloat = 956

    static func keyHeight(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        // iPad uses regular size class in both orientations
        if sizeClass == .regular {
            return 61
        }
        // iPhone in landscape
        if isLandscape {
            return 32
        }
        return MainActor.assumeIsolated { phoneScreenHeight } >= 900 ? 45 : MainActor.assumeIsolated { phoneScreenHeight } >= 800 ? 43 : 42
    }

    /// Apple's bottom row on an iPhone in portrait, on the letter rows' pitch p = (row width + gap) / 10, measured on
    /// iOS 27.2 at 375, 390, 393, 402 and 440 pt wide to within a third of a point: the small keys take 1.25 p each (the
    /// iPhone SE's third, beside its globe, 1 p), the space bar runs to 7.5 p and return takes the rest. iOS 17 to 25
    /// draw the older keyboard, measured at 393 pt: its edges are kept as shares of the row. `width` is the row inside the
    /// side padding; the widths come back rounded to the screen's pixels.
    static func phoneBottomRow(width: CGFloat, smallKeys: Int, gap: CGFloat, scale: CGFloat) -> (small: [CGFloat], return: CGFloat) {
        func px(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let modern: Bool
        if #available(iOS 26, *) { modern = true } else { modern = false }
        if modern {
            let p = (width + gap) / 10
            let shares: [CGFloat] = smallKeys >= 3 ? [1.25, 1.25, 1] : Array(repeating: 1.25, count: smallKeys)
            // Every key ends at margin + (its share so far) x p - gap, rounded down to the pixel on the screen, and the next
            // starts a gap later (measured: the small keys end at 99.33 and the space bar at 296.67 on the 402 pt phones, the
            // space bar at 325.33 on the 440 pt and 287.67 on the 390 pt); return takes the rest. Widths rounded on their
            // own left the row 0.33 pt narrow, shifted left.
            let margin = px(6.5)
            // Down on 3x screens, to the nearest pixel on the 2x iPhone SE (its third small key ends at 129.5 where the
            // edge falls at 129.3).
            func edge(_ share: CGFloat) -> CGFloat { ((margin + share * p - gap) * scale).rounded(scale >= 3 ? .down : .toNearestOrAwayFromZero) / scale }
            var small: [CGFloat] = [], start = margin, share: CGFloat = 0
            for s in shares {
                share += s
                small.append(edge(share) - start)
                start = edge(share) + gap
            }
            let spaceEnd = edge(7.5)
            return (small, width - (spaceEnd - margin + gap))
        }
        // iOS 17, iPhone 15 (393 pt): small keys 3 to 95.67 together, space 100.33 to 292, return 298 to 390. Cutling's keys
        // stand a gap apart, so its small keys end a gap before Apple's space bar starts (94.33), where it starts too.
        let left = width * (91.33 / 387), returnWidth = width * (92 / 387)
        let each = (left - gap * CGFloat(max(0, smallKeys - 1))) / CGFloat(max(1, smallKeys))
        return (Array(repeating: px(each), count: smallKeys), px(returnWidth))
    }
    
    static func gridHeight(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        // iPad, and iPhone in landscape: their own grids (no class offset measured for them yet).
        if sizeClass == .regular { return 174 }
        if isLandscape { return 120 }
        let key = keyHeight(for: sizeClass, isLandscape: false), spacing = keySpacing(for: sizeClass)
        let row = rowSpacing(for: sizeClass, isLandscape: false)
        let rest = topPadding(for: sizeClass, isLandscape: false) + spacing + (key + spacing) + row + row + key
            + bottomPadding(for: sizeClass, isLandscape: false)
        // An iPhone in portrait: the cards take what is left of the height Apple's keyboard stands at on this phone, so
        // switching between Apple's keyboard and Cutling moves nothing above it.
        if let height = MainActor.assumeIsolated({ layoutHeight }) { return max(key, height - rest) }
        return max(key, 216 - rest)
    }

    /// Apple's keyboard frame on this screen and orientation, its tallest (its predictive row showing suggestions), and the
    /// bottom safe-area inset of the app's window there, as the app recorded them (SystemKeyboardHeight.swift;
    /// docs/research/keyboard-height.md); nil until it has.
    @MainActor static var appleKeyboardFrame: CGFloat?
    @MainActor static var screenBottomInset: CGFloat?
    /// The height iOS first gives the keyboard on this screen (its default for every custom keyboard), for a screen the app
    /// has not recorded Apple's keyboard on.
    @MainActor static var systemDefaultHeight: CGFloat?

    /// What the app read iOS putting around Cutling's view on this screen (SystemKeyboardHeight.aroundKey); nil until it has.
    @MainActor static var frameAroundView: CGFloat?

    /// The height the keyboard's view lays out in: its whole frame as tall as Apple's keyboard frame, else iOS's default.
    @MainActor static var layoutHeight: CGFloat? {
        if let apple = appleKeyboardFrame, let inset = screenBottomInset {
            return SystemKeyboardHeight.viewHeight(appleFrame: apple, inset: inset, around: frameAroundView)
        }
        return systemDefaultHeight
    }

    /// The gap between rows: Apple's iPhone rows stand 11 apart in portrait, its iPad rows 7 apart (the same as the
    /// gap across); landscape keeps the gap across.
    static func rowSpacing(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        if sizeClass == .regular || isLandscape { return keySpacing(for: sizeClass) }
        return 11
    }

    /// Under the bottom row, in the input view: iOS draws 20 more under it on the iPad (Apple's last key row ends 24
    /// above the panel's bottom) and the globe row on the iPhone.
    static func bottomPadding(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        if sizeClass == .regular { return 4 }
        if isLandscape { return 2 }
        // Apple's bottom row ends 82 pt above the screen's bottom on the 956 pt tall phones, where iOS keeps 75 under a custom
        // keyboard: 7. On the 844 to 874 pt ones it ends 71 above, lower than iOS lets a custom keyboard reach (76): none, the
        // nearest. iOS 17 at 852 ends it 78 above: 3. The iPhone SE draws no row under a custom keyboard: Apple's 4.
        let height = MainActor.assumeIsolated { phoneScreenHeight }
        if height < 800 { return 4 }
        if #available(iOS 26, *) { return height >= 900 ? 7 : 0 }
        return 3
    }
    
    /// The whole keyboard's height, as KeyboardView stacks it: top pad, the top row's place (the grid's own while the
    /// row has nothing to say), grid, bottom row, the row spacing between them and the padding under the bottom row.
    /// Known before SwiftUI lays anything out, so the input view has its height from its first frame on a cold launch.
    static func keyboardHeight(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        let key = keyHeight(for: sizeClass, isLandscape: isLandscape)
        let spacing = keySpacing(for: sizeClass)
        let row = rowSpacing(for: sizeClass, isLandscape: isLandscape)
        return topPadding(for: sizeClass, isLandscape: isLandscape)
            + spacing + (key + spacing) + row + gridHeight(for: sizeClass, isLandscape: isLandscape) + row + key
            + bottomPadding(for: sizeClass, isLandscape: isLandscape)
    }

    /// Above everything, so the first row of cards stands a row gap (11) under the keyboard's top edge, as Apple's key rows
    /// stand apart: the grid's own inset left 5. iOS 26 draws a 17 pt grey strip above a custom keyboard in some apps (Settings,
    /// Safari) and not in others (Cutling's own fields, most third-party apps), outside the keyboard's window, where the
    /// keyboard cannot see or draw it; without this the cards touched the edge wherever iOS drew no strip.
    static func topPadding(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        sizeClass == .regular || isLandscape ? 0 : rowSpacing(for: sizeClass, isLandscape: isLandscape) - keySpacing(for: sizeClass) + 1
    }

    static func smallKeyWidth(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        // iPad uses regular size class in both orientations
        if sizeClass == .regular {
            return 93.5
        }
        // iPhone in landscape
        if isLandscape {
            return 64
        }
        // iPhone in portrait (default)
        return 52
    }
    
    /// The return key's width: Apple's last bottom key is 144.5 on the iPad and its return 102.33 on the iPhone.
    static func returnKeyWidth(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool) -> CGFloat {
        if sizeClass == .regular { return 144.5 }
        return isLandscape ? 92 : 102
    }

    static func keySpacing(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        // iPad uses larger spacing for better touch targets
        if sizeClass == .regular {
            return 7
        }
        // iPhone uses tighter spacing
        return 6
    }
    
    // MARK: - Card Sizing
    
    static func cardHeight(for sizeClass: UserInterfaceSizeClass?, isLandscape: Bool = false) -> CGFloat {
        // An iPhone in portrait, its keyboard as tall as Apple's: two whole rows and a 23 pt peek of the third in the grid
        // at rest (75 pt cards on the 956 pt tall phones, 70 on the 844 to 874 pt ones), the preview on two lines; iOS 17
        // by the same rule, from its own grid.
        if sizeClass != .regular, !isLandscape {
            let spacing = keySpacing(for: sizeClass)
            let rest = gridHeight(for: sizeClass, isLandscape: false)
                + 2 * (rowSpacing(for: sizeClass, isLandscape: false) - spacing)
                + keyHeight(for: sizeClass, isLandscape: false) + 3 * spacing
            return ((rest - spacing - 23) / 2 - spacing).rounded(.down)
        }
        // Three whole rows and part of the next at rest, so the grid shows it goes on: the iPad's 256 pt grid holds
        // 7 + 3 x 70 + 3 x 7 and 18 pt of a fourth row; the bottom fade lays over that peek. An iPhone in landscape keeps 56.
        if sizeClass == .regular {
            return 70
        }
        return 56
    }
    
    static func cardMinWidth(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 180  // Wider cards for iPad
        }
        return 140  // iPhone
    }
    
    // MARK: - Icon Sizing
    
    static func iconSize(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 16  // Larger icons for iPad
        }
        return 13  // iPhone
    }
    
    static func buttonIconSize(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 22  // Larger button icons for iPad
        }
        return 18  // iPhone
    }
    
    // MARK: - Text Sizing
    
    static func titleSize(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 17  // Larger titles for iPad
        }
        return 14  // iPhone
    }
    
    static func bodySize(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 15  // Larger body text for iPad
        }
        return 12  // iPhone
    }
    
    static func buttonTextSize(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 18  // Larger button text for iPad
        }
        return 16  // iPhone
    }
    
    static func cardPadding(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        if sizeClass == .regular {
            return 12  // More padding for iPad
        }
        return 10  // iPhone
    }
}

// MARK: - Return Key Descriptor

/// Maps UIReturnKeyType → SF Symbol + whether it's an "action" key
/// that should be visually emphasized (tinted background).
struct ReturnKeyInfo {
    let icon: String
    let isAction: Bool
    /// What VoiceOver says for the key, as Apple's keyboard says it ("return", "Send", "Search").
    var label: String = "return"

    static func from(_ type: UIReturnKeyType) -> ReturnKeyInfo {
        switch type {
        case .search:       return .init(icon: "magnifyingglass",   isAction: true, label: "Search")
        case .send:         return .init(icon: "arrow.up",          isAction: true, label: "Send")
        case .go:           return .init(icon: "arrow.right",       isAction: true, label: "Go")
        case .done:         return .init(icon: "checkmark",         isAction: true, label: "Done")
        case .next:         return .init(icon: "arrow.right",       isAction: true, label: "Next")
        case .join:         return .init(icon: "arrow.right",       isAction: true, label: "Join")
        case .route:        return .init(icon: "location",          isAction: true, label: "Route")
        case .continue:     return .init(icon: "arrow.right",       isAction: true, label: "Continue")
        case .emergencyCall: return .init(icon: "phone",             isAction: true, label: "Emergency Call")
        default:            return .init(icon: "return.left",       isAction: false)
        }
    }
}

// MARK: - Backspace Repeat Modifier

/// Replicates native iOS keyboard backspace behavior:
/// 1. Delete one character immediately on press
/// 2. After initial delay (~0.5s), delete character-by-character
/// 3. After 2 s of repeating, delete two words at a time
struct BackspaceRepeat: ViewModifier {
    let cornerRadius: CGFloat
    let onDelete: () -> Bool
    let onDeleteWord: (Int) -> Bool

    @Environment(\.colorScheme) private var colorScheme
    @State private var isPressed = false
    @State private var isHighlighted = false
    @State private var repeatTask: Task<Void, Never>?

    private static let haptic = UIImpactFeedbackGenerator(style: .light)

    // Apple's keyboard, filmed holding delete over 96 characters (iOS 27.2 simulator, ASG159): one character on
    // touch-down, the repeat 0.5 s later, a character every 100 ms for 2 s, then two words every 350 ms.
    private static let initialDelay: Duration = .milliseconds(500)
    private static let charRepeatInterval: Duration = .milliseconds(100)
    private static let wordPhaseThreshold: Duration = .milliseconds(2000)
    private static let wordRepeatInterval: Duration = .milliseconds(350)

    private static let cancelThreshold: CGFloat = 40
    private static let scrollDetectionThreshold: CGFloat = 8

    private var highlightColor: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.3)
            : Color.black.opacity(0.25)
    }

    private func track(_ offset: CGSize) {
        let shouldCancel =
            abs(offset.height) > Self.scrollDetectionThreshold &&
            abs(offset.height) > abs(offset.width)
        let inside = max(abs(offset.width), abs(offset.height)) < Self.cancelThreshold

        if shouldCancel || !inside {
            releaseBackspace()
            return
        }

        if !isPressed {
            isPressed = true
            isHighlighted = true
            Self.haptic.impactOccurred()
            KeyboardSound.delete.play()
            if onDelete() {
                startRepeat()
            }
        }
    }

    func body(content: Content) -> some View {
        content
            .background(Color.keyHitTest)
            .overlay(
                isHighlighted
                    ? RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(highlightColor)
                    : nil
            )
            // Read from UIKit, as InstantPress; a cancelled touch stops the repeat too.
            .overlay(
                KeyTouchSurface(
                    onDown: { track(.zero) },
                    onMove: { track($0) },
                    onUp: { _ in releaseBackspace() },
                    onCancel: { releaseBackspace() }
                )
            )
            // A keyboard taken away while delete is held would repeat for ever.
            .onDisappear { repeatTask?.cancel(); repeatTask = nil }
    }

    private func startRepeat() {
        repeatTask?.cancel()
        repeatTask = Task { @MainActor in
            // Phase 1: initial delay before repeating
            try? await Task.sleep(for: Self.initialDelay)
            guard !Task.isCancelled else { return }

            let startTime = ContinuousClock.now

            // Phase 2+3: character-by-character, then word-by-word
            while !Task.isCancelled {
                let elapsed = ContinuousClock.now - startTime
                let deleted: Bool
                if elapsed >= Self.wordPhaseThreshold {
                    deleted = onDeleteWord(2)
                    if deleted {
                        Self.haptic.impactOccurred(intensity: 0.75)
                        KeyboardSound.delete.play()
                    }
                    try? await Task.sleep(for: Self.wordRepeatInterval)
                } else {
                    deleted = onDelete()
                    if deleted {
                        Self.haptic.impactOccurred(intensity: 0.75)
                        KeyboardSound.delete.play()
                    }
                    try? await Task.sleep(for: Self.charRepeatInterval)
                }
                if !deleted {
                    isHighlighted = false
                    break
                }
            }
        }
    }

    private func releaseBackspace() {
        repeatTask?.cancel()
        repeatTask = nil
        isPressed = false
        isHighlighted = false
    }
}

extension View {
    func backspaceRepeat(
        cornerRadius: CGFloat = KeyStyle.cornerRadius,
        onDelete: @escaping () -> Bool,
        onDeleteWord: @escaping (Int) -> Bool
    ) -> some View {
        modifier(BackspaceRepeat(cornerRadius: cornerRadius, onDelete: onDelete, onDeleteWord: onDeleteWord))
    }
}

// MARK: - Keyboard Root View

struct KeyboardView: View {
    @ObservedObject var store: CutlingStore
    @ObservedObject var state: KeyboardState
    let onInsertText: (String) -> Void
    let onMoveCursor: (_ characters: Int, _ lines: Int) -> Void
    let onUseCutling: (Cutling, Int, Bool) -> Void
    let onFillPick: (String) -> Void
    let onFillPaste: () -> Void
    let onFillLook: () -> Void
    let onFillNext: () -> Void
    let onFillTypeOnOwnKeyboard: () -> Void
    let onFillCancel: () -> Void
    let onCopyImage: (Data) -> Void
    let onBackspace: () -> Bool
    let onDeleteWord: (Int) -> Bool
    @Environment(\.displayScale) private var displayScale
    /// The globe key's touches, handed to `handleInputModeList(from:with:)`.
    let onSwitchKeyboard: (UIView, UIEvent) -> Void

    @State private var copiedID: UUID? = nil
    @State private var existedID: UUID? = nil
    @State private var existedShows = 0
    @State private var newlyAddedID: UUID? = nil
    @State private var showAddedToast = false
    /// How many times each toast was shown, so only the newest showing hides it.
    @State private var toastShows: [String: Int] = [:]
    /// "Added!", or how many free saves are left once the free limit is near.
    @State private var addedText = ""
    @State private var copiedStyledID: UUID? = nil
    @State private var showEmptyClipboardToast = false
    @State private var showLimitToast = false
    @State private var limitToastMessage = ""
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.colorScheme) private var barScheme
    
    private var isLandscape: Bool {
        verticalSizeClass == .compact
    }
    
    private var keyHeight: CGFloat {
        KeyStyle.keyHeight(for: horizontalSizeClass, isLandscape: isLandscape)
    }
    
    private var gridHeight: CGFloat {
        // Read so the grid lays out again when the measured heights change.
        _ = state.layoutTick
        return KeyStyle.gridHeight(for: horizontalSizeClass, isLandscape: isLandscape)
    }
    
    private var smallKeyWidth: CGFloat {
        KeyStyle.smallKeyWidth(for: horizontalSizeClass, isLandscape: isLandscape)
    }
    
    private var keySpacing: CGFloat {
        KeyStyle.keySpacing(for: horizontalSizeClass)
    }

    private var rowSpacing: CGFloat {
        KeyStyle.rowSpacing(for: horizontalSizeClass, isLandscape: isLandscape)
    }

    private var sidePadding: CGFloat {
        KeyStyle.horizontalPadding(for: horizontalSizeClass)
    }

    private var returnKeyWidth: CGFloat {
        KeyStyle.returnKeyWidth(for: horizontalSizeClass, isLandscape: isLandscape)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fillActive: Bool { state.fill?.field != nil }

    /// The top row is there only while it has something to say: a fill-in, the free-limit hand-off, or the Full Access
    /// line. With nothing to say it has no place and the grid stands in it, at rest and again as soon as the row's
    /// content leaves: a place kept open and empty until the keyboard hid cost a row of keys and cut the next one.
    private var topRowShown: Bool { fillActive || state.handOff || state.needsFullAccess }

    /// The grid's height: today's, or with the top row's place (its top pad, its slot and the gap under it) when the
    /// row is not shown, so the keyboard's height never changes.
    /// The grid's height with Apple's wider row gap (11 against the 6 between rows) given to the grid instead of left
    /// empty above and below it, so the grid shows as many whole keys as the gap's room allows.
    private var stackedGridHeight: CGFloat { gridHeight + 2 * (rowSpacing - keySpacing) }

    /// The cards end 4 pt above the grid's bottom, which with the stack's 6 made the gap to the bottom row 10; lifting the
    /// grid 1 pt (its frame taller by the same, so the bottom row stays) makes it Apple's 11 where the rows stand 11 apart.
    private var gridLift: CGFloat { rowSpacing > keySpacing ? 1 : 0 }

    private var shownGridHeight: CGFloat {
        topRowShown ? stackedGridHeight : stackedGridHeight + keyHeight + keySpacing * 3
    }

    private static let topRowSpring = Animation.spring(duration: 0.35, bounce: 0.2)

    var body: some View {
        let _ = LaunchMarks.once("first keyboard body")
        VStack(spacing: keySpacing) {
            if topRowShown {
                Group {
                    if let session = state.fill, session.field != nil {
                        FillInBar(session: session, keyHeight: keyHeight, bundle: snapshotBundle, onCancel: onFillCancel)
                    } else {
                        topRow
                    }
                }
                    .padding(.horizontal, sidePadding)
                    .frame(height: keyHeight + keySpacing)
                    .padding(.top, keySpacing)
                    .transition(.opacity)
            }

            Group {
                // The fill-in screen replaces the grid at once, as Apple's keyboard swaps layouts.
                if let session = state.fill, session.field != nil {
                    FillInKeys(session: session, canPaste: state.hasFullAccess, bundle: snapshotBundle, keyHeight: keyHeight, keySpacing: keySpacing, height: shownGridHeight,
                               look: state.look, looked: state.lookedValues, shared: state.sharedValues,
                               onYourKeyboard: onFillTypeOnOwnKeyboard, onPick: onFillPick, onPaste: onFillPaste, onLook: onFillLook)
                } else {
                    cutlingGrid
                }
            }
            .frame(height: shownGridHeight + gridLift)
            .padding(.top, -gridLift)
            // Under Reduce Motion the row fades and the grid takes its new place at once.
            .transaction(value: topRowShown) { if reduceMotion { $0.animation = nil } }

            bottomRow
                .padding(.horizontal, sidePadding)
                .frame(height: keyHeight)
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : Self.topRowSpring, value: topRowShown)
        .overlay(alignment: .top) { toasts }
        .accessibilityIdentifier("CutlingKeyboardView")
        .padding(.top, KeyStyle.topPadding(for: horizontalSizeClass, isLandscape: isLandscape))
        .padding(.bottom, KeyStyle.bottomPadding(for: horizontalSizeClass, isLandscape: isLandscape))
        .tint(Color(hex: 0x00be86))
        .background(Color.clear)
    }

    // MARK: - Top Row

    /// The hand-off, or the Full Access line with today's open-app arrow; empty while the row leaves.
    private var topRow: some View {
        HStack(spacing: keySpacing) {
            if state.handOff {
                handOffBar
            } else if state.needsFullAccess {
                Link(destination: URL(string: "cutling://settings")!) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: KeyStyle.iconSize(for: horizontalSizeClass), weight: .medium))
                            .foregroundStyle(.secondary)
                        Text("Enable Full Access for Clipboard", bundle: snapshotBundle)
                            .font(.system(size: KeyStyle.buttonTextSize(for: horizontalSizeClass) - 2))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: keyHeight)
                }
                .buttonStyle(.plain)
                .transition(AsymmetricTransition(insertion: .scale(0.85).combined(with: .opacity), removal: .opacity))
                .accessibilityIdentifier("keyboardFullAccessBar")

                Link(destination: URL(string: "cutling://open")!) {
                    Image(systemName: "arrow.up.forward.square")
                        .font(.system(size: KeyStyle.buttonIconSize(for: horizontalSizeClass), weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: keyHeight, height: keyHeight)
                        .background(Color.keyHitTest)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            } else {
                // A typed cutling cleared the row: it is fading out as the grid takes its place back.
                Color.clear.frame(maxWidth: .infinity)
            }
        }
        .animation(Self.topRowSpring, value: state.handOff)
        .animation(Self.topRowSpring, value: state.needsFullAccess)
    }

    /// The keyboard cannot buy: at the free limit the clip waits in Pending/ and this bar opens the app's unlock sheet.
    /// It stays until the keyboard hides or a cutling is typed; no timer takes it away.
    private var handOffBar: some View {
        Link(destination: URL(string: "cutling://unlock")!) {
            HStack(spacing: 6) {
                Text("\(Unlock.freeLimit) of \(Unlock.freeLimit) free · Unlock to save this", bundle: snapshotBundle)
                    // On the text, the bar's one element a test can read: a container's identifier was not exposed in the tree.
                    .accessibilityIdentifier("keyboardUnlockBar")
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.forward.square")
                    .font(.system(size: 22, weight: .medium))
            }
            .foregroundStyle(barScheme == .dark ? Color(hex: 0x00be86) : Color(hex: 0x00875F))
            .padding(.leading, 20)
            .padding(.trailing, 12)
            .frame(maxWidth: .infinity)
            .frame(height: keyHeight)
            .background(Color(hex: 0x00be86).opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(hex: 0x00be86), lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .transition(AsymmetricTransition(insertion: .scale(0.85).combined(with: .opacity), removal: .opacity))

    }

    // MARK: - Toasts

    /// The toasts float over the first row, where today's sat, as wide as their words; touches pass through them.
    private var toasts: some View {
        ZStack {
            if showAddedToast {
                toastOverlay(icon: "checkmark", text: addedText)
            }
            if showEmptyClipboardToast {
                toastOverlay(icon: "doc.on.clipboard", text: String(localized: "Clipboard Empty", bundle: snapshotBundle))
            }
            if showLimitToast {
                toastOverlay(icon: "exclamationmark.triangle", text: limitToastMessage)
            }
        }
        .padding(.top, keySpacing * 1.5)
        .padding(.horizontal, sidePadding)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: showAddedToast)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: showEmptyClipboardToast)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: showLimitToast)
        .allowsHitTesting(false)
    }

    private func toastOverlay(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
            Text(text)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 18)
        .frame(minWidth: 132)
        .frame(height: keyHeight)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.black.opacity(0.08), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.16), radius: 11, y: 6)
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.asymmetric(
            insertion: .scale(scale: 0.85).combined(with: .opacity),
            removal: .opacity
        ))
        .onAppear { AccessibilityNotification.Announcement(text).post() }
        .accessibilityIdentifier("keyboardToast")
    }

    // MARK: - Input Type Suggestion

    /// Text cutlings whose name starts with the word before the cursor.
    private func wordMatches(from liveCutlings: [Cutling]) -> [Cutling] {
        let word = state.wordBeforeCursor
        guard word.count >= 2 else { return [] }
        return liveCutlings.filter { cutling in
            cutling.kind == .text
                && cutling.name.range(of: word, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil
                && cutling.plainValue.caseInsensitiveCompare(word) != .orderedSame
        }
        .prefix(6)
        .map { $0 }
    }

    /// Cutlings whose inputTypeTriggers match the current text field context.
    private func suggestedCutlings(from liveCutlings: [Cutling]) -> [Cutling] {
        let activeKeys = InputTypeCategory.activeTriggerKeys(
            keyboardType: state.keyboardType,
            textContentType: state.textContentType
        )
        guard !activeKeys.isEmpty else { return [] }

        return liveCutlings.filter { cutling in
            guard let triggers = cutling.inputTypeTriggers, !triggers.isEmpty else { return false }
            return !Set(triggers).isDisjoint(with: activeKeys)
        }
    }

    // MARK: - Cutling Grid

    private var cutlingGrid: some View {
        let liveCutlings = store.cutlings.filter { !$0.isExpired }
        let matches = wordMatches(from: liveCutlings)
        let matchIDs = Set(matches.map(\.id))
        let byID = Dictionary(liveCutlings.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let about = state.wordSuggested.compactMap { byID[$0] }.filter { !matchIDs.contains($0.id) }
        let aboutIDs = matchIDs.union(about.map(\.id))
        let suggested = matches + about + suggestedCutlings(from: liveCutlings).filter { !aboutIDs.contains($0.id) }
        let suggestedIDs = Set(suggested.map(\.id))
        let remaining = Cutling.pinnedOrdered(liveCutlings.filter { !suggestedIDs.contains($0.id) })

        // Reused cells, not a lazy stack: a lazy stack keeps every key it has built, and the keyboard has 77 MB.
        return Group {
            if liveCutlings.isEmpty {
                Link(destination: URL(string: "cutling://open")!) {
                VStack(spacing: 8) {
                    Image(systemName: "rectangle.on.rectangle.slash")
                        .font(.system(size: 28))
                        .foregroundStyle(.secondary)
                    Text("No Cutlings Yet", bundle: snapshotBundle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text("Open Cutling to add snippets", bundle: snapshotBundle)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("keyboardEmptyOpen")
            } else {
                CutlingKeyGrid(
                    isBlank: state.trackpad,
                    blankAnimation: KeyStyle.blankAnimation(state.trackpad),
                    sections: [
                        CutlingKeySection(title: Text("Suggestions", bundle: snapshotBundle), cutlings: suggested, dividerAfter: true),
                        CutlingKeySection(cutlings: remaining)
                    ],
                    cardHeight: KeyStyle.cardHeight(for: horizontalSizeClass, isLandscape: isLandscape),
                    cardMinWidth: KeyStyle.cardMinWidth(for: horizontalSizeClass),
                    spacing: keySpacing,
                    horizontalPadding: sidePadding,
                    scrollTarget: existedID ?? newlyAddedID,
                    onSelect: { cutling in
                        guard !isBlockedByASCIIField(cutling) else { return }
                        KeyboardButtonStyle.feedback()
                        handleTap(cutling, replacesWord: matchIDs.contains(cutling.id))
                    }
                ) { cutling in
                    CutlingKeyView(
                        cutling: cutling,
                        isBlank: state.trackpad,
                        store: store,
                        isCopied: copiedID == cutling.id || state.applied == cutling.id,
                        isExisted: existedID == cutling.id,
                        isBlocked: isBlockedByASCIIField(cutling),
                        copiedStyled: copiedStyledID == cutling.id,
                        onCopyStyled: copyStyledAction(for: cutling),
                        onTap: { handleTap(cutling, replacesWord: matchIDs.contains(cutling.id)) }
                    )
                }
            }
        }
        .onChange(of: newlyAddedID) { _, newValue in
            // The grid scrolls to it on its next update; then it is spent.
            guard newValue != nil else { return }
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                newlyAddedID = nil
            }
        }
        .background(Color.keyHitTest)
    }

    // MARK: - Bottom Row

    private var bottomRow: some View {
        // During a fill-in the return key moves to the next blank (arrow), then inserts (checkmark).
        let info = state.fill.flatMap { $0.field == nil ? nil : ReturnKeyInfo(icon: $0.isLast ? "checkmark" : "arrow.right", isAction: true) }
            ?? ReturnKeyInfo.from(state.returnKeyType)

        return GeometryReader { geo in
            let widths = bottomRowWidths(for: geo.size.width)
            bottomRowKeys(info: info, small: widths.small, returnWidth: widths.return)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    /// The small keys' and the return key's widths. They are today's unless the space bar would fall under 76 pt
    /// (a 320 pt wide iPhone with Cutling's own globe), where the small keys go to 44 and return to 76.
    private func bottomRowWidths(for width: CGFloat) -> (small: [CGFloat], return: CGFloat) {
        let smallKeys = state.needsInputModeSwitchKey ? 3 : 2
        if horizontalSizeClass != .regular, !isLandscape {
            return KeyStyle.phoneBottomRow(width: width, smallKeys: smallKeys, gap: keySpacing, scale: displayScale)
        }
        let space = width - CGFloat(smallKeys) * smallKeyWidth - returnKeyWidth - keySpacing * CGFloat(smallKeys)
        return space < 76 ? (Array(repeating: 44, count: smallKeys), 76) : (Array(repeating: smallKeyWidth, count: smallKeys), returnKeyWidth)
    }

    /// The small keys in Apple's slots: delete in the first (Apple's 123), the globe where Apple's globe stands, then add.
    private func bottomRowKeys(info: ReturnKeyInfo, small: [CGFloat], returnWidth: CGFloat) -> some View {
        let globe = state.needsInputModeSwitchKey
        let deleteWidth = small.first ?? 44
        let globeWidth = globe && small.count > 1 ? small[1] : deleteWidth
        let addWidth = small.last ?? 44
        // iPad: the globe leads the row, as on Apple's iPad keyboard; iPhone SE: second, where Apple's stands.
        let globeFirst = horizontalSizeClass == .regular
        return HStack(spacing: keySpacing) {
            if globe, globeFirst {
                GlobeKey(width: globeWidth, height: keyHeight, blank: state.trackpad, onTouch: onSwitchKeyboard)
            }
            // Backspace
            Image(systemName: "delete.left")
                .font(.system(size: 20, weight: .light))
                .frame(width: deleteWidth, height: keyHeight)
                .keyCap(blank: state.trackpad)
                .backspaceRepeat(onDelete: onBackspace, onDeleteWord: onDeleteWord)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Delete", bundle: snapshotBundle))
                .accessibilityAddTraits(.isButton)

            if globe, !globeFirst {
                GlobeKey(width: globeWidth, height: keyHeight, blank: state.trackpad, onTouch: onSwitchKeyboard)
            }

            addKey(width: addWidth)

            // Space
            Text("")
                .font(.system(size: 17))
                .frame(maxWidth: .infinity, minHeight: keyHeight)
                .keyCap(blank: state.trackpad)
                .modifier(SpaceTrackpad(enabled: state.fill?.field == nil,
                                        onSpace: { onInsertText(" ") },
                                        onMove: onMoveCursor,
                                        onTrackpad: { on in state.trackpad = on }))
                // An empty Text is no accessibility element: VoiceOver reads the key as Apple's does.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Space", bundle: snapshotBundle))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("spaceKey")

            // Return — icon + action tint
            Image(systemName: info.icon)
                .font(.system(size: 18, weight: info.isAction ? .semibold : .light))
                .foregroundStyle(info.isAction ? .white : .primary)
                .frame(width: returnWidth, height: keyHeight)
                .keyCap(blank: state.trackpad,
                        fill: info.isAction && !state.trackpad ? AnyShapeStyle(Color(hex: 0x01be86)) : AnyShapeStyle(KeyStyle.keyColor))
                // VoiceOver reads the return key as a button, and during a fill-in as Next or Insert.
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(state.fill.flatMap { $0.field == nil ? nil : Text($0.isLast ? "Insert" : "Next", bundle: snapshotBundle) }
                                    ?? Text(LocalizedStringKey(info.label), bundle: snapshotBundle))
                .instantPress(sound: .modifier) {
                    if state.fill?.field != nil { onFillNext() } else { onInsertText("\n") }
                }
                .animation(.easeInOut(duration: 0.15), value: state.returnKeyType)
        }
    }

    /// Cutling's add symbol on a small key beside delete. A tap opens a menu and saves nothing: Add from Clipboard (or,
    /// with Full Access off, the way to turn it on) and Open Cutling. Dimmed during a fill-in.
    private func addKey(width: CGFloat) -> some View {
        Menu {
            if state.hasFullAccess {
                Button {
                    addFromClipboard()
                } label: {
                    Label { Text("Add from Clipboard", bundle: snapshotBundle) } icon: { Image(systemName: "doc.on.clipboard") }
                }
            } else {
                Link(destination: URL(string: "cutling://settings")!) {
                    Label { Text("Enable Full Access for Clipboard", bundle: snapshotBundle) } icon: { Image(systemName: "lock.fill") }
                }
            }
            Link(destination: URL(string: "cutling://open")!) {
                Label { Text("Open Cutling", bundle: snapshotBundle) } icon: { Image(systemName: "arrow.up.forward.square") }
            }
        } label: {
            Image("cutling.badge.plus")
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(.primary)
                .frame(width: width, height: keyHeight)
                .keyCap(blank: state.trackpad)
        }
        .menuStyle(.button)
        .buttonStyle(AddKeyStyle())
        .menuOrder(.fixed)
        .disabled(fillActive)
        .opacity(fillActive ? 0.4 : 1)
        .accessibilityLabel(Text("Add", bundle: snapshotBundle))
        .accessibilityIdentifier("addKey")
    }

    // MARK: - Actions

    /// ASCII-only fields can't take non-ASCII text.
    private func isBlockedByASCIIField(_ cutling: Cutling) -> Bool {
        guard cutling.kind == .text,
              state.keyboardType == .asciiCapable || state.keyboardType == .asciiCapableNumberPad
        else { return false }
        return !cutling.plainValue.allSatisfy(\.isASCII)
    }

    /// Keyboards can only type plain text, so a tap types every key's text and a Formatted
    /// key's long press copies the styled version for the user to paste.
    private func copyStyledAction(for cutling: Cutling) -> (() -> Void)? {
        guard cutling.kind == .text, cutling.textFormat == .rich,
              state.hasFullAccess, !CutlingPasteboard.alwaysPastesPlain
        else { return nil }
        return {
            CutlingPasteboard.copy(cutling.filled(.now(values: nil)).cutling)
            FillInCounters.advance(after: cutling)
            copiedStyledID = cutling.id
            showCopied(cutling.id)
            incrementPasteCount()
        }
    }

    private func handleTap(_ cutling: Cutling, replacesWord: Bool = false) {
        guard !isBlockedByASCIIField(cutling) else { return }
        switch cutling.kind {
        case .text:
            onUseCutling(cutling, replacesWord ? state.wordBeforeCursor.count : 0, cutling.textFormat != .code)
            copiedStyledID = nil
            incrementPasteCount()
        case .image:
            if !state.hasFullAccess {
                // Nothing is copied; the top row asks for Full Access until the keyboard hides or a cutling is typed.
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                state.needsFullAccess = true
                return
            }
            if let filename = cutling.imageFilename,
               let data = store.loadImageData(named: filename) {
                onCopyImage(data)
                showCopied(cutling.id)
                incrementPasteCount()
            }
        }
    }

    /// Tracks how many times the user has pasted from the keyboard, stored in the shared app group.
    private func incrementPasteCount() {
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        let current = defaults?.integer(forKey: "keyboardPasteCount") ?? 0
        defaults?.set(current + 1, forKey: "keyboardPasteCount")
    }

    private func showCopied(_ id: UUID) {
        withAnimation(.smooth(duration: 0.3)) {
            copiedID = id
        }
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if copiedID == id {
                withAnimation(.smooth(duration: 0.3)) {
                    copiedID = nil
                }
            }
        }
    }

    private func addFromClipboard() {
        // Check for image first - try to get raw data to preserve format (GIF, etc.)
        if let imageData = clipboardImageData() {
            addImageFromClipboard(imageData)
            return
        }

        // Otherwise check for text
        guard let rawText = UIPasteboard.general.string, !rawText.isEmpty else {
            flashToast($showEmptyClipboardToast, "emptyClipboard", warning: true)
            return
        }

        addTextFromClipboard(rawText)
    }

    private func clipboardImageData() -> Data? {
        if let data = UIPasteboard.general.data(forPasteboardType: UTType.gif.identifier) {
            return data
        }
        if let data = UIPasteboard.general.data(forPasteboardType: UTType.png.identifier) {
            return data
        }
        if let data = UIPasteboard.general.data(forPasteboardType: UTType.jpeg.identifier) {
            return data
        }
        // A photo copied from Photos can be offered as HEIC alone: its bytes are kept as they are (ImageIO and UIImage read
        // HEIC), since decoding it to a UIImage and re-encoding PNG costs a full-size bitmap in a 77 MB process.
        if let data = UIPasteboard.general.data(forPasteboardType: UTType.heic.identifier)
            ?? UIPasteboard.general.data(forPasteboardType: UTType.heif.identifier) {
            return data
        }
        // Fallback: convert UIImage to PNG or JPEG
        if let image = UIPasteboard.general.image {
            return image.pngData() ?? image.jpegData(compressionQuality: 1.0)
        }
        return nil
    }

    private func addImageFromClipboard(_ imageData: Data) {
        // Check for duplicate image first
        if let existing = store.findDuplicateImage(data: imageData) {
            showExisted(existing.id)
            return
        }

        let id = UUID()
        let imageName = String(localized: "Image: \(timestampString())", bundle: snapshotBundle)
        var cutling = Cutling(
            id: id,
            name: imageName,
            value: "",
            icon: "photo",
            kind: .image,
            imageFilename: nil
        )

        // Check image limit
        guard store.canAdd(.image).allowed else {
            showLimitReached(for: .image, waiting: cutling, imageData: imageData)
            return
        }

        cutling.imageFilename = store.saveImageData(imageData, for: id)
        store.add(cutling)
        if let added = store.cutlings.first(where: { $0.id == id }) {
            KeyboardSyncHelper.upload(added, imagesDirectory: store.imagesDirectory)
        }
        newlyAddedID = id

        flashAdded()
    }

    /// Debug: which way Add from Clipboard went (a UI test of the free limit saw no hand-off in some runs), as words and counts only.
    private func logClipboardBranch(_ branch: String) {
        #if DEBUG
        Logger(subsystem: "com.matsuokengo.Cutling.fillin", category: "clipboard")
            .notice("add from clipboard: \(branch), cutlings \(self.store.cutlings.count), needsUnlock \(self.store.needsUnlock), unlocked \(Unlock.isUnlocked)")
        #endif
    }

    private func addTextFromClipboard(_ rawText: String) {
        // Cut to what a cutling and the library's text room allow, and say so: a clip that lost its tail said "Added!",
        // and with the room used up it saved an empty cutling.
        let room = store.textLimit(excluding: nil)
        guard room > 0 else {
            limitToastMessage = String(localized: "Text storage full", bundle: snapshotBundle)
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { showLimitToast = true }
            Task {
                try? await Task.sleep(for: .seconds(2.0))
                withAnimation(.easeOut(duration: 0.25)) { showLimitToast = false }
            }
            return
        }
        let shortened = rawText.count > room
        let text = shortened ? String(rawText.prefix(room)) : rawText

        if let existing = store.findDuplicateText(value: text) {
            logClipboardBranch("existed")
            showExisted(existing.id)
            return
        }

        // Formatting comes from RTF only; HTML import needs WebKit.
        var value = text
        var format = TextFormat.suggested(for: text)
        if let markdown = CutlingPasteboard.formattedMarkdown(allowHTML: false),
           RichText.plainText(markdown).count <= store.textLimit(excluding: nil),
           markdown.count <= RichText.maxStoredLength {
            value = markdown
            format = .rich
        }

        let clipName = String(localized: "Clip: \(timestampString())", bundle: snapshotBundle)
        let cutling = Cutling(
            name: clipName,
            value: value,
            icon: "doc.on.clipboard",
            format: format == .plain ? nil : format
        )

        // Check text limit
        guard store.canAdd(.text).allowed else {
            logClipboardBranch("limit")
            showLimitReached(for: .text, waiting: cutling, imageData: nil)
            return
        }

        logClipboardBranch("added")
        store.add(cutling)
        // Named by the clock: Apple's model may give it a real name the next time the app is open (CutlingSense.swift).
        CutlingWords.change(in: store.listsDirectory) { $0[cutling.id, default: CutlingWordEntry()].autoNamed = true }
        if let added = store.cutlings.first(where: { $0.id == cutling.id }) {
            KeyboardSyncHelper.upload(added, imagesDirectory: store.imagesDirectory)
        }
        newlyAddedID = cutling.id

        flashAdded(shortened: shortened)
    }

    private func timestampString() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: Date())
    }

    /// Show a transient toast: animate in, hold, animate out.
    private func flashToast(_ binding: Binding<Bool>, _ key: String, hold: Duration = .seconds(1.5), warning: Bool = false) {
        if warning {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            binding.wrappedValue = true
        }
        // Shown again before it went: the newest showing decides when it goes, not the first one's timer.
        let show = (toastShows[key] ?? 0) + 1
        toastShows[key] = show
        Task {
            try? await Task.sleep(for: hold)
            guard toastShows[key] == show else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                binding.wrappedValue = false
            }
        }
    }

    /// The toast after a save: how many free saves are left for a free copy, plain "Added!" otherwise.
    private func flashAdded(shortened: Bool = false) {
        switch FreeLimit.saveNote(countedAfterSave: store.countedCount, limit: Unlock.freeLimit, unlocked: Unlock.isUnlocked) {
        case .plain where shortened: addedText = String(localized: "Added · shortened to fit", bundle: snapshotBundle)
        case .plain: addedText = String(localized: "Added!", bundle: snapshotBundle)
        case .oneLeft: addedText = String(localized: "Added · 1 free left", bundle: snapshotBundle)
        case .last: addedText = String(localized: "Added · \(Unlock.freeLimit) of \(Unlock.freeLimit) free", bundle: snapshotBundle)
        }
        flashToast($showAddedToast, "added")
    }

    private func showLimitReached(for kind: CutlingKind, waiting: Cutling, imageData: Data?) {
        if store.needsUnlock {
            // The free limit: keep the clip for the app's unlock sheet and turn the bar into the hand-off.
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            PendingCutlings.write([waiting], images: imageData.map { [waiting.id: $0] } ?? [:], savesOnUnlock: false)
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { state.handOff = true }
            return
        }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        switch kind {
        case .image:
            limitToastMessage = String(localized: "Image Limit: \(CutlingStore.maxImageCutlings)", bundle: snapshotBundle)
        case .text:
            limitToastMessage = String(localized: "Text Limit: \(CutlingStore.maxTextCutlings)", bundle: snapshotBundle)
        }

        withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            showLimitToast = true
        }
        Task {
            try? await Task.sleep(for: .seconds(2.0))
            withAnimation(.easeOut(duration: 0.25)) {
                showLimitToast = false
            }
        }
    }

    private func showExisted(_ id: UUID) {
        withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
            existedID = id
        }
        
        // Auto-reset the highlight after a delay, counted from the latest showing.
        existedShows += 1
        let show = existedShows
        Task {
            try? await Task.sleep(for: .seconds(1.0))
            if existedID == id, existedShows == show {
                withAnimation(.easeOut(duration: 0.5)) {
                    existedID = nil
                }
            }
        }
    }
}


// MARK: - Cutling Key

/// The Inserted mark's checkmark, drawn in as iOS 26 draws its own confirmations; earlier systems show it whole.
private struct AppliedCheckmark: View {
    @State private var drawn = false

    var body: some View {
        if #available(iOS 26.0, *) {
            Image(systemName: "checkmark")
                .symbolEffect(.drawOn, isActive: !drawn)
                .task { drawn = true }
        } else {
            Image(systemName: "checkmark")
        }
    }
}

struct CutlingKeyView: View {
    let cutling: Cutling
    /// The space bar is held as a trackpad: the card shows its blank plate, as Apple's keys show blank caps.
    var isBlank = false
    let store: CutlingStore
    let isCopied: Bool
    let isExisted: Bool
    var isBlocked: Bool = false
    var copiedStyled = false
    /// A Formatted key's long-press Copy; nil for every other key.
    var onCopyStyled: (() -> Void)? = nil
    let onTap: () -> Void
    
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// The Inserted or Copied mark as drawn; follows `isCopied` (see the onChange below).
    @State private var markShown = false
    /// The key's own words blurred under the mark; they leave before the mark comes and return after it has gone, so
    /// the two never show over each other.
    @State private var dimmed = false
    
    private var cardHeight: CGFloat {
        KeyStyle.cardHeight(for: horizontalSizeClass, isLandscape: verticalSizeClass == .compact)
    }

    @Environment(\.keyPressed) private var pressed
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // The tap, its click and its haptic come from the grid's own selection (CutlingKeyGrid.onSelect), which a scroll
        // cancels; VoiceOver activates the key through its action below.
        Group {
            Group {
                switch cutling.kind {
                case .text:  textContent
                case .image: imageContent
                }
            }
            // Under the Inserted mark the key's own words blur and dim: a blur animates smoothly both ways, where a
            // material laid over the key popped as it faded out (a material does not fade, filmed as a glitch).
            .blur(radius: dimmed ? 6 : 0)
            .opacity(dimmed ? 0.3 : 1)
            .frame(maxWidth: .infinity, minHeight: cardHeight, maxHeight: cardHeight, alignment: .topLeading)
            .keyCap(blank: isBlank)
            .contentShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous))
            .overlay {
                if isExisted {
                    RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                        .stroke(Color(hex: 0x01be86), lineWidth: 2)
                        .shadow(color: Color(hex: 0x01be86).opacity(0.6), radius: 2)
                        // The "Shine/Pulse" effect
                        .overlay(
                            RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                                .fill(Color(hex: 0x01be86).opacity(0.15))
                        )
                }
                // Inserted for typed text, Copied for an image or a styled copy (the owner asked the mark back, ASG210).
                // Apple's motion for a tap's confirmation: no overshoot (a tap has no momentum), the label blurs in and
                // out in place, and the checkmark draws itself (iOS 26 Draw On); the look is unchanged.
                if markShown {
                    Label {
                        Text(cutling.kind == .text && !copiedStyled ? "Inserted" : "Copied", bundle: snapshotBundle)
                    } icon: {
                        AppliedCheckmark()
                    }
                    .font(.subheadline.weight(.semibold))
                    .transition(.blurReplace)
                }
            }
            .scaleEffect(isExisted ? 1.025 : 1.0)
            .animation(.spring(duration: 0.4, bounce: 0.5), value: isExisted)
            // On and off at once, as Apple's keys, the colour KeyboardButtonStyle gave the card.
            .overlay(
                RoundedRectangle(cornerRadius: KeyStyle.cornerRadius, style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.18) : Color.black.opacity(0.12))
                    .opacity(pressed && !isBlocked ? 1 : 0)
                    .transaction { $0.animation = nil }
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { guard !isBlocked else { return }; KeyboardButtonStyle.feedback(); onTap() }
        .contextMenu {
            if let onCopyStyled {
                Button("Copy", systemImage: "doc.on.doc", action: onCopyStyled)
            }
        }
        .disabled(isBlocked)
        .opacity(isBlocked ? 0.4 : 1)
        // The grid redraws a key inside UIKit's no-animation update, where a change pops (filmed: the mark came and
        // went in one frame); the mark follows on the next turn of the run loop, in its own animation.
        .onChange(of: isCopied) { _, now in
            DispatchQueue.main.async {
                withAnimation(.smooth(duration: 0.2)) { if now { dimmed = true } else { markShown = false } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    guard isCopied == now else { return }
                    withAnimation(.smooth(duration: 0.25)) { if now { markShown = true } else { dimmed = false } }
                }
            }
        }
    }

    private var textContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: cutling.icon)
                    .font(.system(size: KeyStyle.iconSize(for: horizontalSizeClass)))
                    .foregroundStyle(cutling.tintColor)
                Text(cutling.shownName)
                    .font(.system(size: KeyStyle.titleSize(for: horizontalSizeClass), weight: .semibold))
                    .lineLimit(1)
                    .containingGlyphs()
                if cutling.isPinned {
                    Spacer(minLength: 0)
                    pinMark(.secondary)
                }
            }
            cutling.displayText(pillSize: KeyStyle.bodySize(for: horizontalSizeClass))
                .font(.system(size: KeyStyle.bodySize(for: horizontalSizeClass)))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .containingGlyphs()
                // A Formatted cutling's link is drawn, not followed: a tap anywhere on the key types it.
                .allowsHitTesting(false)
        }
        .padding(KeyStyle.cardPadding(for: horizontalSizeClass))
    }

    /// Pinned keys carry the system's pin symbol at the title's end, drawn in the key's own secondary tone.
    private func pinMark<S: ShapeStyle>(_ style: S) -> some View {
        Image(systemName: "pin.fill")
            .font(.system(size: KeyStyle.bodySize(for: horizontalSizeClass)))
            .foregroundStyle(style)
            .accessibilityLabel(Text("Pinned", bundle: snapshotBundle))
    }

    private var imageContent: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                if let filename = cutling.imageFilename,
                   let thumbnail = store.loadThumbnail(named: filename) {
                    // Use thumbnail instead of full-size image
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    Color.secondary.opacity(0.1)
                        .overlay {
                            Image(systemName: "photo")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                }

                Text(cutling.shownName)
                    .font(.system(size: KeyStyle.titleSize(for: horizontalSizeClass) - 2, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                    .padding(KeyStyle.cardPadding(for: horizontalSizeClass) - 2)
                    .frame(width: geo.size.width, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [.clear, .black.opacity(0.35)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .topTrailing) {
                if cutling.isPinned {
                    pinMark(.white)
                        .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                        .padding(KeyStyle.cardPadding(for: horizontalSizeClass) - 2)
                }
            }
        }
    }
}

extension View {
    /// An accessibility label only when there is one; otherwise the view keeps the label it derives.
    @ViewBuilder
    func accessibilityLabel(ifPresent label: Text?) -> some View {
        if let label { accessibilityLabel(label) } else { self }
    }
}
