//
//  Lessons.swift
//  Cutling
//
//  How to Use Cutling: four lessons, each done by hand in the real app (docs/plans/release-2.0/walkthrough.md, REL-69). Use a
//  Cutling, Fill a Blank and Make Your Own are pages in one sheet built on the setup guide's practice page (a field with the
//  keyboard up); Edit, Delete and Recover happens in the real library, named by one line under the bar (`LessonStrip`). A
//  lesson done anywhere (setup's try, the keyboard in any app, a cutling made with +) completes itself and drops out. The
//  rules that need no screen are in LessonRules.swift.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI
import Combine
import UIKit

// MARK: - Words

extension Lesson {
    var title: LocalizedStringResource {
        switch self {
        case .use: "Use a Cutling"
        case .fill: "Fill a Blank"
        case .make: "Make Your Own"
        case .edit: "Edit, Delete and Recover"
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .use: "Tap a cutling and it's typed where you're writing."
        case .fill: "One cutling, a different answer each time."
        case .make: "Save something you type again and again."
        case .edit: "Change a cutling, remove it and bring it back."
        }
    }

    var symbol: String {
        switch self {
        case .use: "hand.tap"
        case .fill: "character.textbox"
        case .make: "plus"
        case .edit: "arrow.uturn.backward"
        }
    }

    var row: AppleSheetRow { AppleSheetRow(symbol: symbol, title: Text(title), detail: Text(detail)) }
}

// MARK: - What is done, and what is up

/// The four flags, each written once and never set back. A lesson done outside its own page (setup's try, the keyboard, a cutling made
/// with +) is found by `refresh` and written the same way.
@MainActor @Observable final class LessonProgress {
    static let shared = LessonProgress()

    private(set) var done: Set<Lesson>
    /// What the list last showed as done, so the row that was done a moment ago changes its mark as the list comes back.
    var seen: Set<Lesson>
    /// Whether the library's card offers the lessons: written once, when the setup guide finishes on an install that began on 2.0.
    var offered: Bool { didSet { UserDefaults.standard.set(offered, forKey: "lessonsOffered") } }
    var cardClosed: Bool { didSet { UserDefaults.standard.set(cardClosed, forKey: "lessonsCardClosed") } }

    private init() {
        let defaults = UserDefaults.standard
        let done = Set(Lesson.allCases.filter { defaults.bool(forKey: $0.key) })
        self.done = done
        seen = done
        offered = defaults.bool(forKey: "lessonsOffered")
        cardClosed = defaults.bool(forKey: "lessonsCardClosed")
    }

    func complete(_ lesson: Lesson) {
        guard !done.contains(lesson) else { return }
        done.insert(lesson)
        UserDefaults.standard.set(true, forKey: lesson.key)
    }

    /// Reads what the person already did, anywhere: setup's try, the keyboard's own marks, a cutling that is not a sample.
    func refresh(store: CutlingStore) {
        let lists = store.listsDirectory
        if UserDefaults.standard.bool(forKey: "setupTypedOnce") || LessonMarks.exists(LessonMarks.tapped, in: lists) { complete(.use) }
        if LessonMarks.exists(LessonMarks.filled, in: lists) { complete(.fill) }
        if store.cutlings.contains(where: { !store.isSample($0.id) }) { complete(.make) }
    }

    var fillInsOn: Bool { FillIns.isOn }
    var visible: [Lesson] { LessonRules.visible(fillInsOn: fillInsOn) }
    var doneCount: Int { visible.filter { done.contains($0) }.count }
    var remaining: Int { LessonRules.remaining(done: done, fillInsOn: fillInsOn) }

    func next(keyboardAdded: Bool) -> Lesson? { LessonRules.next(done: done, fillInsOn: fillInsOn, keyboardAdded: keyboardAdded) }
}

