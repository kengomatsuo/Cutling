//
//  SetupFlows.swift
//  Cutling
//
//  The setup guide the owner picked (direction A of docs/research/onboarding/directions.md), as redesigned in
//  docs/plans/release-2.0/keyboard-setup.md (REL-65, 67, 68): Welcome, Add the Keyboard (step 1 of 2, Settings in miniature),
//  Switch to Cutling (step 2 of 2, on the real keyboard), then the guide's own What You Can Do, Sync Across Devices and
//  You're All Set (SetupPages.swift).
//  Full Access stays optional, since a keyboard without it still reads the app's shared
//  container and types text (App Review 4.4.1; docs/research/onboarding/apple/notes.md rows 3-4).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI
import UIKit

// MARK: - Shared parts

enum SetupLinks {
    /// Whether Open Settings lands on Settings' first page, not Cutling's, so the line for the lost is shown from the start
    /// (keyboard-setup.md `rules.settingsLanding`); set from the check on a device.
    static let settingsLandsOnFirstPage = false

    static func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

/// The first cutling a new buyer can tap in the keyboard, so the keyboard is never empty
/// on its first open (ClipKeyboard keeps sample cutlings for the same reason).
enum StarterCutling {
    static let name = String(localized: "Try Me")
    static let value = String(localized: "Cutling typed this for me.")

    @MainActor static func addIfEmpty(to store: CutlingStore) {
        guard store.cutlings.isEmpty else { return }
        let starter = Cutling(name: name, value: value, icon: "hand.wave.fill")
        // It is the app's, not the person's: it never counts toward the free five.
        store.markStarter(starter.id)
        store.add(starter)
    }
}

/// One numbered line of the setup steps, as the shipped guide draws them.
struct SetupStepLine: View {
    let number: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.brandGreen, in: Circle())
                .accessibilityHidden(true)
            Text(text).font(.subheadline)
        }
    }
}

/// One line of the setup guide led by a symbol in a 24-point column (Add the Keyboard, Switch to Cutling).
struct SetupGlyphLine<Content: View>: View {
    let symbol: String
    var size: CGFloat = 17
    var color: Color = .brandGreen
    var font: Font = .subheadline
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .foregroundStyle(color)
                .frame(width: 24)
                .accessibilityHidden(true)
            content.font(font)
        }
    }
}

/// A numbered disc that turns into a green check when its step is done (Dictus' badge).
struct StepBadge: View {
    let number: Int
    let done: Bool

    var body: some View {
        ZStack {
            Circle().fill(done ? Color.green : Color.brandGreen)
            if done {
                Image(systemName: "checkmark").font(.caption.weight(.bold))
            } else {
                Text(verbatim: "\(number)").font(.subheadline.weight(.bold))
            }
        }
        .foregroundStyle(.white)
        .frame(width: 26, height: 26)
        .accessibilityHidden(true)
    }
}

/// Why Cutling asks for Full Access, what it opens and what Cutling never does. Answers the
/// fear buyers name (cutling-voice-of-customer.md pain 4) off the main path, as Dictus moved
/// its explainer from a step to a sheet after testers refused at Apple's alert.
struct FullAccessSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // In the guide's own frame (the same bar and title place as its pages), as it opens
        // from the Add the Keyboard page.
        NavigationStack {
            AppleSheetPage(title: "About Full Access", subtitle: "Cutling types your text without it.",
                           topPadding: setupPageTopPadding, buttonTitle: "Done") { dismiss() } content: {
                VStack(alignment: .leading, spacing: 22) {
                    // Which switch it is: Settings in miniature, tapping Allow Full Access.
                    SettingsDemo(mode: .fullAccess)
                    AppleSheetRows(rows: [
                        AppleSheetRow(symbol: "photo.on.rectangle", title: "Images and Clipboard",
                                      detail: "Full Access lets the keyboard copy a saved image and add what you copied, and find a name or number in it when you tap Look in Copied Text."),
                        AppleSheetRow(symbol: "lock.shield", title: "What You Type Stays Private",
                                      detail: "Cutling has no account and collects nothing. What you type is never sent anywhere."),
                        AppleSheetRow(symbol: "exclamationmark.shield", title: "Apple's Warning",
                                      detail: "iOS shows the same warning for every keyboard that asks, whatever it does."),
                    ])
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
        }
    }
}

/// The try step's field: a real field with the keyboard up. It knows the keyboard works when a cutling's text lands in
/// it (hex's self-completing test).
struct TryField: View {
    @Binding var text: String
    @FocusState private var focused: Bool

    var body: some View {
        TextField("Tap here", text: $text, axis: .vertical)
            .focused($focused)
            .lineLimit(1...4)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            // Apple's search field: tertiarySystemFill, 44 high on one line, a capsule that rounds its corners at 22 as it grows.
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityIdentifier("keyboardTestField")
            #if DEBUG
            .background(ConversationContextProbe())
            #endif
            .onAppear { focused = true }
    }
}

private func typedACutling(_ text: String, store: CutlingStore) -> Bool {
    guard !text.isEmpty else { return false }
    return store.cutlings.contains { $0.kind == .text && !$0.value.isEmpty && text.contains($0.value) }
}

