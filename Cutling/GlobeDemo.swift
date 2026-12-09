//
//  GlobeDemo.swift
//  Cutling
//
//  Switch to Cutling's picture: iOS's keyboard with the globe key held, the list of keyboards iOS opens over it, the touch
//  sliding up to Cutling and the keyboard turning into Cutling's. Drawn at the measures of iOS 27's keyboard and list on a
//  402 pt wide iPhone (the owner's screen recording of 3 Dec 2026, pixel-sampled), and filled from this device: the list
//  holds the person's own keyboards in iOS's order and iOS's own words (SettingsWords.plist, read from the runtime by
//  scripts/settings-words.py), and Cutling's keyboard shows the person's first cutlings. It takes no touch and VoiceOver
//  skips it (the line above it says the same).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

// MARK: - What the list shows on this device

/// The keyboard list iOS opens when the globe key is held, as this device has it.
struct GlobeMenuContent: Equatable {
    struct Row: Equatable {
        var title: String
        /// The grey line under a name: the letter layout (QWERTY) for iOS's own keyboards, the language for an app's.
        var detail: String?
        var isCutling = false
    }

    /// The first row, which opens Settings' keyboards ("Keyboard Settings…").
    var settingsRow = "Keyboard Settings…"
    var rows: [Row] = []
    /// The letters of the keyboard the person is on as the list opens: its layout's three rows.
    var letters = KeyLetters.qwerty

    /// The keyboard the person is on as the list opens, which iOS shows lit: the first that is not Cutling.
    var currentRow: Int { rows.firstIndex { !$0.isCutling } ?? 0 }
    var cutlingRow: Int { rows.firstIndex(where: \.isCutling) ?? max(0, rows.count - 1) }

    @MainActor static func current() -> GlobeMenuContent {
        let table = Bundle.main.url(forResource: "SettingsWords", withExtension: "plist")
            .flatMap { NSDictionary(contentsOf: $0) as? SettingsWords.Table } ?? [:]
        let languages = SettingsMiniatureContent.deviceLanguages
        let words = SettingsWords.resolve(table, newSystem: true, languages: languages)
        let ui = SettingsWords.language(among: Array((table["new"] ?? [:]).keys), for: languages)
        return make(keyboards: UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? [],
                    words: words, names: table["keyboardNames"]?["all"] ?? [:],
                    cutlingName: SettingsMiniatureContent.current().keyboardName,
                    uiLanguage: ui, deviceLanguage: languages.first ?? "en_US")
    }

    /// The list for the keyboards iOS keeps in `AppleKeyboards` ("en_GB@sw=QWERTY;hw=Automatic", "emoji@sw=Emoji", an
    /// app's keyboard by its bundle identifier), in that order. Another app's keyboard is left out: its name is not readable.
    static func make(keyboards: [String], words: SettingsWords, names: [String: String], cutlingName: String,
                     uiLanguage: String, deviceLanguage: String) -> GlobeMenuContent {
        var content = GlobeMenuContent()
        if !words.keyboardSettings.isEmpty { content.settingsRow = words.keyboardSettings }
        // Cutling's keyboard declares English; iOS writes an app keyboard's language under its name, in the person's words.
        let cutlingRow = Row(title: cutlingName, detail: Locale(identifier: uiLanguage).localizedString(forLanguageCode: "en"), isCutling: true)
        var firstLayout: String?
        for keyboard in keyboards {
            if keyboard.hasPrefix("com.matsuokengo.Cutling") {
                if !content.rows.contains(where: \.isCutling) { content.rows.append(cutlingRow) }
                continue
            }
            guard let at = keyboard.firstIndex(of: "@") else { continue }
            let identifier = String(keyboard[..<at])
            let layout = keyboard[keyboard.index(after: at)...].split(separator: ";")
                .first { $0.hasPrefix("sw=") }.map { String($0.dropFirst(3)) } ?? ""
            if identifier.hasPrefix("emoji") {
                content.rows.append(Row(title: words.emoji.isEmpty ? "Emoji" : words.emoji))
                continue
            }
            // A layout iOS names under the keyboard: the letters' family (QWERTY-Indonesian is a QWERTY).
            let family = String(layout.split(separator: "-").first ?? "")
            if firstLayout == nil { firstLayout = family }
            content.rows.append(Row(title: name(of: identifier, in: names), detail: words.layouts[family]))
        }
        if !content.rows.contains(where: { !$0.isCutling }) {
            // No list to read (a fresh simulator): the keyboard iOS gives the device's language, then Emoji.
            let identifier = deviceLanguage.replacingOccurrences(of: "-", with: "_")
            content.rows.insert(contentsOf: [Row(title: name(of: identifier, in: names), detail: words.layouts["QWERTY"]),
                                             Row(title: words.emoji.isEmpty ? "Emoji" : words.emoji)], at: 0)
        }
        if !content.rows.contains(where: \.isCutling) { content.rows.append(cutlingRow) }
        content.letters = KeyLetters.for(layout: firstLayout ?? "QWERTY")
        return content
    }

