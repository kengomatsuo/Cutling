import CloudKit
import os.log
import SwiftUI
import UniformTypeIdentifiers
import UIKit

enum SharedContentType {
    case text(String)
    case url(URL)
    case image(Data)
}

struct SharedItem: Identifiable {
    let id = UUID()
    var name: String
    var icon: String
    var color: Color = Cutling.defaultTint
    var content: SharedContentType
    var inputTypeTriggers: Set<String> = []
    var userSetInputType: Bool = false
    var autoDeleteEnabled = false
    var deleteAt = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    var needsTitleFetch = false
    var sensitiveContentTypes: Set<SensitiveContentType> = []
    var format: TextFormat? = nil

    /// Text with Rich markers removed.
    func visibleText(_ text: String) -> String {
        format == .rich ? RichText.plainText(text) : text
    }

    func styledText(_ text: String) -> Text {
        switch format ?? .plain {
        case .plain: Text(text)
        case .rich: Text(RichText.display(text))
        case .code: Text(text).monospaced()
        }
    }

    /// Rich text is refused rather than cut mid-marker.
    @MainActor func fits(_ text: String) -> Bool {
        format == .rich
            ? RichText.plainText(text).count <= CutlingStore.shared.textLimit(excluding: nil) && text.count <= RichText.maxStoredLength
            : text.count <= CutlingStore.shared.textLimit(excluding: nil)
    }
}

private let shareLog = Logger(subsystem: "com.matsuokengo.Cutling", category: "share")

struct ShareView: View {
    let extensionContext: NSExtensionContext
    let dismiss: () -> Void

    @State private var items: [SharedItem] = []
    @State private var showIconPicker = false

    @State private var isLoading = true
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showLimitAlert = false
    @State private var limitAlertMessage = ""
    /// Unlock was pressed but the extension could not open the app: the item stays in `Pending/` and the notice says so.
    @State private var handoffFailed = false
    /// One picture shared: what it holds and which of Image, Text or Fill is chosen (iphone-context IC2).
    @State private var picture: PictureChoice?
    @State private var pictureImage: UIImage?
    @State private var selectingText = false

    private let store = CutlingStore.shared

    /// What the checkmark saves: under Text the ticked values, each its own text cutling, and not the picture.
    private var toSave: [SharedItem] {
        if let picture, picture.segment == .text { return picture.toSave }
        return items
    }

    /// The free limit, not a memory cap, stops this save: the items wait for the unlock sheet instead (all of them,
    /// never some).
    private var limitBlocks: Bool { store.wouldNeedUnlock(adding: max(1, toSave.count)) }