/// Opens How to Use Cutling over the library from wherever it is asked (the card, Keyboard settings).
@MainActor @Observable final class LessonsRouter {
    static let shared = LessonsRouter()
    var showList = false { didSet { LessonQuiet.shared.sheetUp = showList } }
}

/// True while a lesson page or the strip is up: the tips that teach the same things wait (`rules.quiet`).
@MainActor @Observable final class LessonQuiet {
    static let shared = LessonQuiet()
    var sheetUp = false { didSet { FillInTip.lessonActive = isActive } }
    var stripUp = false { didSet { FillInTip.lessonActive = isActive } }
    var isActive: Bool { sheetUp || stripUp }
}

// MARK: - The sample for Fill a Blank

/// "On My Way": a sentence whose last words are a blank with three answers, so the first blank is two taps on Cutling's own keys.
enum FillSample {
    static let name = String(localized: "On My Way")
    static var value: String {
        String(localized: "On my way! See you {When: soon | in 10 minutes | in an hour}.")
            .replacingOccurrences(of: "{", with: "{\(Placeholders.marker)")
    }

    private static func hasBlank(_ cutling: Cutling) -> Bool {
        cutling.kind == .text && cutling.value.contains(Placeholders.marker) && !cutling.fillInFields.isEmpty
    }

    /// The cutling the lesson names: the first one that has a blank, else the sample, recovered from Recently Deleted or added
    /// first in the list. Nil when the store refuses it (the page then teaches with lesson 1's line).
    @MainActor static func ensure(in store: CutlingStore) -> Cutling? {
        guard FillIns.isOn else { return nil }
        if let found = store.cutlings.first(where: hasBlank) { return found }
        if let deleted = store.recentlyDeleted.first(where: { $0.id == Cutling.fillSampleID }) {
            _ = store.restore(deleted)
            return store.cutlings.first { $0.id == Cutling.fillSampleID }
        }
        let sample = Cutling(id: Cutling.fillSampleID, name: name, value: value, icon: "figure.walk")
        guard store.canAdd(sample).allowed else { return nil }
        store.add(sample)
        let order = store.cutlings.sorted { $0.sortOrder < $1.sortOrder }.map(\.id).filter { $0 != sample.id }
        store.setSortOrders(GridReorder.sortOrders(all: store.cutlings.map { ($0.id, $0.sortOrder) }, group: [sample.id] + order))
        return store.cutlings.first { $0.id == sample.id }
    }
}

// MARK: - The practice page, shared with Switch to Cutling

/// The line under the field, which follows what the keyboard is doing.
enum PracticeLine {
    /// Another keyboard is up: touch and hold the globe, with its picture when there is room.
    case hold
    /// Cutling's keyboard is up.
    case tap(Text)
    /// Cutling's keyboard is asking for a blank.
    case choose
}

/// What the page says once the field holds the result: a green line and the sentence under it.
struct PracticeSuccess {
    let title: Text
    let next: Text

    static let typed = PracticeSuccess(
        title: Text("Cutling typed it. You're set."),
        next: Text("Cutling works this way in every app. To go back to your usual keyboard, touch and hold the globe key again."))
}