    /// A keyboard's own name, as iOS shows it in the list: its UI-LanguageIndicator ("English (UK)"), else its language's
    /// name in that language ("日本語").
    private static func name(of identifier: String, in names: [String: String]) -> String {
        let base = identifier.split(separator: "-").first.map(String.init) ?? identifier
        let language = base.split(separator: "_").first.map(String.init) ?? base
        if let name = names[identifier] ?? names[base] ?? names[language] { return name }
        return Locale(identifier: base).localizedString(forIdentifier: base) ?? identifier
    }
}

/// The letter keys of a layout, row by row, as iOS's phone keyboard has them.
struct KeyLetters: Equatable {
    var rows: [String]
    static let qwerty = KeyLetters(rows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"])
    static let qwertz = KeyLetters(rows: ["qwertzuiop", "asdfghjkl", "yxcvbnm"])
    static let azerty = KeyLetters(rows: ["azertyuiop", "qsdfghjklm", "wxcvbn"])
    static func `for`(layout: String) -> KeyLetters {
        switch layout {
        case "QWERTZ": .qwertz
        case "AZERTY": .azerty
        default: .qwerty
        }
    }
}

// MARK: - The picture

struct GlobeDemo: View {
    /// The globe is a key of the bottom row (iPhones with a home button, iPads), not under the keys.
    var globeInRow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var state: GlobeDemoState
    private let menu: GlobeMenuContent
    private let cards: [Cutling]

    /// iOS 27's keyboard on a 402 pt wide iPhone: 311 pt from its top edge to the screen's bottom.
    static let width: CGFloat = 402
    static let keyboardHeight: CGFloat = 311
    /// The list's measures: 271 pt wide from 4.6 pt in, rows 51 pt apart inside 11.5 pt, its bottom 233 pt under the
    /// keyboard's top edge; names 27.8 pt in, the lit row a capsule 11 pt in.
    static let menuLeft: CGFloat = 4.6
    static let menuWidth: CGFloat = 271
    static let menuRow: CGFloat = 51
    static let menuPadding: CGFloat = 11.5
    static let menuBottom: CGFloat = 233

    /// A moment of the loop to hold (previews and proof shots); nil plays the loop.
    private let heldAt: Double?

    @MainActor init(globeInRow: Bool = false, heldAt: Double? = nil, menu: GlobeMenuContent? = nil) {
        self.globeInRow = globeInRow
        self.heldAt = heldAt
        self.menu = menu ?? GlobeMenuContent.current()
        cards = Self.cards(from: CutlingStore.shared.cutlings)
        let reduced = unsafe UIAccessibility.isReduceMotionEnabled
        if let start = heldAt ?? (reduced ? GlobeDemoScript.stillAt : nil) {
            _state = State(initialValue: GlobeDemoScript.state(at: start))
        } else {
            _state = State(initialValue: GlobeDemoState())
        }
    }

    /// Cutling's keyboard as it looks once someone has saved a few: the person's own text cutlings first, then the app's
    /// examples (the screenshots' words, translated), so the switch always lands on a full keyboard. Four cards fill
    /// its two visible rows.
    private static func cards(from library: [Cutling]) -> [Cutling] {
        let own = library.filter { $0.kind == .text && !$0.value.isEmpty }
        let examples = [
            Cutling(name: String(localized: "Home Address", comment: "Snapshot seed data"),
                    value: String(localized: "123 Main Street, Apt 4B\nNew York, NY 10001", comment: "Snapshot seed data"),
                    icon: "house.fill", color: "blue"),
            Cutling(name: String(localized: "Email Signature", comment: "Snapshot seed data"),
                    value: String(localized: "Best regards,\nAlex Chen\nalex@example.com", comment: "Snapshot seed data"),
                    icon: "envelope.fill", color: "purple"),
            Cutling(name: String(localized: "Bank Account", comment: "Snapshot seed data"),
                    value: String(localized: "IBAN: DE89 3704 0044 0532 0130 00", comment: "Snapshot seed data"),
                    icon: "banknote.fill", color: "green"),
            Cutling(name: String(localized: "Phone Number", comment: "Snapshot seed data"), value: "+1 (555) 234-5678",
                    icon: "phone.fill", color: "teal"),
        ]
        // Each card reads its one line as the keyboard does, from the preview the store makes on a save.
        let shown = examples.map { example -> Cutling in var card = example; card.refreshPreview(); return card }
        return Array((own + shown.filter { example in !own.contains { $0.name == example.name } }).prefix(4))
    }