    private var saveDisabled: Bool {
        if let picture, picture.segment == .text {
            return isSaving || toSave.isEmpty || toSave.contains { $0.name.isEmpty }
        }
        if items.isEmpty || isSaving { return true }
        if items.count == 1 {
            let item = items[0]
            switch item.content {
            case .text(let text):
                return item.name.isEmpty || text.isEmpty
            case .url:
                return item.name.isEmpty
            case .image(let data):
                return item.name.isEmpty || data.isEmpty
            }
        }
        return items.contains { $0.name.isEmpty }
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    Form {}
                        .formStyle(.grouped)
                        .overlay { ProgressView().tint(.secondary) }
                } else if let errorMessage {
                    Form {}
                        .formStyle(.grouped)
                        .overlay {
                            ContentUnavailableView(
                                errorMessage,
                                systemImage: "exclamationmark.triangle"
                            )
                        }
                } else if items.count == 1, let picture, picture.segment == .fill, let reading = picture.reading {
                    FillACutlingView(dismiss: dismiss, preread: reading.candidates, top: AnyView(Section { pictureControl }.listRowBackground(Color.clear).listRowInsets(EdgeInsets())))
                } else if items.count == 1 {
                    singleItemFormContent
                } else {
                    multiItemFormContent
                }
            }
            .tint(Cutling.defaultTint)
            .navigationTitle(String(localized: "Cutling"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        extensionContext.cancelRequest(withError: NSError(
                            domain: NSCocoaErrorDomain,
                            code: NSUserCancelledError
                        ))
                    } label: {
                        if #available(iOS 26, *) {
                            Image(systemName: "xmark")
                        } else {
                            Text("Cancel")
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if picture?.segment == .fill {
                        // Fill's Copy is the person's yes; there is nothing to save.
                        EmptyView()
                    } else if limitBlocks {
                        limitButton
                    } else if #available(iOS 26, *) {
                        Button {
                            save()
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "checkmark")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Cutling.defaultTint)
                        .disabled(saveDisabled)
                    } else {
                        Button {
                            save()
                        } label: {
                            if isSaving {
                                ProgressView().controlSize(.small)
                            } else {
                                Text("Done")
                            }
                        }
                        .disabled(saveDisabled)
                    }
                }
            }
        }
        .task {
            await extractSharedContent()
        }
        .alert("Limit Reached", isPresented: $showLimitAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(limitAlertMessage)
        }
    }

    // MARK: - Free limit

    /// Where the checkmark was: Unlock hands the item to the app; once the app could not be opened it reads Done.
    private var limitButton: some View {
        Button {
            if handoffFailed { dismiss() } else { handOffToUnlock() }
        } label: {
            if handoffFailed {
                Text("Done")
            } else {
                Text("Unlock")
                    .font(.system(size: 17, weight: .semibold))
                    .padding(.horizontal, 6)
            }
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(Cutling.defaultTint)
        .disabled(saveDisabled && !handoffFailed)
        .accessibilityIdentifier("shareUnlockButton")
    }

    /// The row above the form that says why the checkmark is an Unlock button.
    @ViewBuilder private var limitNotice: some View {
        if limitBlocks {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "square.stack.3d.up.fill")
                        .font(.system(size: 21))
                        .foregroundStyle(Cutling.defaultTint)
                        .accessibilityHidden(true)
                    if handoffFailed {
                        Text("Kept for you. Open Cutling to unlock and save it.")
                    } else {
                        Text("You've used your \(Unlock.freeLimit) free cutlings. Unlock Cutling and this one is saved for you.")
                    }
                }
                .font(.system(size: 13))
                .accessibilityIdentifier("shareLimitNotice")
            }
        }
    }

    /// Writes the items, with the names as edited, to `Pending/`, then opens `cutling://unlock`; the app saves them
    /// once the person unlocks. If the app cannot be opened they stay kept and the notice says so.
    private func handOffToUnlock() {
        let waiting = toSave.compactMap { makeCutling($0) }
        guard !waiting.isEmpty else { dismiss(); return }
        var images: [UUID: Data] = [:]
        for made in waiting { images[made.cutling.id] = made.imageData }
        guard PendingCutlings.write(waiting.map { $0.cutling }, images: images, savesOnUnlock: true),
              let url = URL(string: "cutling://unlock") else { handoffFailed = true; return }
        extensionContext.open(url) { opened in
            DispatchQueue.main.async {
                if opened { dismiss() } else { handoffFailed = true }
            }
        }
    }

    // MARK: - Single Item Form

    @ViewBuilder
    private var singleItemFormContent: some View {
        let item = items[0]
        Form {
            limitNotice
            if picture != nil {
                Section { pictureControl }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            if let picture, picture.segment == .text {
                pictureTextSections
            } else {
            Section("Name") {
                switch item.content {
                case .text, .url:
                    TextField(String(localized: "e.g. Email"), text: $items[0].name)
                case .image:
                    TextField(String(localized: "e.g. Signature, QR Code"), text: $items[0].name)
                }
            }

            switch item.content {
            case .text, .url:
                iconAndColorSection(for: 0)
            case .image:
                EmptyView()
            }

            switch item.content {
            case .text(let text):
                Section {
                    item.styledText(text)
                        .frame(minHeight: 120, maxHeight: 650, alignment: .topLeading)
                } header: {
                    Text("Text")
                } footer: {
                    let visible = item.visibleText(text)
                    Text("\(visible.count) / \(CutlingStore.shared.textLimit(excluding: nil))")
                        .foregroundStyle(visible.count > CutlingStore.shared.textLimit(excluding: nil) - 500 ? .orange : .secondary)
                        .font(.caption)
                }

            case .url(let url):
                Section("Text") {
                    Text(url.absoluteString)
                        .frame(minHeight: 60, alignment: .topLeading)
                }

            case .image(let data):
                Section("Image") {
                    if let uiImage = loadDisplayImage(from: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 500)
                    }
                }
            }

            SensitiveContentWarning(types: item.sensitiveContentTypes)

            switch item.content {
            case .text, .url:
                InputTypePickerSection(selectedTriggers: $items[0].inputTypeTriggers, userSetInputType: $items[0].userSetInputType)
            default:
                EmptyView()
            }

            }
            ExpirationPickerSection(autoDeleteEnabled: $items[0].autoDeleteEnabled, deleteAt: $items[0].deleteAt)
        }
        .scrollDismissesKeyboard(.interactively)
        .formStyle(.grouped)
        // Outside the form: a destination inside a lazy list is ignored.
        .navigationDestination(isPresented: $selectingText) {
            if let image = pictureImage { SelectTextPage(image: image) { words in addSelected(words) } }
        }
        .sheet(isPresented: $showIconPicker) {
            IconPickerView(selectedIcon: $items[0].icon)
        }
    }

    private func iconAndColorSection(for index: Int) -> some View {
        Section("Icon") {
            Button {
                showIconPicker = true
            } label: {
                HStack {
                    Image(systemName: items[index].icon)
                        .font(.title2)
                        .foregroundStyle(items[index].color)
                        .frame(width: 36, height: 36)
                    Text("Change Icon")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .foregroundStyle(.primary)

            HStack {
                Text("Color")
                Spacer()
                if items[index].color != Cutling.defaultTint {
                    Button {
                        withAccessibleAnimation(.easeInOut(duration: 0.2)) {
                            items[index].color = Cutling.defaultTint
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.subheadline)
                    }
                    .buttonStyle(.borderless)
                }
                ColorPicker("", selection: $items[index].color, supportsOpacity: false)
                    .labelsHidden()
            }
        }
    }

    // MARK: - One picture: Image, Text or Fill

    private var pictureControl: some View {
        PictureSegmentControl(segment: Binding(get: { picture?.segment ?? .image }, set: { picture?.segment = $0; picture?.touched = true }),
                              reading: picture?.reading == nil, fill: picture?.fillAvailable ?? false)
    }

    /// Text: the strip, then each value to tick.
    @ViewBuilder private var pictureTextSections: some View {
        if let choice = picture, let reading = choice.reading {
            let boxes = choice.rows.filter { choice.ticked.contains($0.id) || $0.kind != .allText }.flatMap(\.boxes)
            if let image = pictureImage {
                Section {
                    Button {
                        selectingText = true
                    } label: {
                        PictureStrip(image: image, boxes: boxes)
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "text.viewfinder")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(.black.opacity(0.55), in: Circle())
                                    .padding(8)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(!reading.readable || !SelectTextPage.available)
                    .accessibilityLabel("Select Text")
                    .accessibilityIdentifier("pictureStrip")
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section("Found") {
                ForEach(choice.rows) { value in
                    let saved = store.findDuplicateText(value: value.value) != nil
                    NavigationLink {
                        if picture?.items[value.id] != nil {
                            SharedItemDetailView(item: Binding(get: { picture?.items[value.id] ?? PictureChoice.item(for: value) },
                                                               set: { picture?.items[value.id] = $0; picture?.touched = true }))
                        }
                    } label: {
                        PictureValueRow(value: value, ticked: choice.ticked.contains(value.id), saved: saved) { toggle(value) }
                    }
                }
            }
        } else {
            Section {
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            }
        }
    }

    /// A link's page title names its row and its cutling, and, for a code that is only a link, the picture: fetched without the
    /// page's images, at most 5 seconds, and never for a link that may be a one-time key.
    private func fetchLinkTitles(_ reading: PictureReading) {
        let pictureIsLink = reading.kind == .code && reading.values.filter { $0.kind != .allText }.count == 1
        for value in reading.values where value.kind == .link && value.label == nil && !PictureChoice.looksLikeToken(value.value) {
            Task { @MainActor in
                guard let title = await InputTypeCategory.fetchURLTitle(from: value.value), !title.isEmpty,
                      var choice = picture, let index = choice.reading?.values.firstIndex(where: { $0.id == value.id }) else { return }
                choice.reading?.values[index].label = title
                if var item = choice.items[value.id], item.name == value.kind.title { item.name = title; choice.items[value.id] = item }
                picture = choice
                if pictureIsLink, items.count == 1, items[0].name == String(localized: "QR Code") || PictureChoice.isPlaceholderName(items[0].name) {
                    items[0].name = title
                }
            }
        }
    }

    private func toggle(_ value: PictureValue) {
        guard picture != nil else { return }
        picture!.touched = true
        if picture!.ticked.contains(value.id) { picture!.ticked.remove(value.id) } else { picture!.ticked.insert(value.id) }
    }

    private func addSelected(_ words: String) {
        let text = words.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, picture != nil else { return }
        picture!.touched = true
        if let old = picture!.selected { picture!.ticked.remove(old.id); picture!.items[old.id] = nil }
        let value = PictureValue(kind: .selectedText, value: text)
        picture!.selected = value
        picture!.items[value.id] = PictureChoice.item(for: value)
        picture!.ticked.insert(value.id)
    }

    /// Reads the one picture shared, within the budget; past it the sheet opens on Image and Text fills in when the read lands,
    /// and moves to the reading's page if the person has not touched the sheet by then.
    private func readPicture(_ data: Data) async {
        let own = FillInFinder.own(fromCutlingTexts: store.cutlings.filter { $0.kind == .text }.map(\.plainValue))
        let name = items.first?.name
        let task = Task.detached(priority: .userInitiated) { await PictureReader.read(data, own: own) }
        pictureImage = PictureReader.image(from: data).map { UIImage(cgImage: $0) }
        // Whichever comes first, the read or the budget. Not a task group: a group waits for every child at its end, and
        // awaiting the read's value cannot be cancelled, so the sheet would wait for the read however long it takes.
        let gate = PictureChoice.FirstOf()
        let early: PictureReading? = await withCheckedContinuation { continuation in
            Task { let reading = await task.value; if gate.claim() { continuation.resume(returning: reading) } }
            Task { try? await Task.sleep(for: PictureChoice.budget); if gate.claim() { continuation.resume(returning: nil) } }
        }
        if let early {
            apply(early, choose: true)
        } else {
            picture = PictureChoice(reading: nil, segment: .image)
            Task { @MainActor in
                let reading = await task.value
                let untouched = !(picture?.touched ?? false) && items.first?.name == name
                apply(reading, choose: untouched)
            }
        }
    }

    private func apply(_ reading: PictureReading, choose: Bool) {
        let blanks = store.cutlings.filter { $0.kind == .text && !$0.fillInFields.isEmpty }
        let candidates = reading.candidates
        let kinds = Set(candidates.map(\.kind))
        let fillAvailable = reading.kind == .screenshot && blanks.contains { cutling in cutling.fillInFields.contains { $0.valueKind.map(kinds.contains) ?? false } }
        let fillFits = fillAvailable && blanks.contains { !FillInFinder.fill($0.fillInFields, with: candidates, pictures: FillACutlingView.picturesFill).isEmpty }
        guard reading.hasText || fillAvailable else {
            // Nothing in it to read: today's sheet, with no control.
            picture = nil
            return
        }
        var choice = picture ?? PictureChoice()
        choice.reading = reading
        choice.fillAvailable = fillAvailable
        for value in reading.values { choice.items[value.id] = PictureChoice.item(for: value) }
        let ticked = reading.ticked(saved: { store.findDuplicateText(value: $0) != nil })
        // A card number is never ticked; its row's page shows today's warning.
        choice.ticked = ticked.filter { id in choice.items[id]?.sensitiveContentTypes.isEmpty ?? true }
        if choose { choice.segment = reading.opening(fillFits: fillFits) }
        // A code kept as a picture is named for what it is.
        if reading.kind == .code, items.count == 1, PictureChoice.isPlaceholderName(items[0].name) {
            items[0].name = reading.codeName ?? String(localized: "QR Code")
        }
        picture = choice
        fetchLinkTitles(reading)
    }

    // MARK: - Multi Item Form

    @ViewBuilder
    private var multiItemFormContent: some View {
        Form {
            limitNotice
            Section {
                ForEach($items) { $item in
                    NavigationLink {
                        SharedItemDetailView(item: $item)
                    } label: {
                        SharedItemRow(item: item)
                    }
                }
                .onDelete { indexSet in
                    guard items.count > 1 else { return }
                    items.remove(atOffsets: indexSet)
                }
            } header: {
                Text("\(items.count) items")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .formStyle(.grouped)
    }

    // MARK: - Content Extraction

    private func extractSharedContent() async {
        guard let extensionItems = extensionContext.inputItems as? [NSExtensionItem] else {
            errorMessage = String(localized: "No content to save.")
            isLoading = false
            return
        }

        var extracted: [SharedItem] = []

        for item in extensionItems {
            guard let attachments = item.attachments else { continue }
            // Only use the parent item's title when there's a single attachment.
            // Share extensions bundle multiple attachments under one NSExtensionItem,
            // so using the shared title would give every item the same name.
            let itemTitle = attachments.count == 1
                ? (item.attributedTitle?.string ?? item.attributedContentText?.string)
                : nil

            for provider in attachments {
                shareLog.notice("share attachment types: \(provider.registeredTypeIdentifiers.joined(separator: ","), privacy: .public)")
                let providerName = provider.suggestedName
                let title = providerName ?? itemTitle

                if provider.hasItemConformingToTypeIdentifier(UTType.cutling.identifier) {
                    let data = await Self.data(from: provider, type: .cutling)
                    var payload: CutlingPayload?
                    do { payload = try data.map { try JSONDecoder().decode(CutlingPayload.self, from: $0) } }
                    catch { shareLog.error("cutling payload did not decode: \(String(describing: error), privacy: .public)") }
                    shareLog.notice("cutling payload bytes \(data?.count ?? -1) decoded \(payload != nil) image \(payload?.imageData?.count ?? -1)")
                    if let payload {
                        let original = payload.cutling
                        let resolvedColor = Cutling.color(fromHex: original.color ?? "") ?? Cutling.palette[original.color ?? ""] ?? Cutling.defaultTint
                        let triggers = Set(original.inputTypeTriggers ?? [])
                        switch original.kind {
                        case .text:
                            extracted.append(SharedItem(
                                name: original.name,
                                icon: original.icon,
                                color: resolvedColor,
                                content: .text(original.value),
                                inputTypeTriggers: triggers,
                                userSetInputType: original.userSetInputType,
                                autoDeleteEnabled: original.expiresAt != nil,
                                deleteAt: original.expiresAt ?? Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date(),
                                needsTitleFetch: false,
                                sensitiveContentTypes: SensitiveContentType.detect(in: original.plainValue),
                                format: original.format
                            ))
                        case .image:
                            if let imageData = payload.imageData {
                                extracted.append(SharedItem(
                                    name: original.name,
                                    icon: "photo",
                                    color: resolvedColor,
                                    content: .image(imageData),
                                    autoDeleteEnabled: original.expiresAt != nil,
                                    deleteAt: original.expiresAt ?? Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                                ))
                            }
                        }
                        continue
                    }
                }

                if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    if let data = await Self.imageBytes(from: provider) {
                        extracted.append(SharedItem(
                            name: title ?? String(localized: "Shared Image"),
                            icon: "photo",
                            content: .image(data)
                        ))
                        continue
                    }
                }

                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    if let result = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier),
                       let url = result as? URL, !url.isFileURL {
                        let suggestion = InputTypeCategory.suggest(from: url.absoluteString, defaultIcon: "link", defaultName: String(localized: "Shared URL"))
                        extracted.append(SharedItem(
                            name: title ?? suggestion.name,
                            icon: suggestion.icon,
                            content: .url(url),
                            inputTypeTriggers: suggestion.triggers,
                            needsTitleFetch: title == nil,
                            sensitiveContentTypes: SensitiveContentType.detect(in: url.absoluteString)
                        ))
                        continue
                    }
                }

                // Formatted text arrives as RTF beside the plain flavour.
                if provider.hasItemConformingToTypeIdentifier(UTType.rtf.identifier),
                   let result = try? await provider.loadItem(forTypeIdentifier: UTType.rtf.identifier),
                   let data = (result as? Data) ?? (result as? URL).flatMap({ try? Data(contentsOf: $0) }),
                   let markdown = RichText.markdown(fromRTF: data) {
                    let text = RichText.plainText(markdown)
                    let contentFallback = String(text.prefix(40)).components(separatedBy: .newlines).first ?? String(localized: "Shared Text")
                    let suggestion = InputTypeCategory.suggest(from: text, defaultIcon: "document", defaultName: contentFallback)
                    extracted.append(SharedItem(
                        name: title ?? suggestion.name,
                        icon: suggestion.icon,
                        content: .text(markdown),
                        inputTypeTriggers: suggestion.triggers,
                        sensitiveContentTypes: SensitiveContentType.detect(in: text),
                        format: .rich
                    ))
                    continue
                }

                // iOS 17 hands a cutling shared from the app as an unregistered dynamic type and a file URL, not as Cutling's
                // own type or a PNG: read the payload from whichever arrives, else the bytes as a picture.
                if let found = await Self.payloadOrPicture(from: provider) {
                    switch found {
                    case .payload(let payload):
                        let original = payload.cutling
                        let resolvedColor = Cutling.color(fromHex: original.color ?? "") ?? Cutling.palette[original.color ?? ""] ?? Cutling.defaultTint
                        switch original.kind {
                        case .text:
                            extracted.append(SharedItem(
                                name: original.name, icon: original.icon, color: resolvedColor, content: .text(original.value),
                                inputTypeTriggers: Set(original.inputTypeTriggers ?? []), userSetInputType: original.userSetInputType,
                                autoDeleteEnabled: original.expiresAt != nil,
                                deleteAt: original.expiresAt ?? Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date(),
                                needsTitleFetch: false, sensitiveContentTypes: SensitiveContentType.detect(in: original.plainValue),
                                format: original.format))
                        case .image:
                            if let imageData = payload.imageData {
                                extracted.append(SharedItem(name: original.name, icon: "photo", color: resolvedColor, content: .image(imageData),
                                                            autoDeleteEnabled: original.expiresAt != nil,
                                                            deleteAt: original.expiresAt ?? Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()))
                            }
                        }
                    case .picture(let data):
                        extracted.append(SharedItem(name: title ?? String(localized: "Shared Image"), icon: "photo", content: .image(data)))
                    }
                    continue
                }

                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    if let result = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier),
                       let text = result as? String {
                        let contentFallback = String(text.prefix(40)).components(separatedBy: .newlines).first ?? String(localized: "Shared Text")
                        let suggestion = InputTypeCategory.suggest(from: text, defaultIcon: "document", defaultName: contentFallback)
                        extracted.append(SharedItem(
                            name: title ?? suggestion.name,
                            icon: suggestion.icon,
                            content: .text(text),
                            inputTypeTriggers: suggestion.triggers,
                            sensitiveContentTypes: SensitiveContentType.detect(in: text),
                            format: TextFormat.looksLikeCode(text) ? .code : nil
                        ))
                        continue
                    }
                }
            }
        }

        let nameGroups = Dictionary(grouping: extracted.indices, by: { extracted[$0].name })
        for (_, indices) in nameGroups where indices.count > 1 {
            for (offset, index) in indices.enumerated() {
                extracted[index].name = "\(extracted[index].name) \(offset + 1)"
            }
        }

        if extracted.isEmpty {
            errorMessage = String(localized: "No content to save.")
        } else {
            items = extracted
        }
        if items.count == 1, case .image(let data) = items[0].content { await readPicture(data) }
        isLoading = false

        for i in items.indices {
            if items[i].needsTitleFetch, case .url(let url) = items[i].content {
                let itemID = items[i].id
                Task {
                    await fetchURLTitle(for: itemID, url: url)
                }
            }
        }
    }

    private func fetchURLTitle(for itemID: UUID, url: URL) async {
        guard let title = await InputTypeCategory.fetchURLTitle(from: url.absoluteString) else { return }
        guard let index = items.firstIndex(where: { $0.id == itemID }),
              items[index].needsTitleFetch else { return }
        items[index].name = title
        items[index].needsTitleFetch = false
    }

    /// A type's bytes however the sharing app registered them: an object (Data, a file URL) or only a data representation,
    /// which is all `loadItem` cannot always coerce on iOS 17.
    private static func data(from provider: NSItemProvider, type: UTType) async -> Data? {
        if let item = try? await provider.loadItem(forTypeIdentifier: type.identifier) {
            if let data = item as? Data { return data }
            if let url = item as? URL, let data = try? Data(contentsOf: url) { return data }
        }
        return await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in continuation.resume(returning: data) }
        }
    }

    private enum Found { case payload(CutlingPayload), picture(Data) }

    /// Whatever a provider holds that the typed branches missed: a cutling payload under any type or in a file it points to,
    /// else bytes that make a picture. Text is left to the text branches.
    private static func payloadOrPicture(from provider: NSItemProvider) async -> Found? {
        var blobs: [Data] = []
        for id in provider.registeredTypeIdentifiers {
            if id == UTType.fileURL.identifier || id == UTType.url.identifier {
                if let item = try? await provider.loadItem(forTypeIdentifier: id), let url = item as? URL, url.isFileURL,
                   let data = try? Data(contentsOf: url) { blobs.append(data) }
            } else if let data = await data(from: provider, type: UTType(id) ?? UTType(importedAs: id)) {
                blobs.append(data)
            }
        }
        for data in blobs {
            if let payload = try? JSONDecoder().decode(CutlingPayload.self, from: data) { return .payload(payload) }
        }
        for data in blobs where UIImage(data: data) != nil { return .picture(data) }
        return nil
    }

    /// A picture's bytes: as `public.image` in whatever form it comes, else from the first image type the provider lists.
    private static func imageBytes(from provider: NSItemProvider) async -> Data? {
        if let item = try? await provider.loadItem(forTypeIdentifier: UTType.image.identifier) {
            if let url = item as? URL, let data = try? Data(contentsOf: url) { return data }
            if let data = item as? Data { return data }
            if let image = item as? UIImage, let data = image.pngData() { return data }
        }
        for id in provider.registeredTypeIdentifiers {
            guard let type = UTType(id), type.conforms(to: .image) else { continue }
            if let data = await data(from: provider, type: type) { return data }
        }
        return nil
    }

    /// The cutling a shared item becomes, with the image's bytes for an image (its file is written when it is saved);
    /// nil when it is skipped as too long or already saved.
    private func makeCutling(_ item: SharedItem) -> (cutling: Cutling, imageData: Data?)? {
        let expiresAt = item.autoDeleteEnabled ? item.deleteAt : nil
        switch item.content {
        case .text(let text):
            if !item.fits(text) { return nil }
            if store.findDuplicateText(value: item.visibleText(text)) != nil { return nil }
            return (Cutling(
                name: item.name,
                value: text,
                icon: item.icon,
                kind: .text,
                expiresAt: expiresAt,
                color: Cutling.hexString(from: item.color),
                inputTypeTriggers: item.inputTypeTriggers.isEmpty ? nil : Array(item.inputTypeTriggers),
                userSetInputType: item.userSetInputType,
                format: item.format
            ), nil)

        case .url(let url):
            if store.findDuplicateText(value: url.absoluteString) != nil { return nil }
            return (Cutling(
                name: item.name,
                value: url.absoluteString,
                icon: item.icon,
                kind: .text,
                expiresAt: expiresAt,
                color: Cutling.hexString(from: item.color)
            ), nil)

        case .image(let data):
            if store.findDuplicateImage(data: data) != nil { return nil }
            return (Cutling(
                id: UUID(),
                name: item.name,
                value: "",
                icon: "photo",
                kind: .image,
                imageFilename: nil,
                expiresAt: expiresAt
            ), data)
        }
    }

    // MARK: - Save

    private func save() {
        let chosen = toSave
        // Auto-Delete is set once, on the picture's form, for every value saved from it.
        let expiry = (self.items.first?.autoDeleteEnabled ?? false, self.items.first?.deleteAt ?? Date())
        let items = picture?.segment == .text ? chosen.map { var item = $0; item.autoDeleteEnabled = expiry.0; item.deleteAt = expiry.1; return item } : chosen
        guard !items.isEmpty, !limitBlocks else { return }
        isSaving = true

        let textItemCount = items.filter {
            if case .text = $0.content { return true }
            if case .url = $0.content { return true }
            return false
        }.count
        let imageItemCount = items.filter {
            if case .image = $0.content { return true }
            return false
        }.count

        let currentTextCount = store.cutlings.filter { $0.kind == .text }.count
        let currentImageCount = store.cutlings.filter { $0.kind == .image }.count
        let currentTotal = store.cutlings.count

        if currentTotal + items.count > CutlingStore.maxTotalCutlings {
            limitAlertMessage = String(localized: "Adding \(items.count) items would exceed the maximum of \(CutlingStore.maxTotalCutlings) total cutlings.")
            showLimitAlert = true
            isSaving = false
            return
        }

        if textItemCount > 0 && currentTextCount + textItemCount > CutlingStore.maxTextCutlings {
            limitAlertMessage = String(localized: "Adding \(textItemCount) text items would exceed the maximum of \(CutlingStore.maxTextCutlings) text cutlings.")
            showLimitAlert = true
            isSaving = false
            return
        }

        if imageItemCount > 0 && currentImageCount + imageItemCount > CutlingStore.maxImageCutlings {
            limitAlertMessage = String(localized: "Adding \(imageItemCount) images would exceed the maximum of \(CutlingStore.maxImageCutlings) image cutlings.")
            showLimitAlert = true
            isSaving = false
            return
        }

        var addedIDs: [UUID] = []

        for item in items {
            guard let made = makeCutling(item) else { continue }
            var cutling = made.cutling
            if let data = made.imageData {
                guard let filename = store.saveImageData(data, for: cutling.id) else { continue }
                cutling.imageFilename = filename
            }
            store.add(cutling)
            addedIDs.append(cutling.id)
        }

        // If iCloud sync is on, block dismiss until the new cutlings reach the
        // server. Otherwise the keyboard's next CloudKit fetch could replace
        // local state with a remote snapshot that doesn't include them yet.
        if ShareCloudKitUpload.isSyncEnabled, !addedIDs.isEmpty {
            let snapshot = store.cutlings.filter { addedIDs.contains($0.id) }
            let imagesDir = store.imagesDirectory
            Task { @MainActor in
                await ShareCloudKitUpload.uploadAll(snapshot, imagesDirectory: imagesDir)
                dismiss()
            }
        } else {
            dismiss()
        }
    }
}