/// A page that is a field with the keyboard up: its line follows which keyboard is up, the globe is pictured while another
/// one is, and Continue arrives only once the field holds the result. Switch to Cutling and every practice lesson use it.
struct PracticeScreen: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil
    let buttonTitle: LocalizedStringKey
    var buttonID = "continueButton"
    @Binding var text: String
    let line: PracticeLine
    let success: PracticeSuccess?
    let action: () -> Void
    /// Where the line ends on the page, so the picture knows how much room is left above the keyboard.
    @State private var pictureTop: CGFloat = 0

    private static let space = "practicePage"
    /// Under this much room the picture is left out and the line teaches alone.
    private static let minimumRoom: CGFloat = 120

    var body: some View {
        GeometryReader { page in
            AppleSheetPage(title: title, subtitle: subtitle, topPadding: setupPageTopPadding, buttonTitle: buttonTitle,
                           buttonID: buttonID, buttonHidden: success == nil, action: action) {
                VStack(alignment: .leading, spacing: 12) {
                    TryField(text: $text)
                    if let success {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                                success.title
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                            success.next
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        switch line {
                        case .tap(let sentence):
                            SetupGlyphLine(symbol: "hand.tap", size: 20, font: .body) { sentence }
                        case .choose:
                            SetupGlyphLine(symbol: "character.textbox", size: 20, font: .body) {
                                Text("Choose an answer for the blank, then tap **Insert**.")
                            }
                        case .hold:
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
            }
            .coordinateSpace(name: Self.space)
        }
    }

    @ViewBuilder private func picture(in page: CGSize) -> some View {
        let room = page.height - pictureTop - 16
        if room >= Self.minimumRoom {
            let inset: CGFloat = page.width >= 500 ? 88 : 38
            // Centred in the text column: on a short screen the picture is shrunk to the height it is given and comes out narrower
            // than the column, and left at the leading edge it hung off to one side under centred-looking content.
            GlobeDemoFitted(globeInRow: Self.globeIsInRow, room: CGSize(width: page.width - 2 * inset, height: room))
                .frame(maxWidth: .infinity)
        }
    }

    /// iPads and phones with a home button have the globe as the second key of the bottom row.
    private static var globeIsInRow: Bool {
        if UIDevice.current.userInterfaceIdiom == .pad { return true }
        let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first(where: \.isKeyWindow)
        return (window?.safeAreaInsets.bottom ?? 1) == 0
    }
}

/// Lessons 1 and 2 on a practice page. Without Cutling's keyboard added there is no field: one line and Keyboard Setup.
struct LessonPracticePage: View {
    let lesson: Lesson
    let onDone: () -> Void
    @EnvironmentObject private var store: CutlingStore
    @State private var text = ""
    @State private var status = KeyboardStatus()
    @State private var showSetup = false
    /// Fill a Blank: the cutling the line names, found or added when the page opens.
    @State private var target: Cutling?
    private let recorder = SystemKeyboardRecorder.shared

    private var worked: Bool {
        guard !text.isEmpty else { return false }
        switch lesson {
        case .fill: return store.cutlings.contains { $0.kind == .text && LessonRules.isFilled(text: text, cutlingValue: $0.value) }
        default: return typedACutling(text, store: store)
        }
    }

    private var line: PracticeLine {
        guard recorder.cutlingUp else { return .hold }
        if lesson == .fill {
            if recorder.fillInUp { return .choose }
            if let name = target?.name { return .tap(Text("Tap **\(name)** on the keyboard.")) }
        }
        return .tap(Text("Tap a cutling and it's typed where you're writing."))
    }

    private var success: PracticeSuccess? {
        guard worked else { return nil }
        guard lesson == .fill else { return .typed }
        return PracticeSuccess(
            title: Text("Filled in and typed."),
            next: Text("A blank asks each time, so one cutling fits many replies. Add one to your own with **Ask Each Time** in the editor."))
    }

    var body: some View {
        Group {
            if status.keyboardAdded {
                PracticeScreen(title: LocalizedStringKey(String(localized: lesson.title)), buttonTitle: "Continue", text: $text,
                               line: line, success: success, action: onDone)
            } else {
                AppleSheetPage(title: LocalizedStringKey(String(localized: lesson.title)), topPadding: setupPageTopPadding,
                               buttonTitle: "Keyboard Setup", action: { showSetup = true }) {
                    SetupGlyphLine(symbol: "keyboard", size: 20, font: .body) { Text("This lesson needs Cutling’s keyboard.") }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .sheet(isPresented: $showSetup) { KeyboardSetupView() }
        .onAppear {
            status.startPolling()
            if lesson == .fill { target = FillSample.ensure(in: store) } else { StarterCutling.ensureTextCutling(in: store) }
        }
        .onDisappear { status.stopPolling() }
        .onChange(of: worked) { _, nowWorked in if nowWorked { LessonProgress.shared.complete(lesson) } }
    }
}

// MARK: - Make Your Own

/// Lesson 3: three starts, the real New Text Cutling sheet, then the person's own cutling typed from the keyboard.
struct MakeYourOwnPage: View {
    let onDone: () -> Void
    @EnvironmentObject private var store: CutlingStore
    @State private var draft: NewCutlingDraft?
    @State private var savedID: UUID?
    @State private var text = ""
    @State private var status = KeyboardStatus()
    @State private var unlockWaiting: UnlockWaiting?
    private let recorder = SystemKeyboardRecorder.shared

    private static let starts: [(symbol: String, label: String)] = [
        ("envelope", String(localized: "Email")),
        ("phone", String(localized: "Phone Number")),
        ("house", String(localized: "Address")),
    ]

    private var saved: Cutling? { savedID.flatMap { id in store.cutlings.first { $0.id == id } } }
    private var worked: Bool { saved.map { !$0.value.isEmpty && text.contains($0.value) } ?? false }

    private var makeNext: Text { Text("To make another, tap \(Image(systemName: "plus")) in your library.") }

    var body: some View {
        Group {
            if let saved {
                afterSave(saved)
            } else {
                AppleSheetPage(title: "Make Your Own", topPadding: setupPageTopPadding, buttonTitle: "New Text Cutling",
                               action: { draft = NewCutlingDraft(kind: .text) }) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Start with one of these, or anything you like.").foregroundStyle(.secondary)
                        VStack(spacing: 0) {
                            ForEach(Array(Self.starts.enumerated()), id: \.offset) { index, start in
                                Button { draft = NewCutlingDraft(kind: .text, name: start.label) } label: {
                                    HStack(spacing: 11) {
                                        Image(systemName: start.symbol).font(.system(size: 22)).foregroundStyle(.tint).frame(width: 48)
                                        Text(start.label).foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Color(.tertiaryLabel))
                                    }
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                if index < Self.starts.count - 1 { Divider().padding(.leading, 59) }
                            }
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            if saved != nil {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                        Text("Saved")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                }
            }
        }
        .sheet(item: $draft) { draft in
            TextDetailView(item: nil, initialName: draft.name, presentedAsSheet: true)
                .environment(\.askToUnlock, { unlockWaiting = $0 })
        }
        .unlockSheet($unlockWaiting)
        .onAppear { status.startPolling() }
        .onDisappear { status.stopPolling() }
        // The save is the lesson: whatever the editor adds while it is open is the cutling the person made.
        .onChange(of: store.lastAddedCutlingID) { _, id in
            guard draft != nil, let id else { return }
            savedID = id
            LessonProgress.shared.complete(.make)
        }
    }

    @ViewBuilder private func afterSave(_ cutling: Cutling) -> some View {
        if status.keyboardAdded {
            PracticeScreen(title: "Make Your Own", buttonTitle: "Continue", text: $text,
                           line: recorder.cutlingUp ? .tap(Text("Tap **\(cutling.name)** on the keyboard.")) : .hold,
                           success: worked ? PracticeSuccess(title: Text("Typed. It’s on your keyboard in every app."), next: makeNext) : nil,
                           action: onDone)
        } else {
            AppleSheetPage(title: "Make Your Own", topPadding: setupPageTopPadding, buttonTitle: "Continue", action: onDone) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 15))
                        Text("Nice! Your cutling is saved.")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                    makeNext.font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Edit, Delete and Recover

/// Lesson 4's practice: three tasks on Try Me in the real library, each read from the store and never from a tap.
@MainActor @Observable final class EditPractice {
    static let shared = EditPractice()

    private(set) var running = false
    /// The task whose line the strip shows now (it lags the store's by the check's 0.9 s).
    private(set) var shown: EditTask = .edit
    private(set) var checked = false
    /// Tasks finished since the practice began, for the ticks on the lesson's own page.
    private(set) var finished: Set<EditTask> = []
    private(set) var sampleID: UUID?
    /// Changes each time the practice begins, so the library scrolls to Try Me once.
    private(set) var beganToken = UUID()

    @ObservationIgnored private var task: EditTask = .edit
    @ObservationIgnored private var original = ""
    @ObservationIgnored private var store: CutlingStore?
    @ObservationIgnored private var observer: AnyCancellable?
    @ObservationIgnored private var generation = 0

    func begin(store: CutlingStore) {
        end()
        let id = StarterCutling.ensure(in: store)
        self.store = store
        sampleID = id
        original = StarterCutling.value
        task = LessonRules.startTask(spot: spot(of: id), textChanged: changed(id))
        shown = task
        checked = false
        finished = []
        running = true
        beganToken = UUID()
        LessonQuiet.shared.stripUp = true
        observer = store.objectWillChange.sink { [weak self] _ in DispatchQueue.main.async { self?.reconcile() } }
    }

    /// The close button, or the end of the last line: the lesson stays as it is and nothing is put back.
    func end() {
        generation += 1
        running = false
        checked = false
        observer = nil
        LessonQuiet.shared.stripUp = false
    }

    func name(in store: CutlingStore) -> String {
        guard let id = sampleID else { return StarterCutling.name }
        return (store.cutlings.first { $0.id == id } ?? store.recentlyDeleted.first { $0.id == id }?.cutling)?.name ?? StarterCutling.name
    }

    private func spot(of id: UUID) -> SampleSpot {
        guard let store else { return .gone }
        if store.cutlings.contains(where: { $0.id == id }) { return .library }
        return store.recentlyDeleted.contains { $0.id == id } ? .deleted : .gone
    }

    private func changed(_ id: UUID) -> Bool {
        guard let store else { return false }
        let found = store.cutlings.first { $0.id == id } ?? store.recentlyDeleted.first { $0.id == id }?.cutling
        return found.map { $0.value != original } ?? false
    }

    private func reconcile() {
        guard running, let id = sampleID, task != .done else { return }
        guard let next = LessonRules.advance(task, spot: spot(of: id), textChanged: changed(id)) else { return end() }
        guard next != task else { return }
        finished.insert(task)
        task = next
        generation += 1
        let mine = generation
        withAccessibleAnimation(.smooth(duration: 0.2)) { checked = true }
        if next == .done {
            shown = .done
            LessonProgress.shared.complete(.edit)
            Task {
                try? await Task.sleep(for: .seconds(3))
                if mine == generation { end() }
            }
        } else {
            Task {
                try? await Task.sleep(for: .seconds(0.9))
                guard mine == generation else { return }
                withAccessibleAnimation(.smooth(duration: 0.25)) { checked = false; shown = next }
            }
        }
    }
}

/// Lesson 4's page: the three tasks, and a button that starts the strip in the real library.
struct EditLessonPage: View {
    let onStart: () -> Void
    @EnvironmentObject private var store: CutlingStore

    var body: some View {
        let name = StarterCutling.name
        AppleSheetPage(title: LocalizedStringKey(String(localized: Lesson.edit.title)), topPadding: setupPageTopPadding,
                       buttonTitle: "Practice in Your Library", action: onStart) {
            VStack(alignment: .leading, spacing: 22) {
                task(.edit, symbol: "pencil", title: Text("Edit"), detail: Text("Tap **\(name)** and change its text."))
                task(.delete, symbol: "trash", title: Text("Delete"), detail: Text("Touch and hold **\(name)**, then choose **Delete**."))
                task(.recover, symbol: "arrow.uturn.backward", title: Text("Recover"),
                     detail: Text("It’s not gone. Tap \(Image(systemName: "ellipsis")) at the top, then **Recently Deleted**."))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func task(_ task: EditTask, symbol: String, title: Text, detail: Text) -> some View {
        HStack(alignment: .top, spacing: 8) {
            AppleSheetRowView(row: AppleSheetRow(symbol: symbol, title: title, detail: detail))
            if EditPractice.shared.finished.contains(task) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.system(size: 22))
            }
        }
    }
}

// MARK: - The strip

enum LessonScreen { case library, editor, recentlyDeleted }

/// One line under the bar naming the task, a check when the store shows it done, then the next line.
struct LessonStrip: View {
    let screen: LessonScreen
    @EnvironmentObject private var store: CutlingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var practice: EditPractice { .shared }

    private var symbol: String {
        if practice.checked || practice.shown == .done { return "checkmark.circle.fill" }
        switch practice.shown {
        case .edit: return "pencil"
        case .delete: return "trash"
        default: return "arrow.uturn.backward"
        }
    }

    private var line: Text {
        let name = practice.name(in: store)
        switch practice.shown {
        case .edit:
            return screen == .editor ? Text("Edit the text, then tap Back. Your changes save automatically.")
                : Text("Tap **\(name)** and change its text.")
        case .delete: return Text("Touch and hold **\(name)**, then choose **Delete**.")
        case .recover:
            return screen == .recentlyDeleted ? Text("Touch and hold a deleted cutling, then tap Recover.")
                : Text("It’s not gone. Tap \(Image(systemName: "ellipsis")) at the top, then **Recently Deleted**.")
        case .done: return Text("Recovered! Your cutling is back.")
        }
    }

    var body: some View {
        let ticked = practice.checked || practice.shown == .done
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 20))
                .foregroundStyle(ticked ? Color.green : Color.brandGreen)
                .frame(width: 28)
                .contentTransition(.symbolEffect(.replace))
                .accessibilityHidden(true)
            line
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(practice.shown)
                .transition(.opacity)
            Button { practice.end() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 30)
                    .background(Color(.tertiarySystemFill), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
        .modifier(StripSurface())
        .sensoryFeedback(.success, trigger: practice.checked) { _, now in now }
        .onChange(of: practice.shown) { _, _ in
            UIAccessibility.post(notification: .layoutChanged, argument: nil)
        }
    }
}

private struct StripSurface: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(.regularMaterial, in: shape)
                .overlay(shape.stroke(Color(.separator), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        }
    }
}

private struct LessonStripModifier: ViewModifier {
    let screen: LessonScreen

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .top, spacing: 0) {
            if EditPractice.shared.running {
                LessonStrip(screen: screen)
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .offset(y: -8)))
            }
        }
        .animation(.smooth(duration: 0.3), value: EditPractice.shared.running)
    }
}

extension View {
    /// The lesson strip under this screen's bar while Edit, Delete and Recover is being practised; nothing is dimmed or disabled.
    func lessonStrip(on screen: LessonScreen) -> some View { modifier(LessonStripModifier(screen: screen)) }
}

// MARK: - How to Use Cutling

/// The list of lessons, in a sheet over the library.
struct LessonsSheet: View {
    @EnvironmentObject private var store: CutlingStore
    @State private var path: [Lesson] = []
    @State private var status = KeyboardStatus()
    private var router: LessonsRouter { .shared }

    var body: some View {
        NavigationStack(path: $path) {
            LessonList(status: status, open: { path.append($0) }, close: { router.showList = false })
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.visible, for: .navigationBar)
                .navigationDestination(for: Lesson.self) { lesson in
                    switch lesson {
                    case .use, .fill: LessonPracticePage(lesson: lesson) { path.removeAll() }
                    case .make: MakeYourOwnPage { path.removeAll() }
                    case .edit:
                        EditLessonPage {
                            router.showList = false
                            Task {
                                try? await Task.sleep(for: .seconds(0.4))
                                EditPractice.shared.begin(store: store)
                            }
                        }
                    }
                }
        }
        .onAppear { status.startPolling() }
        .onDisappear { status.stopPolling() }
    }
}

private struct LessonList: View {
    let status: KeyboardStatus
    let open: (Lesson) -> Void
    let close: () -> Void
    @EnvironmentObject private var store: CutlingStore
    private var progress: LessonProgress { .shared }
    /// What the rows show as done: the list draws what it last showed, then the rows done a moment ago change their mark.
    @State private var shown: Set<Lesson> = LessonProgress.shared.seen
    @State private var celebrate = false

    private var allDone: Bool { progress.remaining == 0 }

    var body: some View {
        let lessons = progress.visible
        let count = lessons.filter { shown.contains($0) }.count
        AppleSheetPage(title: "How to Use Cutling", subtitle: "\(count) of \(lessons.count) done", topPadding: setupPageTopPadding,
                       buttonTitle: allDone ? "Done" : "Continue", action: {
            if allDone { close() } else if let next = progress.next(keyboardAdded: status.keyboardAdded) ?? lessons.first(where: { !progress.done.contains($0) }) { open(next) }
        }) {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(lessons) { lesson in
                    Button { open(lesson) } label: {
                        HStack(spacing: 10) {
                            AppleSheetRowView(row: lesson.row)
                            Spacer(minLength: 0)
                            let isDone = shown.contains(lesson)
                            Image(systemName: isDone ? "checkmark.circle.fill" : "chevron.right")
                                .font(.system(size: isDone ? 22 : 14, weight: isDone ? .regular : .semibold))
                                .foregroundStyle(isDone ? Color.green : Color(.tertiaryLabel))
                                .frame(width: 22)
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("lessonRow.\(lesson.key)")
                    .accessibilityValue(shown.contains(lesson) ? Text("Done") : Text(verbatim: ""))
                }
            }
        }
        .contentTransition(.numericText())
        .sensoryFeedback(.success, trigger: celebrate)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(action: close) { Image(systemName: "xmark") }
                    .accessibilityLabel("Close")
            }
        }
        .onAppear {
            progress.refresh(store: store)
            shown = progress.seen
        }
        .task {
            // The list is back: wait, then change the mark of the lesson done a moment ago.
            try? await Task.sleep(for: .seconds(0.35))
            let now = progress.done
            guard now != shown else { return }
            withAccessibleAnimation(.smooth(duration: 0.2)) { shown = now }
            progress.seen = now
            celebrate.toggle()
        }
    }
}

