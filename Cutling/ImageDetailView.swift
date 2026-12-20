//
//  ImageDetailView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

#if os(iOS)
import UIKit
#endif
#if os(macOS)
import AppKit
#endif

// MARK: - Transferable wrapper for PhotosPicker

struct PickedImage: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            PickedImage(data: data)
        }
    }
}

// MARK: - Undo Handler

/// A class-based undo handler that intercepts bindings to register undo/redo.
/// Only user-driven changes (through the intercepted binding setter) register undos.
/// Undo/redo-driven changes go through the `apply` closure directly, bypassing the
/// intercepted binding, so they don't re-register and clobber the redo stack.
/// See: https://nilcoalescing.com/blog/HandlingUndoAndRedoInSwiftUI/
class UndoHandler: NSObject {
    weak var undoManager: UndoManager?

    /// Tracks open undo groups per action name so rapid changes coalesce into one undo.
    private var openGroups: Set<String> = []
    private var groupTimers: [String: Timer] = [:]
    private static let coalesceInterval: TimeInterval = 0.5

    /// Returns an intercepted binding that registers undo on every set.
    func binding<T: Equatable>(
        _ source: Binding<T>,
        actionName: String
    ) -> Binding<T> {
        Binding {
            source.wrappedValue
        } set: { [weak self] newValue in
            let oldValue = source.wrappedValue
            source.wrappedValue = newValue
            self?.registerUndo(from: oldValue, to: newValue, actionName: actionName) {
                source.wrappedValue = $0
            }
        }
    }

    func registerUndo<T: Equatable>(
        from oldValue: T,
        to newValue: T,
        actionName: String,
        apply: @escaping (T) -> Void
    ) {
        guard oldValue != newValue, let undoManager else { return }

        let isUndoingOrRedoing = undoManager.isUndoing || undoManager.isRedoing

        // Only open coalescing groups for user-driven changes, not undo/redo.
        if !isUndoingOrRedoing, !openGroups.contains(actionName) {
            undoManager.beginUndoGrouping()
            openGroups.insert(actionName)
        }

        undoManager.registerUndo(withTarget: self) { handler in
            apply(oldValue)
            handler.registerUndo(from: newValue, to: oldValue, actionName: actionName, apply: apply)
        }
        undoManager.setActionName(actionName)

        // Only manage the debounce timer for user-driven changes.
        if !isUndoingOrRedoing {
            groupTimers[actionName]?.invalidate()
            groupTimers[actionName] = Timer.scheduledTimer(withTimeInterval: Self.coalesceInterval, repeats: false) { [weak self] _ in
                self?.closeGroup(actionName: actionName)
            }
        }
    }

    private func closeGroup(actionName: String) {
        guard openGroups.contains(actionName), let undoManager else { return }
        undoManager.endUndoGrouping()
        openGroups.remove(actionName)
        groupTimers.removeValue(forKey: actionName)
    }

    /// Close all open groups immediately (e.g. when the view disappears).
    func closeAllGroups() {
        for actionName in openGroups {
            groupTimers[actionName]?.invalidate()
            undoManager?.endUndoGrouping()
        }
        openGroups.removeAll()
        groupTimers.removeAll()
    }
}

// MARK: - Image Detail View

