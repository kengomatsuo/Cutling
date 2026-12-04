//
//  TextDetailView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import SwiftUI
#if os(iOS)
import AppIntents
import TipKit
#endif

// MARK: - Item Detail

struct TextDetailView: View {
    /// Read through a box: on iOS 17 a pushed page changes the dismiss action and a body that read it never settled.
    @State private var dismiss = StableDismiss()
    @Environment(\.undoManager) var undoManager
    @Environment(\.scenePhase) var scenePhase
    @EnvironmentObject var store: CutlingStore
    /// This cutling's room: 10,000 characters, or what is left of the 5,000,000 across all cutlings.
    private var textLimit: Int { store.textLimit(excluding: existingItem?.id) }

    let existingItem: Cutling?
    let presentedAsSheet: Bool
    /// What the sheet opened with, so the Discard prompt asks only about what the person changed.
    private let openedName: String
    private let openedValue: String

    @State private var name: String
    /// The text came from the clipboard (a draft the Control Center control opened, or Paste from Clipboard tapped here).
    @State private var textFromClipboard: Bool
    /// Editor sessions that showed the save tip, as of opening: the tip's own count must not switch it off mid-session.
    @State private var saveTipSessionsAtOpen = UserDefaults.standard.integer(forKey: ShortcutTeaching.Key.saveTipSessions)
    @State private var saveTipCounted = false
    @AppStorage(ShortcutTeaching.Key.showSiriTips) private var showSiriTips = true
    @AppStorage(ShortcutTeaching.Key.saveTipDismissed) private var saveTipDismissed = false
    @AppStorage(ShortcutTeaching.Key.copyTipDismissed) private var copyTipDismissed = false
    /// Openings of a saved cutling's editor before this one (ShortcutTeaching.copyTipShows), counted as it appears.
    @State private var editorOpensAtOpen = UserDefaults.standard.integer(forKey: ShortcutTeaching.Key.editorOpens)
    @State private var value: String
    @State private var icon: String
    @State private var showIconPicker = false
    @State private var showLeaveTutorialAlert = false
    @State private var showLimitAlert = false
    @State private var limitAlertMessage = ""
    @State private var hasClipboardText = false
    @State private var canPaste = false
    @State private var isPasting = false
    @State private var autoDeleteEnabled: Bool
    @State private var deleteAt: Date
    @State private var pickedColor: Color
    @State private var inputTypeTriggers: Set<String>
    @State private var detectTask: Task<Void, Never>?
    @State private var titleFetchTask: Task<Void, Never>?
    @State private var isFetchingTitle = false
    @State private var isAutoDetecting = false
    /// The exact name auto-detect last wrote. Auto-detect only manages the name
    /// while it's empty or still equals this value; once the user types anything
    /// (even a reserved word like "Email"), it diverges and is left alone.
    @State private var lastAutoName: String = ""
    /// Latched true the first time the Name field is focused. While false the
    /// walkthrough auto-focuses the title; once true nothing auto-focuses it
    /// again. Resets with the view (a new create sheet / relaunch starts fresh).
    @State private var nameFocusedOnce = false
    @State private var userSetInputType: Bool
    @State private var userDidPickIcon = false
    @State private var sensitiveContentTypes: Set<SensitiveContentType> = []
    @State private var wasTruncated: Bool
    /// A rich edit was refused for passing the limit; told under the text until the person shortens it.
    @State private var limitRefused = false
    /// The limit just wrote `value` back, so the change that write causes is not judged again.
    @State private var enforcingLimit = false
    @State private var format: TextFormat
    /// Set once the user picks a format, so detection stops changing it.
    @State private var userPickedFormat: Bool
    /// Once Formatted or Code appears, the native editor stays so typing never loses focus.
    @State private var usesNativeEditor: Bool
    @State private var codeLanguage: String?
    @State private var formatTask: Task<Void, Never>?
    @AppStorage("autoDetectInputTypes") private var autoDetectInputTypes = true
    @State private var undoHandler = UndoHandler()
    /// A placeholder picked from the menu, waiting to be typed at the cursor.
    @State private var askingFieldName = false
    @State private var fieldDraftLabel = ""
    @State private var fieldDraftChoices = ""
    @State private var placeholderInsertion: String?
    @State private var showTextPage = false
    /// The native text box has the keyboard.
    @State private var boxEditing = false
    @State private var showFillInPicker = false
    @State private var pillEdit: PillEditRequest?
    @State private var pillReplacement: PillReplacement?
    /// Suggested Blanks: values found in the text, the offer hidden for good, and the tasks that look.
    @State private var blankChips: [BlankChip] = []
    @State private var blanksHiddenNow = false
    @State private var blanksTask: Task<Void, Never>?
    /// Apple's model's name and icon for the text, grey in the empty Name field until the person types one.
    @State private var suggestedName: String?
    @State private var senseTask: Task<Void, Never>?
    /// Suggest for Words: the person's changes, folded, written on Save with the rest.
    @ObservedObject private var wordsLive = CutlingWordsLive.shared
    @State private var wordsAdded: [String] = []
    @State private var wordsRemoved: [String] = []

    /// Lets the Name field's Return key move focus to the Text field.
    private enum Field: Hashable { case name, value }
    @FocusState private var focusedField: Field?
    #if os(macOS)
    /// Cancel and Esc set this so closing the window writes nothing.
    @State private var discarding = false
    @State private var showSuggest = false
    #endif

    #if os(iOS)
    private let editorNameTip = EditorNameTip()
    private let editorTextTip = EditorTextTip()
    #if os(iOS)
    #endif
    private let editorSaveTip = EditorSaveTip()
    private let editorBackTip = EditorBackTip()
    private let editorDeleteTip = EditorDeleteTip()
    #endif

    init(
        item: Cutling?,
        initialName: String = "",
        initialValue: String = "",
        initialIcon: String? = nil,
        initialColor: String? = nil,
        initialTriggers: [String] = [],
        initialExpiresAt: Date? = nil,
        initialWasTruncated: Bool = false,
        initialFormat: TextFormat? = nil,
        initialFromClipboard: Bool = false,
        presentedAsSheet: Bool = true
    ) {
        _textFromClipboard = State(initialValue: initialFromClipboard)
        self.existingItem = item
        self.presentedAsSheet = presentedAsSheet
        _name = State(initialValue: item?.name ?? initialName)
        _value = State(initialValue: item?.value ?? initialValue)
        openedName = item?.name ?? initialName
        openedValue = item?.value ?? initialValue
        _icon = State(initialValue: item?.icon ?? initialIcon ?? "document")
        let resolvedExpiresAt = item?.expiresAt ?? initialExpiresAt
        _autoDeleteEnabled = State(initialValue: resolvedExpiresAt != nil)
        _deleteAt = State(initialValue: resolvedExpiresAt ?? Date().addingTimeInterval(86400))
        let resolvedColor: Color = {
            if let item { return item.tintColor }
            if let initialColor, let parsed = Cutling.color(fromHex: initialColor) { return parsed }
            if let initialColor, let palette = Cutling.palette[initialColor] { return palette }
            return Cutling.defaultTint
        }()
        _pickedColor = State(initialValue: resolvedColor)
        _inputTypeTriggers = State(initialValue: Set(item?.inputTypeTriggers ?? initialTriggers))
        _userSetInputType = State(initialValue: item?.userSetInputType ?? false)
        // When editing an existing cutling, treat the saved icon as user-chosen.
        // Also treat as user-chosen if an explicit initial icon was supplied
        // (e.g. dropped from another cutling) so auto-detect doesn't override it.
        _userDidPickIcon = State(initialValue: item != nil || initialIcon != nil)
        _wasTruncated = State(initialValue: initialWasTruncated)
        _format = State(initialValue: item?.textFormat ?? initialFormat ?? .plain)
        // Cutlings saved before formats existed still get detected.
        _userPickedFormat = State(initialValue: item?.format != nil || initialFormat != nil)
        // The native editor draws fill-ins as pills (FillInPills.swift); the plain one would show their braces.
        _usesNativeEditor = State(initialValue: (item?.textFormat ?? initialFormat ?? .plain) != .plain
            || (item?.value.contains(Placeholders.marker) ?? false))
    }