// MARK: - The library's card

/// What the grid's first item shows and does; the grid redraws it when the count or the next lesson changes.
struct LessonsCardInfo {
    let done: Int
    let total: Int
    let next: String?
    let open: () -> Void
    let close: () -> Void
}

struct LessonsCard: View {
    let info: LessonsCardInfo

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(action: info.open) {
                HStack(spacing: 12) {
                    ring
                    VStack(alignment: .leading, spacing: 2) {
                        Text("How to Use Cutling").font(.headline)
                        if let next = info.next {
                            Text("Next: \(next)").font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 46)
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("How to Use Cutling")
            .accessibilityValue(Text("\(info.done) of \(info.total) done"))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("lessonsCard")
            Button(action: info.close) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 30)
                    .background(Color(.tertiarySystemFill), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 16)
            .accessibilityLabel("Close")
            .accessibilityIdentifier("lessonsCardClose")
        }
        .frame(maxWidth: 560, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A ring in as many parts as there are lessons, the done ones in the brand colour.
    private var ring: some View {
        ZStack {
            ForEach(0..<info.total, id: \.self) { index in
                let part = 1.0 / Double(info.total)
                let gap = 0.025
                Circle()
                    .trim(from: Double(index) * part + gap, to: Double(index + 1) * part - gap)
                    .stroke(index < info.done ? Color.brandGreen : Color(.tertiarySystemFill), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(2)
        .frame(width: 36, height: 36)
        .accessibilityHidden(true)
    }
}
#endif