// MARK: - Inline CloudKit Uploader (Share / Action Extensions)

/// Awaitable CloudKit uploader used by share and action extensions so the new
/// cutlings reach the server before the extension dismisses. Without this, a
/// subsequent keyboard fetch can replace local state with a remote snapshot
/// that doesn't yet include the just-added items.
enum ShareCloudKitUpload {
    private static let log = Logger(subsystem: "com.matsuokengo.Cutling", category: "ShareCloudKitUpload")
    private static let containerID = "iCloud.com.matsuokengo.Cutling"
    private static let zoneName = "CutlingZone"
    private static let recordType = "Cutling"

    static var isSyncEnabled: Bool {
        UserDefaults(suiteName: appGroupID)?.bool(forKey: "iCloudSyncEnabled") ?? false
    }

    /// Uploads the given cutlings in parallel, capped by `timeout`. Returns the
    /// number that succeeded.
    @discardableResult
    static func uploadAll(
        _ cutlings: [Cutling],
        imagesDirectory: URL,
        timeout: Duration = .seconds(8)
    ) async -> Int {
        guard isSyncEnabled, !cutlings.isEmpty else { return cutlings.count }

        return await withTaskGroup(of: Int?.self) { group in
            group.addTask {
                var ok = 0
                await withTaskGroup(of: Bool.self) { inner in
                    for cutling in cutlings {
                        inner.addTask { await upload(cutling, imagesDirectory: imagesDirectory) }
                    }
                    for await success in inner where success { ok += 1 }
                }
                return ok
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return nil
            }
            let first = await group.next()
            group.cancelAll()
            return first.flatMap { $0 } ?? 0
        }
    }