// MARK: - Add the Keyboard (step 1 of 2)

struct AddKeyboardPage: View {
    let onAbout: () -> Void
    let onLater: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    /// Written once, when Open Settings is pressed; it outlives the relaunch iOS forces when the keyboard is switched.
    @AppStorage("setupOpenedSettings") private var openedSettings = false
    /// The app has come back to the front since Open Settings (or this is a later launch of an app that was sent there).
    @State private var returned = UserDefaults.standard.bool(forKey: "setupOpenedSettings")

    /// For a person who came back and the keyboard is still off (this page is shown only while it is), or from the start
    /// where Open Settings lands on Settings' first page.
    private var lost: Bool { SetupLinks.settingsLandsOnFirstPage || (openedSettings && returned) }

    var body: some View {
        AppleSheetPage(title: "Add the Keyboard", subtitle: "Step \(1) of \(2)",
                       topPadding: setupPageTopPadding, buttonTitle: "Open Settings", buttonID: "openSettingsButton",
                       action: {
                           openedSettings = true
                           returned = false
                           SetupLinks.openSettings()
                       }) {
            VStack(alignment: .leading, spacing: 16) {
                SettingsDemo(mode: .add)
                VStack(alignment: .leading, spacing: 12) {
                    SetupGlyphLine(symbol: "keyboard") { Text("Tap **Keyboards** and enable **Cutling**.") }
                    SetupGlyphLine(symbol: "arrow.uturn.backward") {
                        Text("Tap \(Image(systemName: "arrowtriangle.backward.fill").renderingMode(.template)) **Cutling** at the top of the screen to come back.")
                    }
                    if lost {
                        SetupGlyphLine(symbol: "questionmark.circle") {
                            Text("If you don’t see **Keyboards**, scroll to the bottom of Settings and find **Cutling** among your apps.")
                        }
                    }
                    optional.padding(.top, 10)
                }
            }
        } footer: {
            // Apple sets a sheet's secondary action as a text link over its one button.
            Button("About Full Access", action: onAbout)
                .font(.subheadline)
                .accessibilityIdentifier("aboutFullAccess")
        }
        // The keyboard can wait, as Setup Assistant lets a step wait: the guide goes on to its closing pages, whose last
        // one finishes setup, so the library opens and the guide stops coming back. Settings keeps the guide.
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Set Up Later", action: onLater)
                    .accessibilityIdentifier("setupLater")
            }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active, openedSettings { returned = true } }
    }

    /// Full Access, under its own word: what it is for, and the two sentences that answer Apple's alert.
    private var optional: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Optional").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            SetupGlyphLine(symbol: "photo.on.rectangle", color: .secondary) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Turn on **Allow Full Access** so the keyboard can copy images to your clipboard.")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cutling types your text without it.")
                        Text("Cutling has no account and collects nothing. What you type is never sent anywhere.")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Switch to Cutling (step 2 of 2)

/// The page whose one field takes the keyboard: its line follows which keyboard is up, the globe is pictured while another
/// one is, and Continue arrives only once a cutling has been typed (Skip stands in the bar until then).
struct SwitchToCutlingPage: View {
    @Binding var text: String
    let onGoOn: () -> Void
    @EnvironmentObject private var store: CutlingStore
    private let recorder = SystemKeyboardRecorder.shared
    @AppStorage("setupTypedOnce") private var typedOnce = false
    /// Where the line ends on the page, so the picture knows how much room is left above the keyboard.
    @State private var pictureTop: CGFloat = 0

    private var worked: Bool { typedACutling(text, store: store) }
    private static let space = "switchToCutlingPage"
    /// Under this much room the picture is left out and the line teaches alone.
    private static let minimumRoom: CGFloat = 120