    /// The text a reader sees; Rich markers don't count toward the limit.
    private var visibleText: String {
        format == .rich ? RichText.plainText(value) : value
    }

    /// nil keeps a legacy Plain cutling untouched; any change is written explicitly.
    private var formatToSave: TextFormat? {
        // Code typed by hand is caught at save, so the editor never swaps mid-typing.
        if format == .plain, !userPickedFormat, CodeDetector.ruleVerdict(value) == true { return .code }
        return format == .plain && existingItem?.format == nil ? nil : format
    }

    var isEditing: Bool { existingItem != nil }

    #if os(iOS)
    /// `rules.saveTip` (ShortcutTeaching.saveTipShows): under the Text section once the text came from the clipboard.
    private var saveTipShows: Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "SIRI_TIP") == "save", !isEditing { return !saveTipDismissed }
        #endif
        return ShortcutTeaching.saveTipShows(
            siriTips: showSiriTips, dismissed: saveTipDismissed,
            addRunCount: ShortcutTeaching.addFromClipboardRunCount(), sessions: saveTipSessionsAtOpen,
            textFromClipboard: textFromClipboard, isNewTextEditor: !isEditing,
            walkthroughActive: TutorialCoordinator.shared.isActive)
    }

    /// `rules.copyTip`: on a saved cutling, Apple's tip with its own saved name in the phrase.
    private var copyTipShows: Bool {
        guard let item = existingItem else { return false }
        return ShortcutTeaching.copyTipShows(
            siriTips: showSiriTips, dismissed: copyTipDismissed,
            copyRunCount: ShortcutTeaching.copyCutlingRunCount(), editorOpens: editorOpensAtOpen + 1,
            isSavedCutling: true, hasName: !item.name.isEmpty,
            walkthroughActive: TutorialCoordinator.shared.isActive)
    }

    private var copyTipIntent: OpenCutlingByIDIntent? {
        guard let item = existingItem else { return nil }
        let intent = OpenCutlingByIDIntent()
        intent.target = CutlingAppEntity(id: item.id, name: item.name)
        return intent
    }

    /// The tip counts once per editor session, the first time it is on screen.
    private func countSaveTipSession() {
        guard saveTipShows, !saveTipCounted else { return }
        saveTipCounted = true
        UserDefaults.standard.set(saveTipSessionsAtOpen + 1, forKey: ShortcutTeaching.Key.saveTipSessions)
    }
    #endif

    /// What Save keeps as the name: the person's, or the one Apple's model suggested.
    private var savedName: String { name.isEmpty ? (suggestedName ?? "") : name }
    private var canSave: Bool { !savedName.isEmpty && !value.isEmpty }
    /// The new-cutling sheet holds something the person changed from what it opened with (a paste, a drop, Continue after
    /// unlocking), so closing would throw their work away. A name auto-detect wrote is not theirs.
    private var holdsInput: Bool {
        value != openedValue || (name != openedName && name != lastAutoName)
    }
    /// What the sheet holds, kept if iOS ends Cutling while it is in the background.
    private func unsentDraft() -> NewCutlingDraft {
        NewCutlingDraft(kind: .text, name: name, text: value, icon: userDidPickIcon ? icon : nil,
                        color: Cutling.hexString(from: pickedColor),
                        inputTypeTriggers: inputTypeTriggers.isEmpty ? nil : Array(inputTypeTriggers),
                        expiresAt: autoDeleteEnabled ? deleteAt : nil, format: userPickedFormat ? format : nil)
    }
    private var namePrompt: Text { suggestedName.map { Text(verbatim: $0) } ?? Text("e.g. Email") }

    /// The cutling has every keyword it may keep (`CutlingWords.maxAddedWords`).
    private var keywordsFull: Bool { shownWords.count >= CutlingWords.maxAddedWords }
    private var wordsEntry: CutlingWordEntry? { existingItem.flatMap { wordsLive.entries[$0.id] } }
    private var shownWords: [String] {
        (wordsEntry?.shown ?? []).filter { !wordsRemoved.contains(CutlingWords.fold($0)) } + wordsAdded
    }
    /// Apple's model's words not yet kept or dismissed here.
    private var suggestedWords: [String] {
        let taken = Set((wordsAdded + wordsRemoved).map(CutlingWords.fold))
        return (wordsEntry?.suggested ?? []).filter { !taken.contains(CutlingWords.fold($0)) }
    }
    /// Apple's model has yet to read this cutling's saved text (it reads a few seconds after a save, on Apple Intelligence
    /// devices, in the languages it knows; never sensitive text).
    private var wordsPending: Bool {
        guard let item = existingItem, item.kind == .text, CutlingSense.supports(item.plainValue),
              SensitiveContentType.detect(in: item.plainValue).isEmpty else { return false }
        return wordsEntry?.modelFor != CutlingSense.fingerprint(item.plainValue)
    }
    private var blanksOffered: Bool { FillIns.isOn && format != .code && !blanksHiddenNow && wordsEntry?.blanksDismissed != true }
    private var visibleBlankChips: [BlankChip] { blanksOffered ? blankChips.filter { value.contains($0.text) } : [] }

    var body: some View { page.readsDismiss(into: dismiss) }

    @ViewBuilder private var page: some View {
        #if os(macOS)
        if presentedAsSheet {
            // The Mac's windows: closing writes nothing, Save and ⌘S do (MW-5).
            macContent
                .toolbar { undoRedoToolbarContent }
        } else {
            macContent
                .toolbar {
                    undoRedoToolbarContent
                }
                .onDisappear {
                    undoHandler.closeAllGroups()
                    if !discarding { autoSave(); deleteIfEmptied() }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase != .active {
                        autoSave()
                    }
                }
        }
        #endif
        #if os(iOS)
        if presentedAsSheet {
            NavigationStack {
                formContent
                    .newCutlingSheetGuard(holdsInput: holdsInput, holdsStill: tutorialGuardsDismiss || showTextPage,
                                          canSave: canSave, save: saveAndDismiss, draft: unsentDraft)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            NewCutlingCloseButton(holdsInput: holdsInput, intercept: {
                                guard tutorialGuardsDismiss else { return false }
                                showLeaveTutorialAlert = true
                                return true
                            }, close: { dismiss() })
                        }
                        compactUndoToolbarContent
                        ToolbarItem(placement: .confirmationAction) {
                            if #available(iOS 26, *) {
                                Button {
                                    saveAndDismiss()
                                } label: {
                                    Image(systemName: "checkmark")
                                }
                                .buttonStyle(.borderedProminent).tint(.brandGreen)
                                .accessibilityLabel("Save")
                                .disabled(!canSave)
                                .popoverTip(editorSaveTip, arrowEdge: .top)
                            } else {
                                Button("Done") {
                                    saveAndDismiss()
                                }
                                .disabled(!canSave)
                                .popoverTip(editorSaveTip, arrowEdge: .top)
                            }
                        }
                    }
                    .tutorialHUD(.editor)
            }
        } else {
            formContent
                .navigationBarBackButtonHidden(tutorialInterceptsBack)
                .toolbar {
                    undoRedoToolbarContent
                    tutorialBackToolbarContent
                }
                .tutorialHUD(.editor)
                .onWillDisappear {
                    undoHandler.closeAllGroups()
                    autoSave()
                }
                // Only once the editor has really left, never when the Text page is pushed or a swipe back is let go.
                .onPopped(deleteIfEmptied)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase != .active {
                        autoSave()
                    }
                }
        }
        #endif
    }

    // MARK: - Undo/Redo Toolbar

    @ToolbarContentBuilder
    private var compactUndoToolbarContent: some ToolbarContent {
        #if os(iOS)
        ToolbarItem {
            if undoManager?.canRedo == true {
                Menu {
                    Button {
                        undoManager?.undo()
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(undoManager?.canUndo != true)

                    Button {
                        undoManager?.redo()
                    } label: {
                        Label("Redo", systemImage: "arrow.uturn.forward")
                    }
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
            } else {
                Button {
                    undoManager?.undo()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .disabled(undoManager?.canUndo != true)
            }
        }
        #endif
        #if os(macOS)
        undoRedoToolbarContent
        #endif
    }

    @ToolbarContentBuilder
    private var undoRedoToolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Button {
                undoManager?.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(undoManager?.canUndo != true)

            Button {
                undoManager?.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(undoManager?.canRedo != true)
        }
    }

    /// The limit rules, the auto-detection schedule and the paste bookkeeping that follow every change of the text.
    private func valueChanged(from oldValue: String, to newValue: String) {
        // The limit's own write back: already judged.
        if enforcingLimit { enforcingLimit = false; return }
        if format == .rich {
            // Cutting Markdown mid-marker would garble it, so refuse the edit, and say so.
            if RichText.plainText(newValue).count > textLimit
                || newValue.count > RichText.maxStoredLength {
                enforcingLimit = true
                limitRefused = true
                value = oldValue
                return
            }
        } else if newValue.count > textLimit {
            enforcingLimit = true
            value = String(newValue.prefix(textLimit))
            wasTruncated = true
            limitRefused = false
            runAutoDetectNow()
            return
        }
        if newValue.count < oldValue.count { limitRefused = false }
        if wasTruncated && newValue != oldValue {
            wasTruncated = false
        }
        let isLargeChange = abs(newValue.count - oldValue.count) > 1
        if isPasting || isLargeChange {
            runAutoDetectNow()
        } else {
            scheduleAutoDetect()
        }
        if isPasting {
            isPasting = false
        } else if hasClipboardText {
            canPaste = true
        }
        scheduleBlankSuggestions()
        scheduleSuggestedName()
    }

    // MARK: - Mac layout

    #if os(macOS)
    /// The Mac's editor: one window, nothing scrolls but the text. The tile and name on top, the text in the middle with
    /// its strip, the options, and the foot (docs/plans/mac-windows, MW-5). It reads the same state `formContent` does.
    private var macContent: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                MacIconTileButton(icon: undoHandler.binding($icon, actionName: String(localized: "Change Icon")),
                                  color: undoHandler.binding($pickedColor, actionName: String(localized: "Change Color")),
                                  onPickedIcon: { userDidPickIcon = true })
                nameField
            }
            textCard
            VStack(alignment: .leading, spacing: 6) {
                SensitiveContentWarning(types: sensitiveContentTypes)
                if wasTruncated {
                    Label("Trimmed to fit \(textLimit) characters", systemImage: "scissors")
                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                } else if limitRefused {
                    Label("Each text cutling can hold up to \(textLimit) characters.", systemImage: "exclamationmark.circle")
                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            optionsCard
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .safeAreaInset(edge: .bottom, spacing: 0) { foot }
        .frame(minWidth: 420, idealWidth: 460, minHeight: 480, idealHeight: 596)
        .accessibilityIdentifier("detailView")
        .limitAlert(isPresented: $showLimitAlert, message: limitAlertMessage, retry: saveAndDismiss)
        .onAppear {
            checkClipboard()
            canPaste = hasClipboardText
            #if os(iOS)
            countSaveTipSession()
            if isEditing { UserDefaults.standard.set(editorOpensAtOpen + 1, forKey: ShortcutTeaching.Key.editorOpens) }
            #endif
            if !value.isEmpty && !isEditing { scheduleAutoDetect() }
            scheduleBlankSuggestions()
            scheduleSuggestedName()
            if !value.isEmpty { sensitiveContentTypes = SensitiveContentType.detect(in: visibleText) }
            if !value.isEmpty, format == .code || (!userPickedFormat && format != .rich) { detectCodeFormat() }
        }
        .onChange(of: undoManager, initial: true) { _, newValue in undoHandler.undoManager = newValue }
        .onDisappear {
            undoHandler.closeAllGroups()
            undoManager?.removeAllActions()
        }
        #if DEBUG
        // `-SNAPSHOT_POPOVER ask|all`: the Ask Each Time form or All Variables open under Add Variable, for a capture (a menu's
        // items cannot be pressed through Accessibility).
        .task {
            guard CutlingStore.isMacSnapshotMode, let at = ProcessInfo.processInfo.arguments.firstIndex(of: "-SNAPSHOT_POPOVER"),
                  ProcessInfo.processInfo.arguments.indices.contains(at + 1) else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if ProcessInfo.processInfo.arguments[at + 1] == "all" { showFillInPicker = true } else { pillEdit = .newChoice() }
        }
        #endif
        .navigationTitle(isEditing ? "Edit Cutling" : "New Text Cutling")
        .background {
            // ⌘S and ⌘Return save from either field; Esc cancels.
            Group {
                Button("") { if canSave { saveAndDismiss() } }.keyboardShortcut("s", modifiers: .command)
                Button("") { if canSave { saveAndDismiss() } }.keyboardShortcut(.return, modifiers: .command)
            }
            .opacity(0).frame(width: 0, height: 0).allowsHitTesting(false)
        }
    }

    /// A blank or choice in the Ask Each Time form; a date or time in the iPhone's own editor form.
    @ViewBuilder
    private func macPillEditor(_ request: PillEditRequest) -> some View {
        let save: (FillInEdit) -> Void = { edit in
            if let range = request.range { pillReplacement = PillReplacement(range: range, token: edit.token) } else { insertPlaceholder(edit.insertion) }
        }
        if case .blank = request.edit {
            MacAskEachTimePopover(initial: request.edit, onSave: save, close: { pillEdit = nil })
        } else {
            NavigationStack {
                FillInEditorView(initial: request.edit, showsCancel: true, onSave: save)
            }
            .frame(width: 380, height: 480)
        }
    }

    private var nameField: some View {
        HStack(spacing: 6) {
            TextField("Name", text: undoHandler.binding($name, actionName: String(localized: "Change Name")), prompt: namePrompt)
                .textFieldStyle(.plain)
                .font(.system(size: 17, weight: .semibold))
                .focused($focusedField, equals: .name)
                .onSubmit { handleNameSubmit() }
            if isFetchingTitle { ProgressView().controlSize(.small) }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            if focusedField == .name {
                RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(MacDesign.Palette.focus, lineWidth: 3)
            }
        }
    }

    private var textCard: some View {
        VStack(spacing: 0) {
            textEditor
                .onChange(of: value) { oldValue, newValue in valueChanged(from: oldValue, to: newValue) }
                .font(format == .code ? .system(size: 12, design: .monospaced) : .system(size: 13))
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !visibleBlankChips.isEmpty {
                Rectangle().fill(MacPickerStyle.Palette.separator).frame(height: MacPickerStyle.hairline)
                SuggestedBlanksStrip(chips: visibleBlankChips, inline: true, pick: makeBlank, hide: hideBlanks)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 4) {
                if format != .code, FillIns.isOn {
                    placeholderMenu
                        .menuStyle(.button).menuIndicator(.hidden).buttonStyle(.plain)
                        .padding(.horizontal, 9).frame(height: 26)
                        .background(MacDesign.Palette.button, in: Capsule())
                        .font(.system(size: 12, weight: .medium))
                        .fixedSize()
                        .popover(isPresented: $showFillInPicker, arrowEdge: .bottom) {
                            MacVariablesPopover(onInsert: { insertPlaceholder($0) },
                                                onEdit: { request in DispatchQueue.main.async { pillEdit = request } },
                                                close: { showFillInPicker = false })
                        }
                        .popover(item: $pillEdit, arrowEdge: .bottom) { request in
                            macPillEditor(request)
                        }
                }
                Button { pasteFromClipboard() } label: {
                    Label("Paste", systemImage: "doc.on.clipboard")
                        .padding(.horizontal, 9).frame(height: 26)
                        .background(MacDesign.Palette.button, in: Capsule())
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.plain)
                .disabled(!canPaste)
                .help("Paste from Clipboard")
                Spacer(minLength: 8)
                formatChip.font(.system(size: 12))
                let near = visibleText.count > textLimit - 500
                Text("\(visibleText.count) / \(textLimit)")
                    .font(.system(size: 12, weight: near ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(near ? MacDesign.Palette.warnText : MacPickerStyle.Palette.secondary)
                    .padding(.horizontal, 6)
            }
            .padding(.horizontal, 6)
            .frame(height: 38)
        }
        .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(MacPickerStyle.Palette.separator, lineWidth: MacPickerStyle.hairline))
    }

    private var optionsCard: some View {
        SettingsCard {
            if CutlingWords.enabled {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsRow(title: "Keywords", desc: keywordsFull
                                ? Text("A cutling holds up to \(CutlingWords.maxAddedWords) keywords. Remove one to add another.")
                                : Text("Type one of these and this cutling comes first."))
                    WordChips(words: shownWords, compact: true, isFull: keywordsFull, add: addWord, remove: removeWord)
                        .padding(.horizontal, 14).padding(.bottom, 9)
                    SuggestedWordChips(words: suggestedWords, pending: wordsPending, compact: true, keep: addWord, dismiss: removeWord)
                        .padding(.horizontal, 14).padding(.bottom, 9)
                }
            }
            SettingsRow(title: "Suggest for Input Types", desc: Text("When you focus a text field of a matching type, this cutling will appear at the top of the keyboard.")) {
                Button { showSuggest = true } label: {
                    HStack(spacing: 4) {
                        let picked = InputTypeCategory.allCases.filter { !$0.triggerKeys.isDisjoint(with: inputTypeTriggers) }
                        if picked.isEmpty {
                            Text("None").foregroundStyle(.secondary)
                        } else {
                            ForEach(picked) { category in
                                Text(category.displayName)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .padding(.horizontal, 8).frame(height: 20)
                                    .background(MacPickerStyle.Palette.pill, in: Capsule())
                            }
                        }
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .font(.system(size: 13))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("suggestTypes")
                .popover(isPresented: $showSuggest, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(InputTypeCategory.allCases) { category in
                            let isOn = !category.triggerKeys.isDisjoint(with: inputTypeTriggers)
                            Button {
                                // Any manual tick locks the cutling's input types, so the store's rescan skips it.
                                userSetInputType = true
                                if isOn { inputTypeTriggers.subtract(category.triggerKeys) } else { inputTypeTriggers.formUnion(category.triggerKeys) }
                            } label: {
                                HStack {
                                    Label(category.displayName, systemImage: category.icon)
                                    Spacer(minLength: 12)
                                    if isOn { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(MacPickerStyle.Palette.accentText) }
                                }
                                .frame(height: 30).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12).frame(width: 232)
                }
            }
            SettingsRow(title: "Auto-Delete", desc: autoDeleteEnabled ? Text("This cutling will be automatically deleted at the selected date and time.") : nil) {
                HStack(spacing: 8) {
                    if autoDeleteEnabled {
                        DatePicker("Delete At", selection: undoHandler.binding($deleteAt, actionName: String(localized: "Change Expiration")),
                                   in: Date()..., displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                    }
                    Toggle("", isOn: undoHandler.binding($autoDeleteEnabled, actionName: String(localized: "Change Expiration")))
                        .labelsHidden().toggleStyle(.switch)
                }
            }
        }
    }

    private var foot: some View {
        HStack(spacing: 8) {
            if isEditing {
                Button("Delete Cutling") {
                    if let item = existingItem { store.delete(item) }
                    discarding = true
                    dismiss()
                }
                .buttonStyle(.plain)
                .font(.system(size: 13))
                .foregroundStyle(MacDesign.Palette.dangerText)
            }
            Spacer()
            Button("Cancel") {
                discarding = true
                dismiss()
            }
            .macButton()
            .keyboardShortcut(.cancelAction)
            Button("Save") { saveAndDismiss() }
                .macButton(prominent: true)
                .disabled(!canSave)
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
    }
    #endif

    // MARK: - Form Content

    private var formContent: some View {
        ScrollViewReader { proxy in
        Form {
            #if os(iOS)
            // Edit step: the back tip is shown inline at the top (anchoring a
            // popover to the system Back button isn't reliable).
            if isEditing {
                TipView(editorBackTip)
                    .listRowBackground(Color.clear)
            }
            #endif
            Section {
                TextField("", text: undoHandler.binding($name, actionName: String(localized: "Change Name")), prompt: namePrompt)
                    .accessibilityLabel("Name")
                    .focused($focusedField, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { handleNameSubmit() }
                    #if os(iOS)
                    .popoverTip(editorNameTip, arrowEdge: .top)
                    #endif
            } header: {
                HStack(spacing: 6) {
                    Text("Name")
                    if isFetchingTitle {
                        ProgressView()
                            .controlSize(.mini)
                    }
                }
            }
            // Icon and colour are one choice, as in Shortcuts: the row shows the icon on its colour and opens Choose Icon.
            Section {
                Button {
                    showIconPicker = true
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(pickedColor.gradient)
                            .frame(width: 36, height: 36)
                            .overlay(Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundStyle(.white))
                        Text("Choose Icon")
                        Spacer()
                        #if os(iOS)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        #endif
                    }
                }
                .foregroundStyle(.primary)
                .accessibilityIdentifier("chooseIconRow")
            }
            SensitiveContentWarning(types: sensitiveContentTypes)
            Section {
                textBox
                    .fillInSheets(picker: $showFillInPicker, editing: $pillEdit,
                                  insert: { insertPlaceholder($0) },
                                  replace: { pillReplacement = PillReplacement(range: $0, token: $1) })
                    // A new fill-in field: its name, and choices when it has some.
                    .alert("Fill-in Field", isPresented: $askingFieldName) {
                        TextField("Name", text: $fieldDraftLabel)
                        TextField("Choices (optional)", text: $fieldDraftChoices)
                        Button("Cancel", role: .cancel) {}
                        Button("Done") { insertDraftField() }
                    } message: {
                        Text("Separate choices with commas.")
                    }
                    #if os(iOS)
                    .id("tutorialTextSection")
                    .popoverTip(editorTextTip, arrowEdge: .top)
                    #endif
                    .onChange(of: value) { oldValue, newValue in valueChanged(from: oldValue, to: newValue) }

                #if os(macOS)
                // On the Mac both sit in one row right under the text, where every Mac snippet editor keeps its insert control.
                HStack {
                    pasteButton
                    if format != .code, FillIns.isOn {
                        placeholderMenu
                            .menuStyle(.button)
                            .buttonStyle(.bordered)
                            .menuIndicator(.visible)
                            .tint(.primary)
                            .fixedSize()
                    }
                    Spacer()
                }
                #else
                if !visibleBlankChips.isEmpty {
                    SuggestedBlanksStrip(chips: visibleBlankChips, pick: makeBlank, hide: hideBlanks)
                        .padding(.vertical, 4)
                }
                pasteButton
                #endif
            } header: {
                Text("Text")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if wasTruncated {
                        HStack(spacing: 4) {
                            Image(systemName: "scissors")
                            Text("Trimmed to fit \(textLimit) characters")
                        }
                        .foregroundStyle(.orange)
                    } else if limitRefused {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle")
                            Text("Each text cutling can hold up to \(textLimit) characters.")
                        }
                        .foregroundStyle(.orange)
                    }
                    HStack {
                        Text("\(visibleText.count) / \(textLimit)")
                            .foregroundStyle(visibleText.count > textLimit - 500 ? .orange : .secondary)
                        Spacer()
                        formatChip
                    }
                }
                .font(.caption)
            }
            #if os(iOS)
            if saveTipShows {
                Section {
                    SiriTipView(intent: AddFromClipboardIntent(), isVisible: Binding(
                        get: { !saveTipDismissed },
                        set: { if !$0 { saveTipDismissed = true } }
                    ))
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("saveSiriTip")
                } footer: {
                    Text("Or swipe down on the Home Screen and type Cutling.")
                }
            }
            if copyTipShows, let intent = copyTipIntent {
                Section {
                    SiriTipView(intent: intent, isVisible: Binding(
                        get: { !copyTipDismissed },
                        set: { if !$0 { copyTipDismissed = true } }
                    ))
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("copySiriTip")
                } footer: {
                    Text("Or swipe down on the Home Screen and type its name.")
                }
            }
            #endif
            if CutlingWords.enabled {
                // Keywords as tokens with one field, as Photos keeps a photo's keywords and Reminders a reminder's tags;
                // what Apple's model suggests waits under them until kept.
                Section {
                    WordChips(words: shownWords, rowPadding: WordChips.listRowPadding, isFull: keywordsFull, add: addWord, remove: removeWord)
                        .listRowInsets(WordChips.rowInsets)
                    // Apple Intelligence's row under the keywords its suggestions would join: its mark stays, its text blurs
                    // from "Finding keywords…" to "Suggested", and the pills fade in beneath as the row grows.
                    if wordsPending || !suggestedWords.isEmpty {
                        SuggestedWordChips(words: suggestedWords, pending: wordsPending, inList: true, keep: addWord, dismiss: removeWord)
                            .listRowInsets(WordChips.suggestionsInsets)
                    }
                } header: {
                    Text("Keywords")
                } footer: {
                    if keywordsFull {
                        Text("A cutling holds up to \(CutlingWords.maxAddedWords) keywords. Remove one to add another.")
                    } else {
                        Text("Type one of these and this cutling comes first.")
                    }
                }
            }
            InputTypePickerSection(selectedTriggers: undoHandler.binding($inputTypeTriggers, actionName: String(localized: "Change Input Types")), userSetInputType: $userSetInputType)
            ExpirationPickerSection(autoDeleteEnabled: undoHandler.binding($autoDeleteEnabled, actionName: String(localized: "Change Expiration")), deleteAt: undoHandler.binding($deleteAt, actionName: String(localized: "Change Expiration")))

            if isEditing {
                Section {
                    Button("Delete Cutling", role: .destructive) {
                        if let item = existingItem {
                            store.delete(item)
                        }
                        dismiss()
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .id("tutorialDeleteButton")
                    #if os(iOS)
                    .popoverTip(editorDeleteTip, arrowEdge: .bottom)
                    #endif
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .formStyle(.grouped)
        // Apple's model answers outside any animation: the keywords' row grows into its suggestions instead of jumping.
        .animation(.snappy(duration: 0.3), value: suggestedWords)
        .animation(.snappy(duration: 0.3), value: wordsPending)
        .navigationTitle(isEditing ? "Edit" : "New")
        .accessibilityIdentifier("detailView")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showTextPage) {
            TextPageView(text: undoHandler.binding($value, actionName: String(localized: "Change Text")),
                         format: $format, count: visibleText.count, limit: textLimit)
                // A drag in the text pulls the keyboard down and scrolls, as in Notes; it never pulls the whole editor
                // sheet away (a flick down at the top of the text did): the form's `interactiveDismissDisabled` above holds
                // the sheet while this page is open. None here: on a pushed page the modifier also stops the edge swipe back.
        }
        #endif
        .sheet(isPresented: $showIconPicker, onDismiss: { userDidPickIcon = true }) {
            IconPickerView(selectedIcon: undoHandler.binding($icon, actionName: String(localized: "Change Icon")),
                           color: undoHandler.binding($pickedColor, actionName: String(localized: "Change Color")))
        }
        .limitAlert(isPresented: $showLimitAlert, message: limitAlertMessage, retry: saveAndDismiss)
        .onAppear {
            checkClipboard()
            canPaste = hasClipboardText
            if !value.isEmpty && !isEditing {
                scheduleAutoDetect()
            }
            scheduleBlankSuggestions()
            scheduleSuggestedName()
            if !value.isEmpty {
                sensitiveContentTypes = SensitiveContentType.detect(in: visibleText)
            }
            // Detect undecided text; for Code, this also fetches the language name.
            if !value.isEmpty, format == .code || (!userPickedFormat && format != .rich) {
                detectCodeFormat()
            }
        }
        .onChange(of: undoManager, initial: true) { _, newValue in
            undoHandler.undoManager = newValue
        }
        .onDisappear {
            undoHandler.closeAllGroups()
            undoManager?.removeAllActions()
        }
        #if os(iOS)
        .alert("Leave Tutorial?", isPresented: $showLeaveTutorialAlert) {
            Button("Leave", role: .destructive) {
                TutorialCoordinator.shared.skip()
                dismiss()
            }
            Button("Continue Tutorial", role: .cancel) {
                TutorialCoordinator.shared.resumeEditorTips()
            }
        } message: {
            Text("You can restart it anytime from How to Use Cutling in the keyboard settings.")
        }
        // Only reveal the tip once the zoom transition (and any scroll) settles.
        .onAppear { revealEditorTip(proxy) }
        // The walkthrough's bar rides above the keyboard; once the box has the keyboard the page lifts the box above the
        // bar, which otherwise sat over it and hid what was typed (seen on the iPhone).
        .onChange(of: boxEditing) { _, editing in
            guard editing, TutorialCoordinator.shared.isActive else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))   // the keyboard's rise
                withAnimation(.smooth) { proxy.scrollTo("tutorialTextSection", anchor: .top) }
            }
        }
        .onChange(of: TutorialCoordinator.shared.step) { oldStep, newStep in
            focusForTutorialStep()
            // The blank's sheet is still leaving when its Done moves the walkthrough to Save, and iOS before 26 drops a popover
            // asked for then and never asks again: once the sheet has gone, the Save tip is shown afresh.
            if oldStep == .createFillIn, newStep == .createSave, !isEditing {
                if #unavailable(iOS 26) {
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.7))
                        TutorialCoordinator.shared.resumeEditorTips()
                    }
                }
            }
            // Same-sheet create transition (name → value) has no new appearance,
            // so show the text tip right away — but only if nothing is focused.
            // Presenting a popover while the user is in a field resigns first
            // responder and eats their keystrokes; once they put the keyboard
            // down, `editorFocusChanged` anchors it instead.
            if newStep == .createSave, !isEditing, focusedField == nil {
                TutorialCoordinator.shared.showEditorTipForCurrentStep()
            }
            // The fill-in step's instruction sits in the HUD above the keyboard, which then covers
            // the text box; the keyboard goes down so the box shows, and a tap in it brings the
            // keyboard back with Ask Each Time on its bar.
            if newStep == .createFillIn, !isEditing { focusedField = nil }
        }
        // Advance the name step however the user leaves the field (Return, tap
        // elsewhere, keyboard dismiss), not only on Return.
        .onChange(of: focusedField) { oldValue, newValue in
            let t = TutorialCoordinator.shared
            // Popovers may only move while nothing is focused.
            t.editorFocusChanged(focused: newValue != nil, nameEmpty: name.isEmpty, valueEmpty: value.isEmpty)
            if oldValue == .name, newValue != .name, !name.isEmpty,
               t.isActive, t.step == .createName {
                t.advance(from: .createName)
            }
            // First time the title gets focused, latch it done so nothing ever
            // auto-focuses it again.
            if newValue == .name, t.isActive, !isEditing {
                nameFocusedOnce = true
            }
        }
        // Typing dismisses the current field's tip; it (or the next one) shows
        // again after a 2s pause.
        .onChange(of: name) { _, _ in
            TutorialCoordinator.shared.editorTypingChanged(nameEmpty: name.isEmpty, valueEmpty: value.isEmpty)
        }
        .onChange(of: value) { _, _ in
            TutorialCoordinator.shared.editorTypingChanged(nameEmpty: name.isEmpty, valueEmpty: value.isEmpty)
        }
        #endif
        }
    }

    #if os(iOS)
    /// Focuses only the Name field at the start of create (so Return flows to
    /// the text field). The value/edit steps just show the tip — no auto-focus.
    private func focusForTutorialStep() {
        guard TutorialCoordinator.shared.isActive else { return }
        // Auto-focus the title only until it's been focused once.
        if TutorialCoordinator.shared.step == .createName, !isEditing, !nameFocusedOnce {
            focusedField = .name
        }
    }

    /// While the walkthrough is creating a cutling, backing out of the sheet
    /// asks for confirmation (and leaves the tutorial) instead of being blocked.
    /// Interactive swipe-dismiss stays disabled so the deliberate Cancel button
    /// is the single, explicit escape hatch.
    private var tutorialGuardsDismiss: Bool {
        !isEditing && TutorialCoordinator.shared.isActive
    }

    #if os(iOS)
    /// During the walkthrough's delete step the pushed editor swaps its system
    /// Back button for a custom one, so Back steps the walkthrough back to the ⋯
    /// button instead of stranding it on an empty editor. The edit step keeps the
    /// normal Back: the user may leave freely, edited or not.
    private var tutorialInterceptsBack: Bool {
        guard isEditing, TutorialCoordinator.shared.isActive else { return false }
        return TutorialCoordinator.shared.step == .deleteConfirm
    }

    @ToolbarContentBuilder
    private var tutorialBackToolbarContent: some ToolbarContent {
        if tutorialInterceptsBack {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    handleTutorialBack()
                } label: {
                    Label("Back", systemImage: "chevron.backward")
                        .labelStyle(.titleAndIcon)
                }
            }
        }
    }

    /// Handles the custom Back button during the walkthrough's delete step.
    private func handleTutorialBack() {
        // Backing out of delete without deleting: re-point at the card so the
        // walkthrough can't get stuck on an empty editor screen.
        if TutorialCoordinator.shared.step == .deleteConfirm {
            TutorialCoordinator.shared.reset(to: .deleteOpen)
        }
        dismiss()
    }
    #endif

    /// Reveal the editor tip only after the zoom transition (and, for the
    /// delete step, the scroll to the button) has fully finished.
    private func revealEditorTip(_ proxy: ScrollViewProxy) {
        guard TutorialCoordinator.shared.isActive else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.5))      // zoom / sheet transition
            guard TutorialCoordinator.shared.isActive else { return }
            focusForTutorialStep()
            if TutorialCoordinator.shared.step == .deleteConfirm {
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo("tutorialDeleteButton", anchor: .center)
                }
                try? await Task.sleep(for: .seconds(0.45)) // wait for the scroll
                guard TutorialCoordinator.shared.step == .deleteConfirm else { return }
            }
            TutorialCoordinator.shared.showEditorTipForCurrentStep()
        }
    }
    #endif

    /// Return on the Name field jumps to the Text field (rather than just
    /// dismissing the keyboard), and advances the walkthrough's name step.
    private func handleNameSubmit() {
        focusedField = .value
        #if os(iOS)
        // Nothing written yet: Return goes on to the text, which is its own page.
        if value.isEmpty, !TutorialCoordinator.shared.isActive { showTextPage = true }
        if !isEditing, !name.isEmpty {
            TutorialCoordinator.shared.advance(from: .createName)
        }
        #endif
    }

    // MARK: - Save Helpers

    private func saveAndDismiss() {
        if let existing = existingItem {
            var updated = existing
            updated.name = savedName
            updated.value = value
            updated.icon = icon
            updated.expiresAt = autoDeleteEnabled ? deleteAt : nil
            updated.color = Cutling.hexString(from: pickedColor)
            updated.inputTypeTriggers = inputTypeTriggers.isEmpty ? nil : Array(inputTypeTriggers)
            updated.userSetInputType = userSetInputType
            updated.format = formatToSave
            store.update(updated)
            writeWordEntry(for: updated.id)
            postMacSaveNotification()
            dismiss()
        } else {
            let canAdd = store.canAdd(.text)
            if canAdd.allowed {
                let new = Cutling(
                    name: savedName,
                    value: value,
                    icon: icon,
                    expiresAt: autoDeleteEnabled ? deleteAt : nil,
                    color: Cutling.hexString(from: pickedColor),
                    inputTypeTriggers: inputTypeTriggers.isEmpty ? nil : Array(inputTypeTriggers),
                    userSetInputType: userSetInputType,
                    format: formatToSave
                )
                store.add(new)
                writeWordEntry(for: new.id)
                postMacSaveNotification()
                dismiss()
            } else {
                limitAlertMessage = canAdd.reason ?? String(localized: "Cannot add more text cutlings.")
                showLimitAlert = true
            }
        }
    }

    private func postMacSaveNotification() {
        #if os(macOS)
        NotificationCenter.default.post(name: .cutlingDidSaveFromMacWindow, object: nil)
        #endif
    }

    /// Left with all its text cleared: as Notes drops a note left empty, the cutling goes to Recently Deleted, holding its
    /// last saved text for 30 days, instead of silently keeping the text the person cleared. Called only once the editor
    /// has left for good (`onPopped`, the Mac's window closing); `autoSave` keeps the old text while it is still open.
    private func deleteIfEmptied() {
        guard let existing = existingItem, value.isEmpty,
              let saved = store.cutlings.first(where: { $0.id == existing.id }), !saved.value.isEmpty else { return }
        store.delete(saved)
    }

    private func autoSave() {
        if let existing = existingItem {
            var updated = existing
            if !savedName.isEmpty { updated.name = savedName }
            if !value.isEmpty { updated.value = value }
            updated.icon = icon
            updated.expiresAt = autoDeleteEnabled ? deleteAt : nil
            updated.color = Cutling.hexString(from: pickedColor)
            updated.inputTypeTriggers = inputTypeTriggers.isEmpty ? nil : Array(inputTypeTriggers)
            updated.userSetInputType = userSetInputType
            updated.format = formatToSave
            store.update(updated)
            writeWordEntry(for: updated.id)
        } else {
            guard canSave else { return }
            let canAdd = store.canAdd(.text)
            guard canAdd.allowed else { return }
            let new = Cutling(
                name: savedName,
                value: value,
                icon: icon,
                expiresAt: autoDeleteEnabled ? deleteAt : nil,
                color: Cutling.hexString(from: pickedColor),
                inputTypeTriggers: inputTypeTriggers.isEmpty ? nil : Array(inputTypeTriggers),
                userSetInputType: userSetInputType,
                format: formatToSave
            )
            store.add(new)
            writeWordEntry(for: new.id)
        }
    }

    // MARK: - Suggestions

    /// Looks for values that should be blanks once the text has paused; the name arrives later and joins the end.
    private func scheduleBlankSuggestions() {
        blanksTask?.cancel()
        guard blanksOffered, !value.isEmpty else { blankChips = []; return }
        let snapshot = visibleText
        let ownerID = existingItem?.id
        let own = FillInFinder.own(fromCutlingTexts: store.cutlings.filter { $0.kind == .text && $0.id != ownerID && $0.plainValue.count < 200 }.map(\.plainValue))
        blanksTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            let found = await FillInFinder.find(in: snapshot, route: .text, own: own)
            guard !Task.isCancelled else { return }
            let kept = blankChips.filter { $0.kind == .name && snapshot.contains($0.text) }
            blankChips = BlankSuggestions.chips(found: found, in: snapshot) + kept
            guard kept.isEmpty, FillInNameModel.enabled, FillInNameModel.available else { return }
            let names = await FillInNameModel.names(in: snapshot)
            guard !Task.isCancelled, let addressed = names?.addressed,
                  let chip = BlankSuggestions.nameChip(addressed, in: snapshot, own: own),
                  !blankChips.contains(where: { $0.text == chip.text }) else { return }
            blankChips.append(chip)
        }
    }

    /// Apple's model's name and icon for the text, asked once per pause and only while the Name field is empty.
    private func scheduleSuggestedName() {
        senseTask?.cancel()
        guard name.isEmpty, !value.isEmpty else { suggestedName = nil; return }
        let snapshot = visibleText
        senseTask = Task { @MainActor in
            // After the rule-based name's own pause, which fills the field first when it can.
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled, name.isEmpty else { return }
            let reading = await CutlingSense.read(snapshot, wantsName: true)
            guard !Task.isCancelled, name.isEmpty else { return }
            suggestedName = reading?.name
            if reading?.name != nil, !userDidPickIcon, let suggested = reading?.icon { icon = suggested }
        }
    }

    /// Every occurrence of the value becomes a blank of its kind, as one undoable step.
    private func makeBlank(_ chip: BlankChip) {
        let old = value
        let new = BlankSuggestions.replacing(chip, in: old)
        guard new != old, new.count <= (format == .rich ? RichText.maxStoredLength : textLimit) else { return }
        usesNativeEditor = true
        value = new
        blankChips.removeAll { $0.text == chip.text }
        undoHandler.registerUndo(from: old, to: new, actionName: String(localized: "Add Blank")) { value = $0 }
    }

    /// The ✕: an existing cutling remembers it now, a new one when it is saved.
    private func hideBlanks() {
        blanksHiddenNow = true
        if let id = existingItem?.id { writeWordEntry(for: id) }
    }

    private func addWord(_ word: String) {
        let folded = CutlingWords.fold(String(word.prefix(CutlingWords.maxWordLength)))
        guard !folded.isEmpty, shownWords.count < CutlingWords.maxAddedWords || shownWords.contains(where: { CutlingWords.fold($0) == folded }) else { return }
        wordsRemoved.removeAll { $0 == folded }
        if !shownWords.contains(where: { CutlingWords.fold($0) == folded }) { wordsAdded.append(folded) }
    }

    private func removeWord(_ word: String) {
        let folded = CutlingWords.fold(word)
        wordsAdded.removeAll { CutlingWords.fold($0) == folded }
        if !wordsRemoved.contains(folded) { wordsRemoved.append(folded) }
    }

    /// Writes the person's word changes, the hidden offer and how the name came about into this cutling's entry.
    private func writeWordEntry(for id: UUID) {
        let modelNamed = name.isEmpty && suggestedName != nil
        let typedName = !name.isEmpty && name != lastAutoName && name != existingItem?.name
        let hidden = blanksHiddenNow
        let added = wordsAdded, removed = wordsRemoved
        guard hidden || modelNamed || typedName || !added.isEmpty || !removed.isEmpty else { return }
        CutlingWordsLive.shared.change { all in
            var entry = all[id] ?? CutlingWordEntry()
            for word in removed {
                let spellings = Set([word] + (entry.model + entry.learned + entry.added).filter { CutlingWords.fold($0) == word })
                entry.removed.append(contentsOf: spellings.filter { !entry.removed.contains($0) })
                entry.added.removeAll { CutlingWords.fold($0) == word }
            }
            for word in added {
                entry.removed.removeAll { CutlingWords.fold($0) == word }
                if !entry.added.contains(word) { entry.added.append(word) }
            }
            if hidden { entry.blanksDismissed = true }
            if modelNamed { entry.autoNamed = false; entry.modelNamed = true } else if typedName { entry.autoNamed = false }
            all[id] = entry
        }
        wordsAdded = []
        wordsRemoved = []
    }
    
    // MARK: - Auto-Detection

    private func scheduleAutoDetect() {
        detectTask?.cancel()
        detectTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            if autoDetectInputTypes || !isEditing {
                runAutoDetect()
            }
            sensitiveContentTypes = SensitiveContentType.detect(in: visibleText)
        }
    }

    private func runAutoDetectNow() {
        detectTask?.cancel()
        // Only pastes and big edits may switch the editor; typing never does.
        if format != .rich, !userPickedFormat || format == .code { detectCodeFormat() }
        if autoDetectInputTypes || !isEditing {
            runAutoDetect()
        }
        sensitiveContentTypes = SensitiveContentType.detect(in: visibleText)
    }

    private func runAutoDetect() {
        let suggestion = InputTypeCategory.suggest(from: visibleText)


        isAutoDetecting = true
        defer { isAutoDetecting = false }

        // Once the user has pinned an assignment, the in-page detector stops
        // touching `inputTypeTriggers`. Icon and name suggestions below still
        // apply because those are independent signals.
        if !userSetInputType {
            inputTypeTriggers = Set(suggestion.categories.flatMap { $0.triggerKeys })
        }

        // Auto-suggest icon as long as the user hasn't manually picked one.
        if !userDidPickIcon {
            let currentIconMatchesDetected = suggestion.categories.contains { Cutling.sameSymbol($0.icon, icon) }
            if !currentIconMatchesDetected {
                icon = Cutling.filledSymbolName(suggestion.icon)
            }
        }

        // Auto-suggest name when empty or when it matches a previous auto-suggestion
        // (including numbered variants like "Email 2").
        // Only manage the name while the user hasn't typed their own (it's empty
        // or still exactly what we last auto-set).
        if name.isEmpty || name == lastAutoName {
            if !suggestion.categories.isEmpty {
                name = deduplicatedName(for: suggestion.name)
            } else {
                name = ""
            }
            lastAutoName = name
        }

        titleFetchTask?.cancel()
        if suggestion.categories.contains(.url) {
            isFetchingTitle = true
            titleFetchTask = Task { @MainActor in
                defer { isFetchingTitle = false }
                guard let title = await InputTypeCategory.fetchURLTitle(from: visibleText),
                      !Task.isCancelled else { return }
                if name.isEmpty || name == lastAutoName {
                    name = deduplicatedName(for: title)
                    lastAutoName = name
                }
            }
        } else {
            isFetchingTitle = false
        }
    }

    /// Returns a unique name based on the category display name, appending a number if needed.
    private func deduplicatedName(for baseName: String) -> String {
        let existingNames = store.cutlings
            .filter { $0.id != existingItem?.id }
            .map(\.name)
        let nameSet = Set(existingNames)

        if !nameSet.contains(baseName) { return baseName }

        var counter = 2
        while nameSet.contains("\(baseName) \(counter)") {
            counter += 1
        }
        return "\(baseName) \(counter)"
    }

    // MARK: - Format

    @ViewBuilder
    private var textEditor: some View {
        let text = undoHandler.binding($value, actionName: String(localized: "Change Text"))
        // The native editor's own bar shows only while its text has focus; a SwiftUI keyboard toolbar showed on the
        // Name field too. The walkthrough types here, so it always gets the native editor and its variables bar.
        if usesNativeEditor || format != .plain || walkthroughTypesHere {
            FormattedTextEditor(text: text, format: $format, insertion: $placeholderInsertion,
                                keyboardBar: format != .code && FillIns.isOn ? keyboardBarItems : [],
                                onEditPill: { token, range in
                                    if let edit = FillInEdit(token: token) { pillEdit = PillEditRequest(edit: edit, range: range) }
                                },
                                replacement: $pillReplacement,
                                editing: $boxEditing)
        } else {
            TextEditor(text: text)
                .focused($focusedField, equals: .value)
                .scrollContentBackground(.hidden)
        }
    }

    /// The form's text. On iPhone and iPad the box is the way in: it shows the text as it reads and a tap opens it as a
    /// full page (TextPageView.swift), the way Settings shows Mail's signature in a row and edits it on the next page
    /// (docs/research/editor-notes/entry/README.md). The walkthrough and the Mac type in the box itself.
    @ViewBuilder
    private var textBox: some View {
        #if os(iOS)
        if TutorialCoordinator.shared.isActive {
            textEditor
                .frame(minHeight: 120, maxHeight: 450)
        } else {
            Button {
                showTextPage = true
            } label: {
                HStack(spacing: 12) {
                    Group {
                        if value.isEmpty {
                            Text("Text").foregroundStyle(.tertiary)
                        } else {
                            if format == .code { textPreview.lineLimit(8) } else { TextPreviewView(text: value, format: format) }
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 66, alignment: .topLeading)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .foregroundStyle(.primary)
            .accessibilityIdentifier("textPageRow")
        }
        #else
        textEditor
            .frame(minHeight: 120, maxHeight: 450)
        #endif
    }

    #if os(iOS)
    /// The text as a card previews it: pills drawn, styles kept, only its start laid out.
    private var textPreview: Text {
        guard format != .code else { return Text(verbatim: Cutling.previewSource(value)).monospaced() }
        // Code only now (TextPreviewView draws formatted and plain text with the page's renderer).
        let size = UIFont.preferredFont(forTextStyle: .body).pointSize
        return Cutling.previewPieces(value, format: format).reduce(Text(verbatim: "")) { text, piece in
            switch piece {
            case .text(let run): text + Text(run)
            case .token(let token): text + FillInPills.inline(token, size: size)
            }
        }
    }
    #endif

    private var pasteButton: some View {
        Button {
            pasteFromClipboard()
        } label: {
            Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
        }
        .foregroundStyle(.primary)
        .disabled(!canPaste)
    }

    /// Fill-ins, date stamps, the cursor spot and the clipboard, typed at the cursor.
    /// Code is pasted byte for byte, so it gets none. Syntax: docs/fill-ins.md
    /// What the menu and the keyboard bar insert, in that order. A fill-in field asks for its name first.
    private var placeholderChoices: [(title: String, icon: String, token: String?)] {
        [
            (String(localized: "Ask Each Time"), "character.textbox", nil),
            (String(localized: "Today’s Date"), "calendar", Placeholders.marked("date")),
            (String(localized: "Time"), "clock", Placeholders.marked("time")),
            (String(localized: "Cursor Position"), "text.cursor", Placeholders.marked("cursor")),
            (String(localized: "Clipboard Text"), "doc.on.clipboard", Placeholders.marked("clipboard")),
        ]
    }

    private var walkthroughTypesHere: Bool {
        #if os(iOS)
        TutorialCoordinator.shared.isActive
        #else
        false
        #endif
    }

    /// The keyboard bar's buttons for the native editor (CodeTextEditor.swift).
    private var keyboardBarItems: [EditorBarItem] {
        placeholderChoices.map { choice in
            EditorBarItem(title: choice.title, icon: choice.icon) { choose(choice.token) }
        }
    }

    /// A stamp goes in at once; a fill-in field first asks for its name and choices.
    private func choose(_ token: String?) {
        if let token {
            insertPlaceholder(token)
        } else {
            #if os(iOS)
            // The same editor a tapped pill opens.
            pillEdit = .newBlank()
            #else
            // The same form a clicked pill opens, in a popover under Add Variable.
            pillEdit = .newBlank()
            #endif
        }
    }

    /// `{⁠Label}`, or `{⁠Label: A | B}` when choices were given.
    private func insertDraftField() {
        let label = fieldDraftLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { $0 != "{" && $0 != "}" && $0 != ":" && $0 != "|" && $0 != "\n" }
        guard !label.isEmpty else { return }
        // The comma each keyboard types: Latin, Arabic ، and the full-width and ideographic ones.
        let choices = fieldDraftChoices.split(whereSeparator: { ",،，、".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        insertPlaceholder(Placeholders.marked(choices.isEmpty ? label : "\(label): " + choices.joined(separator: " | ")))
    }

    private var placeholderMenu: some View {
        Menu {
            Section("Filled in each time you use it") {
                ForEach(placeholderChoices, id: \.title) { choice in
                    #if os(macOS)
                    Button(choice.title) { choose(choice.token) }
                    #else
                    Button(choice.title, systemImage: choice.icon) { choose(choice.token) }
                    #endif
                }
                #if os(macOS)
                Divider()
                Button("All Variables") { showFillInPicker = true }
                    .accessibilityIdentifier("moreFillIns")
                #else
                Button("All Variables", systemImage: "ellipsis") { showFillInPicker = true }
                    .accessibilityIdentifier("moreFillIns")
                #endif
            }
        } label: {
            Label("Add Variable", systemImage: "curlybraces")
        }
        .foregroundStyle(.primary)
        .accessibilityIdentifier("addPlaceholderMenu")
    }

    private func insertPlaceholder(_ token: String) {
        // A blank put in during the walkthrough's fill-in step is that step done (the walkthrough is iOS only).
        #if os(iOS)
        TutorialCoordinator.shared.advance(from: .createFillIn)
        #endif
        // The native editor types at the cursor; the plain one hands over to it first.
        usesNativeEditor = true
        placeholderInsertion = token
    }

    /// Shown only when the text isn't plain; picks Plain Text, Formatted or Code.
    @ViewBuilder
    private var formatChip: some View {
        if format != .plain {
            Menu {
                Picker(selection: Binding(get: { format }, set: { changeFormat(to: $0) })) {
                    Text("Plain Text").tag(TextFormat.plain)
                    if format == .rich { Text("Formatted").tag(TextFormat.rich) }
                    Text("Code").tag(TextFormat.code)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
            } label: {
                HStack(spacing: 3) {
                    Text(formatChipTitle)
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.quaternary, in: Capsule())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .fixedSize()
        }
    }

    private var formatChipTitle: String {
        switch format {
        case .rich: String(localized: "Formatted")
        case .code: codeLanguage.map { String(localized: "Code: \($0)") } ?? String(localized: "Code")
        case .plain: ""
        }
    }

    /// Reads the text as code or not; the on-device model also names the language.
    private func detectCodeFormat() {
        formatTask?.cancel()
        let snapshot = value
        formatTask = Task { @MainActor in
            let verdict = await CodeDetector.detect(snapshot)
            guard !Task.isCancelled, snapshot == value, format != .rich else { return }
            codeLanguage = verdict.isCode ? verdict.language : nil
            guard !userPickedFormat else { return }
            if verdict.isCode { usesNativeEditor = true }
            format = verdict.isCode ? .code : .plain
        }
    }

    /// Converts the text so switching formats never changes what a reader sees.
    private func changeFormat(to newFormat: TextFormat) {
        guard newFormat != format else { return }
        userPickedFormat = true
        let oldValue = value
        let oldFormat = format
        var newValue = value
        if oldFormat == .rich {
            newValue = RichText.plainText(value)
        } else if newFormat == .rich {
            newValue = RichText.escape(value)
            if newValue.count > RichText.maxStoredLength { return }
        }
        format = newFormat
        if newFormat != .plain { usesNativeEditor = true }
        if newFormat == .code, codeLanguage == nil { detectCodeFormat() }
        if newValue != oldValue {
            value = newValue
            undoHandler.registerUndo(from: oldValue, to: newValue, actionName: String(localized: "Change Format")) { restored in
                value = restored
                format = restored == oldValue ? oldFormat : newFormat
            }
        }
    }

    // MARK: - Actions
    
    private func checkClipboard() {
        #if os(iOS)
        // Only use hasStrings — does NOT trigger the paste-permission prompt.
        // The actual .string access happens in pasteFromClipboard() which is
        // called either by the user tapping "Paste from Clipboard" or after
        // the delayed direct-paste.
        hasClipboardText = UIPasteboard.general.hasStrings
        #endif
        #if os(macOS)
        if let text = NSPasteboard.general.string(forType: .string) {
            hasClipboardText = !text.isEmpty
        } else {
            hasClipboardText = false
        }
        #endif
    }
    
    private func markTextFromClipboard() {
        #if os(iOS)
        withAnimation(.smooth) { textFromClipboard = true }
        countSaveTipSession()
        #endif
    }

    private func pasteFromClipboard() {
        let clipboard = CutlingPasteboard.readText(allowHTML: true)
        // Formatted sources become Formatted unless the user chose another format.
        if !userPickedFormat || format == .rich,
           let markdown = clipboard.markdown,
           RichText.plainText(markdown).count <= textLimit,
           markdown.count <= RichText.maxStoredLength {
            isPasting = true
            canPaste = false
            markTextFromClipboard()
            let oldValue = value
            let oldFormat = format
            format = .rich
            usesNativeEditor = true
            value = markdown
            undoHandler.registerUndo(from: oldValue, to: markdown, actionName: String(localized: "Paste")) { restored in
                value = restored
                format = restored == oldValue ? oldFormat : .rich
            }
            return
        }
        if let newText = clipboard.plain, !newText.isEmpty {
            isPasting = true
            canPaste = false
            markTextFromClipboard()
            let oldValue = value
            value = newText
            undoHandler.registerUndo(from: oldValue, to: newText, actionName: String(localized: "Paste")) { value = $0 }
        }
    }
}

#Preview {
    TextDetailView(item: Cutling(name: "Hello", value: "Hello", icon: "car.fill"))
    #if os(macOS)
    .frame(width: 400, height: 500)
    #endif
}