    private static func upload(_ cutling: Cutling, imagesDirectory: URL) async -> Bool {
        await performUpload(cutling, imagesDirectory: imagesDirectory, allowZoneCreate: true)
    }

    private static func performUpload(
        _ cutling: Cutling,
        imagesDirectory: URL,
        allowZoneCreate: Bool
    ) async -> Bool {
        do {
            let container = CKContainer(identifier: containerID)
            let db = container.privateCloudDatabase
            let zoneID = CKRecordZone.ID(zoneName: zoneName)
            let record = buildRecord(for: cutling, zoneID: zoneID, imagesDirectory: imagesDirectory)
            _ = try await db.save(record)
            return true
        } catch let error as CKError where error.code == .serverRecordChanged {
            return true
        } catch let error as CKError where error.code == .zoneNotFound && allowZoneCreate {
            do {
                let container = CKContainer(identifier: containerID)
                let db = container.privateCloudDatabase
                let zoneID = CKRecordZone.ID(zoneName: zoneName)
                _ = try await db.save(CKRecordZone(zoneID: zoneID))
                return await performUpload(cutling, imagesDirectory: imagesDirectory, allowZoneCreate: false)
            } catch {
                log.error("Zone create failed: \(error.localizedDescription)")
                return false
            }
        } catch {
            log.error("Upload failed for \(cutling.id.uuidString): \(error.localizedDescription)")
            return false
        }
    }