    private var menuHeight: CGFloat { 2 * Self.menuPadding + CGFloat(menu.rows.count + 1) * Self.menuRow }
    /// How far the list rises above the keyboard's top edge, with 8 pt to spare.
    private var overhang: CGFloat { max(0, menuHeight - Self.menuBottom + 8) }
    var size: CGSize { CGSize(width: Self.width, height: Self.keyboardHeight + overhang) }

    private var globeCenter: CGPoint {
        globeInRow ? CGPoint(x: 67.8, y: overhang + 213.2) : CGPoint(x: 43, y: overhang + 267)
    }
    private func rowCenter(_ index: Int) -> CGPoint {
        let top = overhang + Self.menuBottom - menuHeight + Self.menuPadding
        return CGPoint(x: Self.menuLeft + Self.menuWidth / 2, y: top + CGFloat(index + 1) * Self.menuRow + Self.menuRow / 2)
    }

    var body: some View {
        picture
            .frame(width: size.width, height: size.height)
            .opacity(state.dissolved ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: reduceMotion) { await run() }
    }

    private var dark: Bool { colorScheme == .dark }
    private var keyboardFill: Color { dark ? Color(red: 43 / 255, green: 43 / 255, blue: 45 / 255) : Color(red: 221 / 255, green: 222 / 255, blue: 229 / 255) }
    private var keyFill: Color { dark ? Color(red: 108 / 255, green: 108 / 255, blue: 112 / 255) : .white }
    private var menuFill: Color { dark ? Color(red: 37 / 255, green: 37 / 255, blue: 39 / 255) : Color(red: 248 / 255, green: 248 / 255, blue: 251 / 255) }
    private var litFill: Color { dark ? Color.white.opacity(0.12) : Color(red: 229 / 255, green: 230 / 255, blue: 235 / 255) }

    private var picture: some View {
        ZStack(alignment: .topLeading) {
            // The keyboard: its top corners rounded as iOS 26's, its bottom the screen's.
            UnevenRoundedRectangle(topLeadingRadius: 26, bottomLeadingRadius: 52, bottomTrailingRadius: 52, topTrailingRadius: 26, style: .continuous)
                .fill(keyboardFill)
                .frame(width: Self.width, height: Self.keyboardHeight)
                .offset(y: overhang)
            ZStack(alignment: .topLeading) {
                appleKeys.opacity(state.cutlingKeys ? 0 : 1)
                cutlingKeys.opacity(state.cutlingKeys ? 1 : 0)
            }
            .offset(y: overhang)
            if !globeInRow {
                glyph("globe", width: 27, height: 27).foregroundStyle(globeTint).position(globeCenter)
                glyph("mic", width: 18.7, height: 28.6).position(x: 357.8, y: overhang + 267)
            }
            if state.listOpen { list.transition(.opacity) }
            if state.markVisible {
                touchMark
                    .position(state.markOnName ? rowCenter(menu.cutlingRow) : globeCenter)
                    .transition(.opacity)
            }
        }
        .foregroundStyle(.primary)
    }

    /// The globe greys while its list is open, as iOS draws it.
    private var globeTint: Color { state.listOpen ? Color(.systemGray) : .primary }

    private func glyph(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        Image(systemName: name).resizable().fontWeight(.light).aspectRatio(contentMode: .fit).frame(width: width, height: height)
    }

    // MARK: Apple's keyboard (measured: keys 43.9 pt tall on a 55.2 pt pitch, letters 39.5 pt apart)

    private static let rowTops: [CGFloat] = [25.7, 80.9, 136.1, 191.3]
    private static let keyHeight: CGFloat = 43.9