struct ImageDetailView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.undoManager) var undoManager
    @Environment(\.scenePhase) var scenePhase
    @EnvironmentObject var store: CutlingStore

    let existingItem: Cutling?
    let presentedAsSheet: Bool
    /// The folder a new cutling goes in: the one open in the library when + was pressed.
    let newFolder: UUID?
    /// What the sheet opened with, so the Discard prompt asks only about what the person changed.
    private let openedName: String
    private let openedImageData: Data?

    @State private var name: String
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var showFilePicker = false
    @State private var showLimitAlert = false
    @State private var limitAlertMessage = ""
    @State private var hasClipboardImage = false
    @State private var canPaste = false
    @State private var isPasting = false
    @State private var autoDeleteEnabled: Bool
    @State private var deleteAt: Date
    @State private var undoHandler = UndoHandler()
    #if os(macOS)
    /// Cancel sets this so closing the window writes nothing.
    @State private var discarding = false
    #endif

    init(
        item: Cutling?,
        initialName: String = "",
        initialImageData: Data? = nil,
        initialExpiresAt: Date? = nil,
        initialFolder: UUID? = nil,
        presentedAsSheet: Bool = true
    ) {
        newFolder = initialFolder
        self.existingItem = item
        self.presentedAsSheet = presentedAsSheet
        _name = State(initialValue: item?.name ?? initialName)
        _imageData = State(initialValue: initialImageData)
        openedName = item?.name ?? initialName
        openedImageData = initialImageData
        let resolvedExpiresAt = item?.expiresAt ?? initialExpiresAt
        _autoDeleteEnabled = State(initialValue: resolvedExpiresAt != nil)
        _deleteAt = State(initialValue: resolvedExpiresAt ?? Date().addingTimeInterval(86400))
    }

    var isEditing: Bool { existingItem != nil }
    private var canSave: Bool { !name.isEmpty && (imageData != nil || existingItem?.imageFilename != nil) }
    /// The new-cutling sheet holds something the person changed from what it opened with (a dropped or pasted picture,
    /// Continue after unlocking), so closing would throw their work away.
    private var holdsInput: Bool { name != openedName || imageData != openedImageData }
    /// What the sheet holds, kept if iOS ends Cutling while it is in the background.
    private func unsentDraft() -> NewCutlingDraft {
        NewCutlingDraft(kind: .image, name: name, imageData: imageData, expiresAt: autoDeleteEnabled ? deleteAt : nil)
    }

    /// A picture is attached but its bytes are no image (a corrupt or empty file, or a file gone missing).
    private var imageIsUnreadable: Bool { imageData != nil || existingItem?.imageFilename != nil }

    var body: some View {
        #if os(macOS)
        if presentedAsSheet {
            // The Mac's windows: closing writes nothing, Save and ⌘S do (MW-7).
            macContent
                .toolbar { undoRedoToolbarContent }
        } else {
            macContent
                .toolbar {
                    undoRedoToolbarContent
                }
                .onDisappear {
                    undoHandler.closeAllGroups()
                    if !discarding { autoSave() }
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
                    .newCutlingSheetGuard(holdsInput: holdsInput, canSave: canSave, save: saveCutling, draft: unsentDraft)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            NewCutlingCloseButton(holdsInput: holdsInput, close: { dismiss() })
                        }
                        compactUndoToolbarContent
                        ToolbarItem(placement: .confirmationAction) {
                            if #available(iOS 26, *) {
                                Button {
                                    saveCutling()
                                } label: {
                                    Image(systemName: "checkmark")
                                }
                                .buttonStyle(.borderedProminent).tint(.brandGreen)
                                .accessibilityLabel("Save")
                                .disabled(!canSave)
                            } else {
                                Button("Done") {
                                    saveCutling()
                                }
                                .disabled(!canSave)
                            }
                        }
                    }
            }
        } else {
            formContent
                .toolbar {
                    undoRedoToolbarContent
                }
                .onWillDisappear {
                    undoHandler.closeAllGroups()
                    autoSave()
                }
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

    // MARK: - Mac layout

    #if os(macOS)
    /// The Mac's image editor: the tile (the picture) and name on top, the picture's well in the middle, Auto-Delete, the foot.
    private var macContent: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                tile
                HStack {
                    TextField("e.g. Signature, QR Code", text: undoHandler.binding($name, actionName: String(localized: "Change Name")))
                        .textFieldStyle(.plain)
                        .font(.system(size: 17, weight: .semibold))
                }
                .padding(.horizontal, 10).frame(height: 36)
                .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            well
            SettingsCard {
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
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .safeAreaInset(edge: .bottom, spacing: 0) { foot }
        .frame(minWidth: 420, idealWidth: 460, minHeight: 480, idealHeight: 596)
        .navigationTitle(isEditing ? "Edit Cutling" : "New Image Cutling")
        .background {
            Group {
                Button("") { if canSave { saveCutling() } }.keyboardShortcut("s", modifiers: .command)
                Button("") { if canSave { saveCutling() } }.keyboardShortcut(.return, modifiers: .command)
            }
            .opacity(0).frame(width: 0, height: 0).allowsHitTesting(false)
        }
        .onChange(of: selectedPhoto) {
            Task {
                if let picked = try? await selectedPhoto?.loadTransferable(type: PickedImage.self) {
                    let oldData = imageData
                    imageData = picked.data
                    undoHandler.registerUndo(from: oldData, to: imageData, actionName: String(localized: "Change Image")) { imageData = $0 }
                }
            }
        }
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.image], allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { load(fileAt: url) }
        }
        .onChange(of: imageData) {
            if isPasting { isPasting = false } else if hasClipboardImage { canPaste = true }
        }
        .onAppear {
            if let filename = existingItem?.imageFilename { imageData = store.loadImageData(named: filename) }
            checkClipboard()
            canPaste = hasClipboardImage
        }
        .limitAlert(isPresented: $showLimitAlert, message: limitAlertMessage, retry: saveCutling)
        .onChange(of: undoManager, initial: true) { _, newValue in undoHandler.undoManager = newValue }
        .onDisappear {
            undoHandler.closeAllGroups()
            undoManager?.removeAllActions()
        }
    }

    /// A file chosen or dropped: read as it is (GIF, PNG and JPEG keep their bytes), one undo step.
    private func load(fileAt url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let oldData = imageData
        guard let newData = try? Data(contentsOf: url), loadPlatformImage(from: newData) != nil else { return }
        imageData = newData
        undoHandler.registerUndo(from: oldData, to: newData, actionName: String(localized: "Change Image")) { imageData = $0 }
    }

    private var tile: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Group {
            if let imageData, let img = loadDisplayImage(from: imageData) {
                Image(platformImage: img).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 44, height: 44).background(.white).clipShape(shape)
                    .overlay(shape.strokeBorder(MacPickerStyle.Palette.separator, lineWidth: MacPickerStyle.hairline))
            } else {
                Image(systemName: "photo").font(.system(size: 20)).foregroundStyle(MacPickerStyle.Palette.secondary)
                    .frame(width: 44, height: 44).background(MacDesign.Palette.button, in: shape)
            }
        }
    }

    private var pixelSize: String? {
        guard let imageData, let size = DisplayImage.pixelSize(of: imageData) else { return nil }
        return "\(size.width) × \(size.height)"
    }

    private var well: some View {
        VStack(spacing: 10) {
            if let imageData, let img = loadDisplayImage(from: imageData) {
                Image(platformImage: img).resizable().scaledToFit()
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityLabel(name.isEmpty ? String(localized: "Image preview") : String(localized: "Image preview for \(name)"))
                HStack(spacing: 8) {
                    wellButtons
                    Spacer()
                    if let pixelSize { Text(verbatim: pixelSize).font(.system(size: 11.5)).foregroundStyle(MacPickerStyle.Palette.secondary) }
                }
            } else {
                Spacer(minLength: 0)
                Image(systemName: imageIsUnreadable ? "exclamationmark.triangle" : "photo.badge.plus").font(.system(size: 34)).foregroundStyle(MacPickerStyle.Palette.tertiary)
                Text(imageIsUnreadable ? "This image can't be read." : "No image selected").font(.system(size: 13)).foregroundStyle(MacPickerStyle.Palette.secondary)
                Text("Drop an image here").font(.system(size: 11.5)).foregroundStyle(MacPickerStyle.Palette.tertiary)
                HStack(spacing: 8) { wellButtons }.padding(.top, 4)
                Spacer(minLength: 0)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 232, maxHeight: .infinity)
        .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(MacPickerStyle.Palette.separator, lineWidth: 1))
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            load(fileAt: url)
            return true
        }
    }

    @ViewBuilder
    private var wellButtons: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) { Text("Photos Library") }
        Button("Choose File") { showFilePicker = true }
        Button("Paste") { pasteFromClipboard() }.disabled(!canPaste).help("Paste from Clipboard")
    }

    private var foot: some View {
        HStack(spacing: 8) {
            if isEditing {
                Button("Delete Cutling") {
                    if let item = existingItem { store.delete(item) }
                    discarding = true
                    dismiss()
                }
                .buttonStyle(.plain).font(.system(size: 13)).foregroundStyle(MacDesign.Palette.dangerText)
            }
            Spacer()
            Button("Cancel") { discarding = true; dismiss() }
                .macButton()
                .keyboardShortcut(.cancelAction)
            Button("Save") { saveCutling() }
                .macButton(prominent: true)
                .disabled(!canSave)
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
    }
    #endif

    // MARK: - Form Content

    private var formContent: some View {
        Form {
            Section("Name") {
                TextField("e.g. Signature, QR Code", text: undoHandler.binding($name, actionName: String(localized: "Change Name")))
            }
            Section("Image") {
                imagePreview
                pickerButtons
                Button {
                    pasteFromClipboard()
                } label: {
                    Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
                }
                .foregroundStyle(.primary)
                .disabled(!canPaste)
            }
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
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .formStyle(.grouped)
        .navigationTitle(isEditing ? "Edit" : "New")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onChange(of: selectedPhoto) {
            Task {
                if let picked = try? await selectedPhoto?.loadTransferable(type: PickedImage.self) {
                    let oldData = imageData
                    imageData = picked.data
                    undoHandler.registerUndo(from: oldData, to: imageData, actionName: String(localized: "Change Image")) { imageData = $0 }
                }
            }
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                if url.startAccessingSecurityScopedResource() {
                    defer { url.stopAccessingSecurityScopedResource() }
                    let oldData = imageData
                    if let newData = try? Data(contentsOf: url) {
                        imageData = newData
                        undoHandler.registerUndo(from: oldData, to: newData, actionName: String(localized: "Change Image")) { imageData = $0 }
                    }
                }
            }
        }
        .onChange(of: imageData) {
            if isPasting {
                isPasting = false
            } else if hasClipboardImage {
                canPaste = true
            }
        }
        .onAppear {
            if let filename = existingItem?.imageFilename {
                imageData = store.loadImageData(named: filename)
            }
            checkClipboard()
            canPaste = hasClipboardImage

        }
        .limitAlert(isPresented: $showLimitAlert, message: limitAlertMessage, retry: saveCutling)
        .onChange(of: undoManager, initial: true) { _, newValue in
            undoHandler.undoManager = newValue
        }
        .onDisappear {
            undoHandler.closeAllGroups()
            undoManager?.removeAllActions()
        }

    }

    // MARK: - Auto-Save

    private func autoSave() {
        if let existing = existingItem {
            var updated = existing
            if !name.isEmpty { updated.name = name }
            updated.expiresAt = autoDeleteEnabled ? deleteAt : nil

            if let newImageData = imageData,
               newImageData != store.loadImageData(named: existing.imageFilename ?? "") {
                if let oldFilename = existing.imageFilename {
                    store.deleteImageFile(named: oldFilename)
                }
                updated.imageFilename = store.saveImageData(newImageData, for: updated.id)
            }

            store.update(updated)
        } else {
            guard !name.isEmpty, imageData != nil else { return }
            let canAdd = store.canAdd(.image)
            guard canAdd.allowed else { return }

            let id = UUID()
            var cutling = Cutling(
                id: id,
                name: name,
                value: "",
                icon: "photo",
                kind: .image,
                imageFilename: nil,
                expiresAt: autoDeleteEnabled ? deleteAt : nil,
                folder: newFolder
            )

            if let imageData {
                cutling.imageFilename = store.saveImageData(imageData, for: id)
            }

            store.add(cutling)
        }
    }

    // MARK: - Image Preview

    @ViewBuilder
    private var imagePreview: some View {
        if let imageData, let img = loadDisplayImage(from: imageData) {
            let pixels = DisplayImage.pixelSize(of: imageData)
            VStack(spacing: 6) {
                picture(Image(platformImage: img), strip: pixels.flatMap { DisplayImage.strip(width: $0.width, height: $0.height) })
                    .accessibilityLabel(name.isEmpty ? String(localized: "Image preview") : String(localized: "Image preview for \(name)"))
                if let pixels {
                    Text(verbatim: "\(pixels.width) × \(pixels.height)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.quinary)
                .frame(height: 120)
                .overlay {
                    VStack(spacing: 6) {
                        Image(systemName: imageIsUnreadable ? "exclamationmark.triangle" : "photo.badge.plus")
                            .font(.title2)
                        Text(imageIsUnreadable ? "This image can't be read." : "No image selected")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
                .accessibilityLabel(imageIsUnreadable ? String(localized: "This image can't be read.") : String(localized: "No image selected"))
        }
    }

    /// The picture fitted whole; a strip (DisplayImage.strip) at a readable width, scrolling along its length like a panorama in Photos.
    @ViewBuilder
    private func picture(_ image: Image, strip: DisplayImage.Strip?) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        if let strip {
            ScrollView(strip.horizontal ? .horizontal : .vertical) {
                image.resizable()
                    .frame(width: strip.width, height: strip.height)
                    .clipShape(shape)
            }
            .frame(maxWidth: .infinity)
            .frame(height: strip.horizontal ? strip.height : 450)
        } else {
            image
                .resizable()
                .scaledToFit()
                .clipShape(shape)
                .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 450)
        }
    }

    // MARK: - Picker Buttons

    @ViewBuilder
    private var pickerButtons: some View {
        #if os(macOS)
        HStack {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label("Photos Library", systemImage: "photo.on.rectangle")
            }
            Spacer()
            Button {
                showFilePicker = true
            } label: {
                Label("Choose File", systemImage: "folder")
            }
        }
        #endif
        #if os(iOS)
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            Label("Choose from Photos", systemImage: "photo.on.rectangle")
        }
        .foregroundStyle(.primary)

        Button {
            showFilePicker = true
        } label: {
            Label("Choose from Files", systemImage: "folder")
        }
        .foregroundStyle(.primary)
        #endif
    }

    // MARK: - Save

    private func saveCutling() {
        if let existing = existingItem {
            var updated = existing
            updated.name = name
            updated.expiresAt = autoDeleteEnabled ? deleteAt : nil

            if let newImageData = imageData {
                if let oldFilename = existing.imageFilename {
                    store.deleteImageFile(named: oldFilename)
                }
                updated.imageFilename = store.saveImageData(newImageData, for: updated.id)
            }

            store.update(updated)
            postMacSaveNotification()
            dismiss()
        } else {
            // Check limit for new cutlings
            let canAdd = store.canAdd(.image)
            if !canAdd.allowed {
                limitAlertMessage = canAdd.reason ?? String(localized: "Cannot add more image cutlings.")
                showLimitAlert = true
                return
            }

            let id = UUID()
            var cutling = Cutling(
                id: id,
                name: name,
                value: "",
                icon: "photo",
                kind: .image,
                imageFilename: nil,
                expiresAt: autoDeleteEnabled ? deleteAt : nil,
                folder: newFolder
            )

            if let imageData {
                cutling.imageFilename = store.saveImageData(imageData, for: id)
            }

            store.add(cutling)
            postMacSaveNotification()
            dismiss()
        }
    }

    private func postMacSaveNotification() {
        #if os(macOS)
        NotificationCenter.default.post(name: .cutlingDidSaveFromMacWindow, object: nil)
        #endif
    }
    
    // MARK: - Actions
    
    private func checkClipboard() {
        #if os(iOS)
        hasClipboardImage = UIPasteboard.general.hasImages
        #endif
        #if os(macOS)
        hasClipboardImage = NSPasteboard.general.canReadObject(forClasses: [NSImage.self], options: nil)
        #endif
    }
    
    private func pasteFromClipboard() {
        let oldData = imageData
        var newData: Data?
        #if os(iOS)
        // First try to get raw image data (preserves GIFs, etc.)
        if let data = UIPasteboard.general.data(forPasteboardType: UTType.gif.identifier) {
            newData = data
        } else if let data = UIPasteboard.general.data(forPasteboardType: UTType.png.identifier) {
            newData = data
        } else if let data = UIPasteboard.general.data(forPasteboardType: UTType.jpeg.identifier) {
            newData = data
        } else if let image = UIPasteboard.general.image {
            // Fallback: convert UIImage to PNG or JPEG
            newData = image.pngData() ?? image.jpegData(compressionQuality: 1.0)
        }
        #endif
        #if os(macOS)
        // macOS: try to get raw data first
        if let data = NSPasteboard.general.data(forType: NSPasteboard.PasteboardType(UTType.gif.identifier)) {
            newData = data
        } else if let data = NSPasteboard.general.data(forType: .png) {
            newData = data
        } else if let data = NSPasteboard.general.data(forType: NSPasteboard.PasteboardType(UTType.jpeg.identifier)) {
            newData = data
        } else if let image = NSPasteboard.general.readObjects(forClasses: [NSImage.self])?.first as? NSImage,
           let tiffData = image.tiffRepresentation,
           let bitmapImage = NSBitmapImageRep(data: tiffData),
           let data = bitmapImage.representation(using: .png, properties: [:]) {
            newData = data
        }
        #endif
        if let newData {
            isPasting = true
            canPaste = false
            imageData = newData
            undoHandler.registerUndo(from: oldData, to: newData, actionName: String(localized: "Change Image")) { imageData = $0 }
        }
    }
}