    private static func buildRecord(for cutling: Cutling, zoneID: CKRecordZone.ID, imagesDirectory: URL) -> CKRecord {
        let recordID = CKRecord.ID(recordName: cutling.id.uuidString, zoneID: zoneID)
        let record = CKRecord(recordType: recordType, recordID: recordID)
        record["name"] = cutling.name as CKRecordValue
        record["value"] = cutling.value as CKRecordValue
        record["icon"] = cutling.icon as CKRecordValue
        record["kind"] = cutling.kind.rawValue as CKRecordValue
        record["sortOrder"] = cutling.sortOrder as CKRecordValue
        record["lastModifiedDate"] = cutling.lastModifiedDate as CKRecordValue
        if let expiresAt = cutling.expiresAt {
            record["expiresAt"] = expiresAt as CKRecordValue
        }
        if let color = cutling.color {
            record["color"] = color as CKRecordValue
        }
        if let triggers = cutling.inputTypeTriggers, !triggers.isEmpty {
            record["inputTypeTriggers"] = triggers as CKRecordValue
        }
        if CloudKitSchema.writesMetadataFields {
            record["createdDate"] = cutling.createdDate as CKRecordValue
            record["userSetInputType"] = (cutling.userSetInputType ? 1 : 0) as CKRecordValue
            if let format = cutling.format { record["format"] = format.rawValue as CKRecordValue }
        }
        if CloudKitSchema.writesPinnedField {
            record["pinned"] = (cutling.isPinned ? 1 : 0) as CKRecordValue
        }
        if cutling.kind == .image, let filename = cutling.imageFilename {
            let imageURL = imagesDirectory.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: imageURL.path) {
                record["imageAsset"] = CKAsset(fileURL: imageURL)
            }
        }
        return record
    }
}