    var body: some View {
        GeometryReader { page in
            AppleSheetPage(title: "Switch to Cutling", subtitle: "Step \(2) of \(2)", topPadding: setupPageTopPadding,
                           buttonTitle: "Continue", buttonID: "continueButton", buttonHidden: !worked, action: onGoOn) {
                VStack(alignment: .leading, spacing: 12) {
                    TryField(text: $text)
                    if worked {
                        success
                    } else if recorder.cutlingUp {
                        SetupGlyphLine(symbol: "hand.tap", size: 20, font: .body) {
                            Text("Tap a cutling and it's typed where you're writing.")
                        }
                    } else {
                        SetupGlyphLine(symbol: "globe", size: 20, font: .body) {
                            Text("Touch and hold the globe key on your keyboard, then choose Cutling.")
                        }
                        .background(GeometryReader { line in
                            Color.clear
                                .onAppear { pictureTop = line.frame(in: .named(Self.space)).maxY + 12 }
                                .onChange(of: line.frame(in: .named(Self.space)).maxY) { _, bottom in pictureTop = bottom + 12 }
                        })
                        picture(in: page.size)
                    }
                }
            }
            .coordinateSpace(name: Self.space)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                    Text("Keyboard Added")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.green)
            }
            ToolbarItem(placement: .topBarTrailing) {
                if !worked { Button("Skip", action: onGoOn).accessibilityIdentifier("skipButton") }
            }
        }
        .onChange(of: worked) { _, nowWorked in if nowWorked { typedOnce = true } }
    }

    @ViewBuilder private func picture(in page: CGSize) -> some View {
        let room = page.height - pictureTop - 16
        if room >= Self.minimumRoom {
            let inset: CGFloat = page.width >= 500 ? 88 : 38
            GlobeDemoFitted(globeInRow: Self.globeIsInRow, room: CGSize(width: page.width - 2 * inset, height: room))
        }
    }

    /// iPads and phones with a home button have the globe as the second key of the bottom row.
    private static var globeIsInRow: Bool {
        if UIDevice.current.userInterfaceIdiom == .pad { return true }
        let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first(where: \.isKeyWindow)
        return (window?.safeAreaInsets.bottom ?? 1) == 0
    }

    private var success: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                Text("Cutling typed it. You're set.")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.green)
            Text("Cutling works this way in every app. To go back to your usual keyboard, touch and hold the globe key again.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - A: three short pages

struct SetupGuide: View {
    /// Read through a box: on iOS 17 a pushed page changes the dismiss action and a body that read it never settled.
    @State private var dismiss = StableDismiss()
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: CutlingStore
    @State private var status = KeyboardStatus()
    @State private var path: [Page] = []
    @State private var tryText = ""
    @State private var showFullAccess = false
    // iOS relaunches Cutling when Allow Full Access is switched in Settings (seen in the
    // setup recordings), so the step the buyer reached outlives the process.
    @AppStorage("setupWelcomeSeen") private var welcomeSeen = false

    /// Add, Try It, then the guide's own closing pages, which the owner keeps.
    enum Page: Hashable { case add, tryIt, whatYouCanDo, icloud, done }

    var body: some View { page.readsDismiss(into: dismiss) }

    @ViewBuilder private var page: some View {
        NavigationStack(path: $path) {
            AppleSheet(
                title: "Welcome to Cutling",
                subtitle: "Set up in two steps.",
                rows: [
                    AppleSheetRow(symbol: "character.cursor.ibeam", title: "Tap to Type",
                                  detail: "Save what you type over and over, then tap it on the keyboard in any app."),
                    AppleSheetRow(symbol: "photo.on.rectangle", title: "Images Too",
                                  detail: "Copy a saved image with one tap and paste it anywhere."),
                    AppleSheetRow(symbol: "lock.fill", title: "What You Save Is Private",
                                  detail: "No account, nothing collected. Cutlings sync only through your own iCloud."),
                ],
                topPadding: setupPageTopPadding,
                buttonID: "continueButton"
            ) {
                welcomeSeen = true
                path.append(status.keyboardAdded ? .tryIt : .add)
            }
            // One bar on every page, so every title starts at the same height.
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .navigationDestination(for: Page.self) { page in
                Group {
                    switch page {
                    case .add: AddKeyboardPage(onAbout: { showFullAccess = true }, onLater: { path.append(.whatYouCanDo) })
                    case .tryIt: SwitchToCutlingPage(text: $tryText) { path.append(.whatYouCanDo) }
                    case .whatYouCanDo: SetupWhatYouCanDoPage(keyboardAdded: status.keyboardAdded) { path.append(.icloud) }
                    case .icloud: SetupICloudPage { path.append(.done) }
                    case .done: SetupDonePage(status: status) { finish() }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.visible, for: .navigationBar)
            }
        }
        .interactiveDismissDisabled()
        .sheet(isPresented: $showFullAccess) { FullAccessSheet() }
        .onAppear {
            StarterCutling.addIfEmpty(to: store)
            status.startPolling()
            // Back after a relaunch: straight to the step the buyer was on, with no push.
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-OPEN_TRY_IT") { welcomeSeen = true }
            #endif
            if welcomeSeen, path.isEmpty {
                var restore = Transaction()
                restore.disablesAnimations = true
                withTransaction(restore) { path = status.keyboardAdded ? [.tryIt] : [.add] }
            }
        }
        .onDisappear { status.stopPolling() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { status.refresh() } }
        .onChange(of: status.keyboardAdded) { _, added in
            if added, path.last == .add { path.append(.tryIt) }
        }
    }

    private func finish() {
        UserDefaults.standard.set(true, forKey: "hasCompletedSetup")
        // The 12-step walkthrough no longer starts by itself after setup (owner, 2026-11-21);
        // it stays under How to Use Cutling. This flag also lets the contextual tips show.
        UserDefaults.standard.set(true, forKey: "hasSeenInteractiveTutorial")
        dismiss()
    }
}

// MARK: - Mock switch (DEBUG)

#if DEBUG
/// `-WHATSNEW_MOCK new|back` shows the What's New or Welcome Back sheet on launch, for shots.
enum SetupMock {
    static var whatsNew: WhatsNewKind? {
        switch UserDefaults.standard.string(forKey: "WHATSNEW_MOCK") {
        case "new": return .update
        case "back": return .welcomeBack
        default: return nil
        }
    }
}
#endif
#endif