    private func key(x: CGFloat, row: Int, width: CGFloat, @ViewBuilder label: () -> some View) -> some View {
        RoundedRectangle(cornerRadius: 8.5, style: .continuous).fill(keyFill)
            .frame(width: width, height: Self.keyHeight)
            .overlay { label() }
            .offset(x: x, y: Self.rowTops[row])
    }

    private func letter(_ character: Character) -> some View {
        Text(String(character)).font(.system(size: 24, weight: .light))
    }

    private var appleKeys: some View {
        let rows = menu.letters.rows.map(Array.init)
        let ten = rows.count > 1 && rows[1].count == 10
        return ZStack(alignment: .topLeading) {
            ForEach(Array(rows[0].enumerated()), id: \.offset) { index, character in
                key(x: 7.2 + CGFloat(index) * 39.5, row: 0, width: 32.3) { letter(character) }
            }
            ForEach(Array(rows[1].enumerated()), id: \.offset) { index, character in
                key(x: (ten ? 7.2 : 26.6) + CGFloat(index) * 39.5, row: 1, width: ten ? 32.3 : 32.7) { letter(character) }
            }
            key(x: 7.2, row: 2, width: 44.2) { glyph("shift", width: 21, height: 19) }
            ForEach(Array(rows[2].enumerated()), id: \.offset) { index, character in
                key(x: 66.4 + CGFloat(index) * 39.5, row: 2, width: 32.4) { letter(character) }
            }
            key(x: 350.6, row: 2, width: 44.6) { glyph("delete.left", width: 23, height: 18) }
            key(x: 7.5, row: 3, width: 41.6) { Text(verbatim: "123").font(.system(size: 18)) }
            if globeInRow {
                key(x: 46.6, row: 3, width: 42.4) { glyph("globe", width: 21, height: 21).foregroundStyle(globeTint) }
            } else {
                key(x: 56.6, row: 3, width: 41.9) { glyph("face.smiling", width: 22, height: 22) }
            }
            key(x: 106, row: 3, width: 190) { EmptyView() }
            key(x: 303.5, row: 3, width: 91.3) { glyph("return.left", width: 19.8, height: 17) }
        }
    }

    // MARK: Cutling's keyboard (measured: two columns of cards 191 pt wide, rows 63 pt apart, a 45 pt key row)