// MARK: - SharedItemDetailView

struct SharedItemDetailView: View {
    @Binding var item: SharedItem
    @State private var showIconPicker = false

    var body: some View {
        Form {
            Section("Name") {
                switch item.content {
                case .text, .url:
                    TextField(String(localized: "e.g. Email"), text: $item.name)
                case .image:
                    TextField(String(localized: "e.g. Signature, QR Code"), text: $item.name)
                }
            }

            switch item.content {
            case .text, .url:
                Section("Icon") {
                    Button {
                        showIconPicker = true
                    } label: {
                        HStack {
                            Image(systemName: item.icon)
                                .font(.title2)
                                .foregroundStyle(item.color)
                                .frame(width: 36, height: 36)
                            Text("Change Icon")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .foregroundStyle(.primary)

                    HStack {
                        Text("Color")
                        Spacer()
                        if item.color != Cutling.defaultTint {
                            Button {
                                withAccessibleAnimation(.easeInOut(duration: 0.2)) {
                                    item.color = Cutling.defaultTint
                                }
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.subheadline)
                            }
                            .buttonStyle(.borderless)
                        }
                        ColorPicker("", selection: $item.color, supportsOpacity: false)
                            .labelsHidden()
                    }
                }
            case .image:
                EmptyView()
            }
            
            SensitiveContentWarning(types: item.sensitiveContentTypes)

            switch item.content {
            case .text(let text):
                Section {
                    item.styledText(text)
                        .frame(minHeight: 120, maxHeight: 650, alignment: .topLeading)
                } header: {
                    Text("Text")
                } footer: {
                    let visible = item.visibleText(text)
                    Text("\(visible.count) / \(CutlingStore.shared.textLimit(excluding: nil))")
                        .foregroundStyle(visible.count > CutlingStore.shared.textLimit(excluding: nil) - 500 ? .orange : .secondary)
                        .font(.caption)
                }

            case .url(let url):
                Section("Text") {
                    Text(url.absoluteString)
                        .frame(minHeight: 60, alignment: .topLeading)
                }

            case .image(let data):
                Section("Image") {
                    if let uiImage = loadDisplayImage(from: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 500)
                    }
                }
            }

            switch item.content {
            case .text, .url:
                InputTypePickerSection(selectedTriggers: $item.inputTypeTriggers, userSetInputType: $item.userSetInputType)
            default:
                EmptyView()
            }

            ExpirationPickerSection(autoDeleteEnabled: $item.autoDeleteEnabled, deleteAt: $item.deleteAt)
        }
        .scrollDismissesKeyboard(.interactively)
        .formStyle(.grouped)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showIconPicker) {
            IconPickerView(selectedIcon: $item.icon)
        }
    }
}

// MARK: - SharedItemRow

private struct SharedItemRow: View {
    let item: SharedItem

    var body: some View {
        HStack(spacing: 12) {
            thumbnail

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name.isEmpty ? String(localized: "Untitled") : item.name.onOneLine.limitingCombiningMarks())
                    .foregroundStyle(item.name.isEmpty ? .secondary : .primary)

                switch item.content {
                case .text(let text):
                    Text(item.visibleText(text).prefix(60))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                case .url(let url):
                    Text(url.host ?? url.absoluteString)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                case .image:
                    EmptyView()
                }
            }
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        switch item.content {
        case .image(let data):
            if let uiImage = loadDisplayImage(from: data, maxPixels: 300) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                iconPlaceholder(systemName: "photo", color: .secondary)
            }
        case .text:
            iconPlaceholder(systemName: item.icon, color: item.color)
        case .url:
            iconPlaceholder(systemName: "link", color: item.color)
        }
    }

    private func iconPlaceholder(systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .font(.title2)
            .foregroundStyle(color)
            .frame(width: 44, height: 44)
    }
}