    private var cutlingKeys: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(cards.enumerated()), id: \.offset) { index, cutling in
                card(cutling)
                    .frame(width: 191.1, height: 56, alignment: .topLeading)
                    .background(keyFill, in: RoundedRectangle(cornerRadius: 7.8, style: .continuous))
                    .offset(x: index % 2 == 0 ? 6.8 : 204.4, y: 34.4 + CGFloat(index / 2) * 63)
            }
            key(x: 6.8, row: 3, width: 53.2) { glyph("delete.left", width: 23, height: 18) }
                .offset(y: -13.3)
            key(x: 66.1, row: 3, width: 53.1) { Image("cutling.badge.plus").font(.system(size: 20, weight: .light)) }
                .offset(y: -13.3)
            key(x: 125.7, row: 3, width: 159.1) { EmptyView() }
                .offset(y: -13.3)
            key(x: 291.3, row: 3, width: 104.2) { glyph("return.left", width: 19.8, height: 17) }
                .offset(y: -13.3)
        }
    }

    /// A card at the keyboard's own phone measures (KeyStyle): a 13 pt icon and 14 pt semibold name 4 pt apart, the
    /// value in 12 pt drawn as the keyboard draws it, inside 10 pt.
    private func card(_ cutling: Cutling) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: cutling.icon).symbolRenderingMode(.hierarchical).font(.system(size: 13)).foregroundStyle(cutling.tintColor)
                Text(cutling.shownName).font(.system(size: 14, weight: .semibold)).lineLimit(1)
            }
            cutling.displayText(pillSize: 12).font(.system(size: 12)).foregroundStyle(.secondary)
                .lineLimit(2).multilineTextAlignment(.leading)
        }
        .padding(10)
    }

    // MARK: The list

    private var list: some View {
        let lit = state.rowLit ? menu.cutlingRow : menu.currentRow
        return VStack(alignment: .leading, spacing: 0) {
            Text(menu.settingsRow).font(.system(size: 17))
                .frame(maxWidth: .infinity, minHeight: Self.menuRow, alignment: .leading)
                .padding(.horizontal, 27.8)
            ForEach(Array(menu.rows.enumerated()), id: \.offset) { index, row in
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.title).font(.system(size: 17)).lineLimit(1)
                    if let detail = row.detail { Text(detail).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1) }
                }
                .padding(.horizontal, 16.8)
                .frame(maxWidth: .infinity, minHeight: Self.menuRow, alignment: .leading)
                .background(index == lit ? litFill : .clear, in: Capsule())
                .padding(.horizontal, 11)
            }
        }
        .padding(.vertical, Self.menuPadding)
        .frame(width: Self.menuWidth, height: menuHeight, alignment: .top)
        .background(menuFill, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color.black.opacity(dark ? 0.5 : 0.12), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.14), radius: 18, y: 6)
        .offset(x: Self.menuLeft, y: overhang + Self.menuBottom - menuHeight)
    }

    private var touchMark: some View {
        Circle()
            .fill(dark ? Color(red: 200 / 255, green: 200 / 255, blue: 208 / 255).opacity(0.3) : Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.3))
            .overlay(Circle().strokeBorder(dark ? Color.white.opacity(0.75) : Color(red: 60 / 255, green: 60 / 255, blue: 67 / 255).opacity(0.45), lineWidth: 2))
            .frame(width: 44, height: 44)
            .scaleEffect(state.pressed ? 0.86 : 1)
    }

    // MARK: Loop

    private func run() async {
        guard heldAt == nil else { return }
        guard !reduceMotion else {
            state = GlobeDemoScript.state(at: GlobeDemoScript.stillAt)
            return
        }
        let clock = ContinuousClock()
        while !Task.isCancelled {
            let start = clock.now
            for (at, event) in GlobeDemoScript.steps {
                do { try await clock.sleep(until: start + .seconds(at)) } catch { return }
                if event == .dissolve {
                    withAnimation(.easeOut(duration: 0.2)) { state.dissolved = true }
                    do { try await clock.sleep(until: start + .seconds(at + 0.2)) } catch { return }
                    var first = GlobeDemoState()
                    first.dissolved = true
                    var plain = Transaction(); plain.disablesAnimations = true
                    withTransaction(plain) { state = first }
                    withAnimation(.easeIn(duration: 0.2)) { state.dissolved = false }
                } else {
                    var next = GlobeDemoScript.state(at: at)
                    // The mark glides back unseen: it is moved with its fade, so its position never jumps.
                    if event == .glideBack { next.markVisible = false }
                    withAnimation(Self.animation(for: event)) { state = next }
                }
            }
            do { try await clock.sleep(until: start + .seconds(GlobeDemoScript.period)) } catch { return }
        }
    }

    private static func animation(for event: GlobeDemoEvent) -> Animation? {
        switch event {
        case .markOn: .easeOut(duration: 0.2)
        case .press: .easeOut(duration: 0.1)
        // iOS's list stands at once under the held finger (filmed: one frame to the next), and its lit row follows the
        // finger at once.
        case .openList: nil
        case .slideToName: .timingCurve(0.5, 0, 0.5, 1, duration: 0.6)
        case .lightRow: nil
        case .release: .easeOut(duration: 0.2)
        case .glideBack: .timingCurve(0.5, 0, 0.5, 1, duration: 0.6)
        case .dissolve: .easeOut(duration: 0.2)
        }
    }
}

/// The picture shrunk to fit the room it is given, keeping its shape, at its leading edge.
struct GlobeDemoFitted: View {
    var globeInRow = false
    let room: CGSize

    var body: some View {
        let demo = GlobeDemo(globeInRow: globeInRow)
        let size = demo.size
        let scale = min(1, room.width / size.width, room.height / size.height)
        demo
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
    }
}

#Preview("Globe held, list open") { GlobeDemo(heldAt: 1.6) }
#Preview("Finger on Cutling") { GlobeDemo(heldAt: 2.7) }
#Preview("Cutling's keyboard") { GlobeDemo(heldAt: 3.2) }
/// The list of the owner's phone in the 3 Dec 2026 recording, to lay the picture over that frame.
#Preview("Recorded phone's list") {
    GlobeDemo(heldAt: 2.7, menu: GlobeMenuContent(settingsRow: "Keyboard Settings…", rows: [
        .init(title: "English (UK)", detail: "QWERTY"), .init(title: "English & Bahasa Indonesia", detail: "QWERTY"),
        .init(title: "Emoji"), .init(title: "日本語かな"), .init(title: "日本語ローマ字"), .init(title: "简体拼音"),
        .init(title: "Cutling", detail: "English", isCutling: true),
    ]))
}
#endif
