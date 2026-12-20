//
//  IconPickerView.swift
//  Cutling
//
//  Choose Icon, laid out as Shortcuts lays out its own (iOS 27): a close button, the icon large on its colour with a
//  glow, the colours as a grid of swatches in one card, then Search Symbols and every category of symbols in another,
//  one scroll. Picking a colour or a symbol changes the preview at once and the sheet stays open. Without a colour
//  binding (the Share extension's cards have no colour) only the symbols show.
//
//  Every number here is measured on Shortcuts' own sheet (iPad Air 13-inch, iOS 27.2, light and dark; the films and
//  sheets are named in docs/plans/release-2.0/proof/shortcuts-cards.md).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import PhotosUI
import SwiftUI
import os

#if os(iOS)
/// The icon's place in the scrolling content, handed up to the layer the icon is drawn in. An anchor is resolved in the
/// reader's own space in the same layout pass, so the icon stands on its place whatever lies between the two: two
/// separately measured origins put it 45 pt low on one iPhone and at the sheet's top edge, clipped, on another.
/// A scroll changes this preference alone, so it re-evaluates the icon, never the 1,300 symbols under it.
private struct IconSlot: PreferenceKey {
    struct Places {
        /// The icon's place in the content.
        var slot: Anchor<CGRect>?
        /// The sheet's area, whose safe area's top is the bar's lower edge.
        var area: Anchor<CGRect>?
    }
    static let defaultValue = Places()
    static func reduce(value: inout Places, nextValue: () -> Places) {
        let next = nextValue()
        value.slot = value.slot ?? next.slot
        value.area = value.area ?? next.area
    }
}
#endif

struct IconPickerView: View {
    @Binding var selectedIcon: String
    var color: Binding<Color>?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var searchText = ""
    /// The search field has the keyboard.
    @State private var searchFocused = false
    /// Searching, as Shortcuts shows it: from the moment the field is pressed until the round × ends it, the colours step
    /// aside, the symbols' card rises under the icon and the × stands beside the field (filmed on iOS 27.2).
    @State private var searchShown = false
    /// The sheet's top bar height: none on the iPhone Duo's outer screen, where the close button moves to the side column.
    @State private var topInset: CGFloat = 56
    /// The colour card's inner width, which sets how many wells a row holds.
    @State private var swatchRowWidth: CGFloat = 364
    /// The symbol card's inner width, which sets how many symbols a row holds.
    @State private var symbolRowWidth: CGFloat = 384
    /// While the keyboard is up on a sheet the system lifts (the iPad's), how far the content was scrolled for it: the
    /// content is held that much taller than the sheet, so the scroll stays when a search leaves one row of results,
    /// as Shortcuts' does. Back to 0 as the keyboard goes, when a short page falls back to the top.
    @State private var keyboardLift: CGFloat = 0
    #if os(iOS) && MAIN_APP
    /// Search Symbols' mic (the extensions that show Choose Icon do not record).
    @State private var dictation = SearchDictation()
    #endif
    #if os(macOS)
    /// The large icon has scrolled under the top bar: the Mac then shows it small in the bar's middle.
    @State private var iconInBar = false
    #endif

    init(selectedIcon: Binding<String>, color: Binding<Color>? = nil) {
        _selectedIcon = selectedIcon
        self.color = color
    }

    // MARK: Shortcuts' measures

    /// The colour card's corners: 32 pt, the symbol card's 36 pt, both continuous (fitted on Shortcuts' iPad sheet, the
    /// edge of every pixel row of each corner against continuous corners of 26 to 40 pt).
    static let colourCardCorner: CGFloat = 32
    static let symbolCardCorner: CGFloat = 36
    /// The icon: 89.5 pt with a 22.5 pt corner, its glyph 44 pt.
    static let iconSide: CGFloat = 89.5
    /// The icon in the bar once the content has scrolled: 26.7 pt, a third of its place lower than the bar's top.
    static let barIconSide: CGFloat = 26.7
    /// How far the content scrolls while the icon shrinks into the bar (42 pt of scroll took it from 89.5 to 71 pt).
    static let collapseDistance: CGFloat = 146
    /// The bar icon's middle above the bar's lower edge (24.5 pt under the sheet's top, under a 56 pt bar).
    static let barIconLift: CGFloat = 31.5
    /// The field rises and falls in one move, fast at first and slowing with no overshoot.
    static let searchMotion = Animation.smooth(duration: 0.36)

    /// Shortcuts' fifteen colours in its order, each as its well's lowest row shows it in light and in dark (a line fitted
    /// through every pixel row of each well; it offers no colour wheel, and a card keeps a colour it already has).
    private static let palette: [(light: String, dark: String)] = [
        ("fa5564", "ed5157"), ("ff7c5c", "fc7351"), ("f7a145", "f39936"), ("fab800", "e5ba00"), ("37c553", "1cbb44"),
        ("00cba7", "00c2a0"), ("00aff6", "5cc0ea"), ("1181ff", "0b84ff"), ("3b5cbe", "3b5cbe"), ("7f4bbe", "7341ae"),
        ("b671e2", "a864d5"), ("f583d2", "e873c4"), ("7e8994", "77828d"), ("88a38d", "88a38d"), ("a78a6a", "b39878"),
    ]
    /// One of the fifteen: its place, the colour a card stores when it is picked (the light one), and its darker twin.
    private struct Well: Identifiable {
        let id: Int
        let light: Color
        let dark: Color
    }
    private static let wells: [Well] = palette.enumerated().map { place, hex in
        Well(id: place, light: Cutling.color(fromHex: hex.light) ?? .gray, dark: Cutling.color(fromHex: hex.dark) ?? .gray)
    }

    /// The well a colour belongs to: the nearest of the fifteen, so a card opens with its colour ringed as a shortcut
    /// does, also when it carries one of the older colour names. `exact` is true when it is that well's own colour.
    static func well(of color: Color) -> (index: Int, exact: Bool) {
        let c = color.resolve(in: EnvironmentValues())
        var best = (index: 0, distance: Float.infinity)
        for well in wells {
            let s = well.light.resolve(in: EnvironmentValues())
            let distance = (c.red - s.red) * (c.red - s.red) + (c.green - s.green) * (c.green - s.green) + (c.blue - s.blue) * (c.blue - s.blue)
            if distance < best.distance { best = (well.id, distance) }
        }
        // Within three levels a channel: the wells' colours before they were measured to the last level sat one level away.
        return (best.index, best.distance < 3 * (3.0 / 255) * (3.0 / 255))
    }

    /// A colour as Shortcuts draws it in this appearance: one of the fifteen takes its darker twin in dark mode, any other
    /// colour stays as it is.
    static func shown(_ color: Color, in scheme: ColorScheme) -> Color {
        guard scheme == .dark else { return color }
        let well = well(of: color)
        return well.exact ? wells[well.index].dark : color
    }

    /// Shortcuts' fill for a colour: the colour mixed with 13 % white at the top, the colour itself at the bottom, a
    /// straight line between (every well, light and dark: 13.0 %, within 0.03; SwiftUI's `.gradient` shifts it twice as far).
    static func fill(_ color: Color) -> LinearGradient {
        let c = color.resolve(in: EnvironmentValues())
        let lift: Float = 0.13
        let top = Color(red: Double(c.red + (1 - c.red) * lift), green: Double(c.green + (1 - c.green) * lift),
                        blue: Double(c.blue + (1 - c.blue) * lift))
        return LinearGradient(colors: [top, color], startPoint: .top, endPoint: .bottom)
    }

    private var tint: Color { Self.shown(color?.wrappedValue ?? Cutling.defaultTint, in: colorScheme) }

    #if os(iOS)
    /// Shortcuts draws its symbols in iOS's system grey in light (142, 142, 147) and a lighter grey in dark (174, 174, 178).
    static let symbolGrey = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 174 / 255, green: 174 / 255, blue: 178 / 255, alpha: 1) : .systemGray })
    /// The search field and the round × beside it: the label colour at 7 % (237 on the white card, 68 on the dark one).
    static let fieldFill = UIColor.label.withAlphaComponent(0.07)
    #else
    static let symbolGrey = Color(nsColor: .systemGray)
    #endif

    /// The sheet behind the cards: neutral greys, 244 in light and 35 in dark, not the grouped background's blue-greys
    /// (Shortcuts' own is a material that reads 243 to 245 and 34 to 36 from place to place).
    private var sheetFill: Color {
        #if os(iOS)
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 35 / 255, green: 35 / 255, blue: 34 / 255, alpha: 1) : UIColor(white: 244 / 255, alpha: 1) })
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    /// The cards: white in light, (54, 54, 56) in dark.
    private var cardFill: Color {
        #if os(iOS)
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 54 / 255, green: 54 / 255, blue: 56 / 255, alpha: 1) : .white })
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    /// The icon's top under the bar: 8 pt, or 53 pt under the sheet's top where no bar holds the close button (the Duo).
    private var iconTop: CGFloat { max(8, 53 - topInset) }

    var body: some View {
        NavigationStack {
            // The sheet's width sets each card's columns. A GeometryReader takes the width it is offered, never its content's:
            // measured on the scroll view or the cards, the columns kept the screen's width the iPad's sheet first laid out at.
            GeometryReader { sheet in
            ScrollView {
                // The icon's place and the colours stay made: the icon is drawn from the place's anchor, and a lazy stack let
                // go of that row once scrolled far, taking the small icon out of the bar. The symbol card's rows are one
                // lazy stack of their own, so only the rows on screen are made (a stack of 32 grids made all 6,000 cells).
                VStack(spacing: 0) {
                    // 64 pt from the icon to the colours under a top bar, 34 pt where the close button sits in the side
                    // column (the iPhone Duo's outer screen), as Shortcuts measures on each; 16 pt between the cards.
                    preview.padding(.top, iconTop).padding(.bottom, (topInset > 30 ? 48 : 18) + 16)
                    // Shortcuts blurs its colours away as the symbols rise into their place, with no scaling (filmed, iOS 27.2).
                    if let color, !searchShown {
                        colorCard(color).padding(.bottom, 16).transition(.modifier(active: BlurFade(amount: 1), identity: BlurFade(amount: 0)))
                    }
                    LazyVStack(spacing: 0) {
                        searchRow
                        // The rows straight in the lazy stack: wrapped in a view of their own they were one child, made whole and
                        // spaced by the stack's default.
                        let rows = IconPickerSymbols.rows(query: searchText, rowWidth: symbolRowWidth, pictures: pictureIcons)
                        let lastRow = rows.last?.id
                        // A card saved before Choose Icon held every symbol filled still marks its symbol's cell.
                        let chosen = Cutling.filledSymbolName(ShortcutsSymbolCatalog.drawing(of: selectedIcon))
                        ForEach(rows) { row in
                            IconPickerSymbols.RowView(row: row, last: row.id == lastRow, chosen: chosen, query: searchText,
                                                      rowWidth: symbolRowWidth, fill: cardFill) { selectedIcon = $0 }
                                .equatable()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .frame(minHeight: keyboardLift > 0 ? sheet.size.height + keyboardLift : nil, alignment: .top)
            }
            .scrollDismissesKeyboard(.immediately)
            // Shortcuts' top edge is iOS 26's soft scroll edge: content fades under the close button with no band, where
            // the hard style drew a lighter strip with a line under it (filmed while searching, iOS 27.2).
            .modifier(SoftTopEdge())
            .onChange(of: sheet.size.width, initial: true) { _, width in
                swatchRowWidth = max(48, width - 32 - 44)
                symbolRowWidth = max(50, width - 32 - 24)
            }
            }
            #if os(iOS)
            // The sheet's area, for the icon's layer over the stack.
            .transformAnchorPreference(key: IconSlot.self, value: .bounds) { $0.area = $1 }
            #endif
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
            #if os(iOS)
            .background(sheetFill)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(macOS)
                // Once the large icon has scrolled away, the icon sits small in the middle of the bar.
                ToolbarItem(placement: .principal) {
                    IconTile(symbol: selectedIcon, tint: tint, side: Self.barIconSide, corner: 7, glyph: 13)
                        .opacity(iconInBar ? 1 : 0)
                        .animation(.easeOut(duration: 0.2), value: iconInBar)
                        .accessibilityHidden(!iconInBar)
                }
                #endif
                // Shortcuts' sheet has only a close button, on iPhone and iPad alike; a pick shows at once.
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(Text("Close"))
                        .accessibilityIdentifier("iconPickerClose")
                }
            }
        }
        #if os(iOS)
        // The icon itself, over the whole stack, the bar included: under the bar's soft edge it faded away as it shrank
        // into the bar, where Shortcuts' stays sharp in the bar's middle.
        .overlayPreferenceValue(IconSlot.self) { places in
            GeometryReader { layer in
                if let slot = places.slot, let area = places.area {
                    // The bar's lower edge in this layer: the sheet area's top, which begins under the bar (the area's
                    // safe area added to it counted the bar twice, 56 pt; filmed on iPhone 18 Pro, iOS 27.2).
                    // With no bar (the iPhone Duo's outer screen, its close button in the side column) Shortcuts still keeps
                    // the small icon at the top, 53 pt above the large one's middle, over the symbols (iOS 27.2).
                    CollapsingIcon(slot: layer[slot], barLine: layer[area].minY, symbol: selectedIcon, tint: tint,
                                   restTop: iconTop, barCentre: topInset > 30 ? -Self.barIconLift : iconTop - 8)
                }
            }
        }
        .presentationDragIndicator(.hidden)
        .modifier(FormSheet())
        #endif
        #if os(macOS)
        .frame(minWidth: 360, idealWidth: 420, minHeight: 400, idealHeight: 560)
        #endif
    }

    /// The pictures offered under Image: the one chosen, then every other picture a cutling wears, in the list's order.
    private var pictureIcons: [String] {
        var seen = Set<String>()
        return ([selectedIcon] + CutlingStore.shared.cutlings.map(\.icon)).filter {
            if case .picture = CutlingIcon($0) { seen.insert($0).inserted } else { false }
        }
    }

    /// Search Symbols' mic is listening.
    private var isDictating: Bool {
        #if os(iOS) && MAIN_APP
        dictation.phase == .listening
        #else
        false
        #endif
    }

    /// The search ends in the same motion as the way in: Shortcuts slides its field back down over 0.4 s.
    private func endSearch() {
        #if os(iOS) && MAIN_APP
        dictation.stop()
        #endif
        withAnimation(Self.searchMotion) {
            searchText = ""
            searchShown = false
        }
    }

    /// The icon's place at the top of the content. On iOS the place is empty and tells the scroll where it stands, and the
    /// icon is drawn over it (`CollapsingIcon`); the Mac draws the icon here.
    private var preview: some View {
        #if os(iOS)
        Color.clear
            .frame(width: Self.iconSide, height: Self.iconSide)
            .anchorPreference(key: IconSlot.self, value: .bounds) { IconSlot.Places(slot: $0) }
        #else
        IconTile(symbol: selectedIcon, tint: tint, side: Self.iconSide, corner: 22.5, glyph: 44)
            .shadow(color: tint.opacity(0.32), radius: 30, y: 11)
            .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < 0 } action: { iconInBar = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
        #endif
    }

    private func colorCard(_ color: Binding<Color>) -> some View {
        // As many 48 pt wells as leave at least 14 pt between them (Shortcuts: 6 on iPhone, 5 on the Duo's outer screen,
        // 8 in the iPad's sheet), spread to fill the row.
        let perRow = max(1, Int((swatchRowWidth + 14) / 62))
        let gap = perRow > 1 ? (swatchRowWidth - CGFloat(perRow) * 48) / CGFloat(perRow - 1) : 0
        let current = Self.well(of: color.wrappedValue).index
        let dark = colorScheme == .dark
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(48), spacing: gap), count: perRow), spacing: 28) {
            ForEach(Self.wells) { well in
                let chosen = well.id == current
                Button { color.wrappedValue = well.light } label: {
                    Circle().fill(Self.fill(dark ? well.dark : well.light))
                        .frame(width: 48, height: 48)
                        // Shortcuts' ring: system blue, 3 pt wide, 60 pt across, on the card's colour from the moment the sheet opens.
                        .overlay(Circle().strokeBorder(chosen ? Color.blue : .clear, lineWidth: 3).padding(-6))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(cardFill, in: RoundedRectangle(cornerRadius: Self.colourCardCorner, style: .continuous))
    }

    /// Gaps measured on Shortcuts: a section title's ink 26 pt under the field, its symbols' row 7 pt under the title;
    /// a search's results 9 pt under the field; 12 pt from the last row to the card's edge.
    /// The symbol card's top: the search field. The card's rows follow it in the lazy stack (`IconPickerSymbols`), each
    /// drawing its own piece of the card.
    private var searchRow: some View {
        VStack(alignment: .leading, spacing: 0) {
            #if os(iOS)
            // iOS's own search field: its magnifier, placeholder and clear button.
            // Shortcuts' field (iPhone 18 Pro Max, iOS 27.2): 32 to 408 at rest; searching, 32 to 350 with its x at 360 to 404.
            HStack(spacing: searchShown ? 10 : 0) {
                SystemSearchField(text: $searchText, focused: $searchFocused, lift: $keyboardLift, placeholder: String(localized: "Search Symbols"),
                                  hidesClear: isDictating) {
                    // From the press itself, before the keyboard comes: the colours go and the card rises as the sheet does.
                    withAnimation(Self.searchMotion) { searchShown = true }
                } cleared: {
                    // On a floating sheet the field's own clear button ends the search, as Shortcuts' does. The keyboard has
                    // gone already and a page of one row has begun falling back to the top; the words and the search end in
                    // the same motion.
                    DispatchQueue.main.async { endSearch() }
                }
                .frame(height: 44)
                #if MAIN_APP
                // The mic where the clear button sits, while the field is empty and while it listens, as iOS's own
                // search fields offer it.
                .overlay(alignment: .trailing) {
                    let shown = searchText.isEmpty || isDictating
                    DictationMicButton(text: $searchText, dictation: dictation)
                        .font(.system(size: 17, weight: .medium))
                        .frame(width: 44, height: 44)
                        .padding(.trailing, 3)
                        .opacity(shown ? 1 : 0)
                        .allowsHitTesting(shown)
                        .accessibilityHidden(!shown)
                }
                #endif
                // The end-search button's place: the field narrows to make room as the search begins.
                Color.clear.frame(width: searchShown ? 44 : 0, height: 44)
            }
            // Shortcuts' end-search button: a 44 pt circle of the field's fill with an x, which clears the words and puts the
            // keyboard away. It is laid out with the field from the start and only fades, so it rises with the field as the
            // card does (filmed, iOS 27.2); inserted, it stood at its end place while the field was still sliding up.
            .overlay(alignment: .trailing) {
                Button {
                    endSearch()
                    // The keyboard goes on the next turn, once the layout's motion has begun.
                    DispatchQueue.main.async { searchFocused = false }
                } label: {
                    Image(systemName: "xmark").font(.system(size: 20, weight: .medium)).foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .background(Color(uiColor: Self.fieldFill), in: Circle())
                }
                .buttonStyle(.plain)
                .opacity(searchShown ? 1 : 0)
                .allowsHitTesting(searchShown)
                .accessibilityLabel(Text("Cancel"))
                .accessibilityIdentifier("iconSearchCancel")
                // Last: a label or an identifier set after it puts the hidden button back for VoiceOver, over the mic.
                .accessibilityHidden(!searchShown)
            }
            .padding(.leading, 4)
            .padding(.trailing, searchShown ? 8 : 4)
            .padding(.bottom, searchText.isEmpty ? 21 : 9)
            #else
            TextField("Search Symbols", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("iconSearch")
                .padding(.bottom, 21)
            #endif
        }
        .padding(.top, 13)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardFill, in: UnevenRoundedRectangle(topLeadingRadius: Self.symbolCardCorner, topTrailingRadius: Self.symbolCardCorner, style: .continuous))
    }
}

/// The icon as a tile: its symbol, white, on Shortcuts' fill of its colour.
private struct IconTile: View {
    let symbol: String
    let tint: Color
    let side: CGFloat
    let corner: CGFloat
    let glyph: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(IconPickerView.fill(tint))
            .frame(width: side, height: side)
            // The symbol as saved, as its card draws it: forcing the fill here showed a fill the card never drew.
            .overlay(CutlingIconImage(symbol, fillsTile: true).symbolRenderingMode(.hierarchical).font(.system(size: glyph, weight: .medium)).foregroundStyle(.white))
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }
}

#if os(iOS)
/// The icon as Shortcuts moves it: one tile with its glow, large over the top of the content, shrinking into the middle
/// of the bar as the content scrolls up 146 pt, and following the scroll as a spring does (it trails a fast swipe by
/// about 90 ms: filmed frame by frame, a critically damped spring of 0.35 s fits every frame). Pulled down, it goes with
/// the content. Where no bar holds the close button it scrolls away with the content.
private struct CollapsingIcon: View {
    /// The icon's place, in this layer's space.
    let slot: CGRect
    /// The bar's lower edge, in the same space.
    let barLine: CGFloat
    let symbol: String
    let tint: Color
    /// The icon's top at rest, from the top of the area under the bar.
    let restTop: CGFloat
    /// The small icon's middle from the same line: in the bar's middle (above the line, so negative), or near the top where
    /// there is no bar.
    let barCentre: CGFloat

    var body: some View {
        let side = IconPickerView.iconSide
        // At rest, or pulled down, the icon's middle is its place's middle whatever `barLine` reads.
        let scrolled = restTop - (slot.minY - barLine)
        let progress = min(1, max(0, scrolled / IconPickerView.collapseDistance))
        let restCentre = restTop + side / 2
        // Scrolled up, it travels to its small place; pulled down, it goes with the content.
        let centre = scrolled > 0 ? restCentre + (barCentre - restCentre) * progress : restCentre - scrolled
        tile(progress: progress, at: CGPoint(x: slot.midX, y: barLine + centre))
    }

    private func tile(progress: CGFloat, at middle: CGPoint) -> some View {
        let side = IconPickerView.iconSide
        return IconTile(symbol: symbol, tint: tint, side: side, corner: 22.5, glyph: 44)
            // A wide soft glow of the icon's colour, lower than the icon: 19 % of the colour 4 pt under it, 10 % 4 pt
            // above, gone by 45 pt (a 30 pt blur set 11 pt down fits Shortcuts' on every side).
            .shadow(color: tint.opacity(0.32), radius: 30, y: 11)
            .scaleEffect(1 + (IconPickerView.barIconSide / side - 1) * progress)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Icon"))
            .accessibilityIdentifier("iconPreview")
            .position(middle)
            .animation(.spring(response: 0.35, dampingFraction: 1), value: progress)
            .allowsHitTesting(false)
    }
}
#endif

/// Every section of symbols, or a search's results. Its own view, equal while what it shows is equal, so that the
/// search field's rise and fall re-evaluate none of it.
private enum IconPickerSymbols {
    /// One row of the symbol card: a section's title, a row of symbols, or a search that found nothing.
    enum Row: Identifiable, Equatable {
        case title(id: String, LocalizedStringResource, first: Bool)
        case symbols(id: String, [ShortcutsSymbol], first: Bool)
        /// Choose Photo, then the pictures cutlings wear.
        case pictures([String])
        /// The App Store's apps for a search; at rest, how to find one.
        case apps(query: String)
        case nothing

        var id: String {
            switch self {
            case .title(let id, _, _), .symbols(let id, _, _): id
            case .pictures: "pictures"
            case .apps: "apps"
            case .nothing: "nothing"
            }
        }

        nonisolated static func == (a: Row, b: Row) -> Bool {
            switch (a, b) {
            case (.title(let x, _, _), .title(let y, _, _)): x == y
            case (.symbols(let x, let s, _), .symbols(let y, let t, _)): x == y && s.map(\.id) == t.map(\.id)
            case (.pictures(let x), .pictures(let y)): x == y
            case (.apps(let x), .apps(let y)): x == y
            case (.nothing, .nothing): true
            default: false
            }
        }
    }

    /// Shortcuts' grid: 50 pt cells, as many a row as leave 2 pt between them (seven on an iPhone, ten in the iPad's
    /// sheet), spread to fill the row.
    static func perRow(_ rowWidth: CGFloat) -> Int { max(1, Int((rowWidth + 2) / 52)) }

    @MainActor private static var memo: (query: String, perRow: Int, pictures: [String], rows: [Row])?

    /// The card's rows for a search, a width and the pictures on offer, made once and kept while none changes. Above the
    /// symbols, as Shortcuts puts its Apps above Maps: Image (a photo of one's own, or a picture already worn) and Apps
    /// (an App Store app's icon, found by name); while searching, the apps found lead and the symbols follow.
    @MainActor static func rows(query: String, rowWidth: CGFloat, pictures: [String]) -> [Row] {
        let perRow = perRow(rowWidth)
        if let memo, memo.query == query, memo.perRow == perRow, memo.pictures == pictures { return memo.rows }
        func chunks(_ symbols: [ShortcutsSymbol], _ key: String) -> [Row] {
            stride(from: 0, to: symbols.count, by: perRow).map { start in
                .symbols(id: "\(key)-\(start)", Array(symbols[start..<min(start + perRow, symbols.count)]), first: start == 0)
            }
        }
        let rows: [Row]
        if query.isEmpty {
            let sections = ShortcutsSymbolCatalog.sections
            rows = [.title(id: "title-image", "Image", first: true), .pictures(pictures),
                    .title(id: "title-apps", "Apps", first: false), .apps(query: "")]
                + sections.flatMap { section in
                    [Row.title(id: "title-" + section.id, section.title, first: false)] + chunks(section.symbols, section.id)
                }
        } else {
            let found = ShortcutsSymbolCatalog.search(query)
            rows = [.title(id: "title-apps", "Apps", first: true), .apps(query: query), .title(id: "title-symbols", "Symbols", first: false)]
                + (found.isEmpty ? [.nothing] : chunks(found, "found"))
        }
        memo = (query, perRow, pictures, rows)
        return rows
    }

    /// One row, drawing its own piece of the card under itself.
    struct RowView: View, Equatable {
        let row: Row
        let last: Bool
        let chosen: String
        let query: String
        let rowWidth: CGFloat
        let fill: Color
        let pick: (String) -> Void

        nonisolated static func == (a: Self, b: Self) -> Bool {
            a.row == b.row && a.last == b.last && a.chosen == b.chosen && a.rowWidth == b.rowWidth
        }

        var body: some View {
            let perRow = IconPickerSymbols.perRow(rowWidth)
            let gap = perRow > 1 ? (rowWidth - CGFloat(perRow) * 50) / CGFloat(perRow - 1) : 0
            Group {
                switch row {
                case .title(_, let title, let first):
                    // In line with the first symbol's glyph, 18 pt inside the card, as Shortcuts sets its section titles.
                    Text(title).font(.title3.weight(.semibold)).padding(.leading, 6).padding(.bottom, 8)
                        .padding(.top, first ? 0 : 20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .symbols(_, let symbols, let first):
                    // Rows 58 pt apart: 8 pt over every row but a section's first.
                    // No trailing spacer: a full row is exactly the card's width, and a spacer added one gap more.
                    HStack(spacing: gap) {
                        ForEach(symbols) { cell($0, chosen: $0.symbol == chosen) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, first ? 0 : 8)
                case .pictures(let pictures):
                    HStack(spacing: gap) {
                        PhotoCell(pick: pick)
                        ForEach(pictures.prefix(max(0, perRow - 1)), id: \.self) { picture in
                            pictureCell(picture, chosen: picture == chosen)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                case .apps(let query):
                    AppStoreRow(query: query, perRow: perRow, gap: gap, pick: pick)
                case .nothing:
                    ContentUnavailableView.search(text: query).frame(maxWidth: .infinity)
                }
            }
            // 12 pt from the last row to the card's edge, where the card's bottom corners round.
            .padding(.horizontal, 12)
            .padding(.bottom, last ? 12 : 0)
            .background(fill, in: UnevenRoundedRectangle(bottomLeadingRadius: last ? IconPickerView.symbolCardCorner : 0,
                                                         bottomTrailingRadius: last ? IconPickerView.symbolCardCorner : 0,
                                                         style: .continuous))
        }

        /// A picture a cutling wears, drawn where a symbol would be, at the size a symbol takes in its cell.
        private func pictureCell(_ picture: String, chosen: Bool) -> some View {
            Button { pick(picture) } label: {
                CutlingIconImage(picture).font(.system(size: 26, weight: .medium))
                    .frame(width: 50, height: 50)
                    .background(chosen ? Color.blue.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Photo"))
            .accessibilityAddTraits(chosen ? .isSelected : [])
        }

        private func cell(_ entry: ShortcutsSymbol, chosen: Bool) -> some View {
            Button { pick(entry.symbol) } label: {
                // The exact symbol Shortcuts shows, at its size and weight: 26 pt medium (the ink of every symbol on its first
                // page matches 26 pt medium within 1.5 %; 26.5 pt regular left the strokes 10 to 16 % lighter), and a symbol too
                // wide or tall for the cell's middle drawn smaller by the measure Shortcuts draws it (`scale`). Hierarchical, so
                // a symbol with no fill (a Mac, an iPhone) shows its screen lighter, as Shortcuts draws it.
                Image(systemName: entry.symbol).symbolRenderingMode(.hierarchical)
                    .font(.system(size: 26, weight: .medium))
                    .scaleEffect(entry.scale)
                    // The chosen one as Shortcuts marks it: system blue on a tenth of that blue, the whole cell, its corners
                    // eased over 15 pt.
                    .foregroundStyle(chosen ? Color.blue : IconPickerView.symbolGrey)
                    .frame(width: 50, height: 50)
                    .background(chosen ? Color.blue.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // VoiceOver reads iOS's own name for the symbol, in the reader's language; tests find it by its name.
            .accessibilityIdentifier(entry.symbol)
            .accessibilityAddTraits(chosen ? .isSelected : [])
        }
    }
}

/// Choose Photo: the system's photo picker, its photo made the icon (its centre square, `CutlingIcon.makePicture`).
private struct PhotoCell: View {
    let pick: (String) -> Void
    /// The photo being made into the icon; nil once it is.
    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $item, matching: .images, preferredItemEncoding: .compatible) {
            ZStack {
                if item != nil {
                    ProgressView()
                } else {
                    Image(systemName: "photo.badge.plus").symbolRenderingMode(.hierarchical)
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(IconPickerView.symbolGrey)
                }
            }
            .frame(width: 50, height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(item != nil)
        .accessibilityLabel(Text("Choose Photo"))
        .accessibilityIdentifier("iconChoosePhoto")
        .onChange(of: item) { _, chosen in
            guard let chosen else { return }
            Task {
                // A photo that will not load leaves the icon as it was.
                if let data = try? await chosen.loadTransferable(type: Data.self), let icon = await CutlingIcon.makePicture(from: data) {
                    pick(icon)
                }
                item = nil
            }
        }
    }
}

/// Apps, as Shortcuts lists them above Maps: here the App Store's apps for the words searched (Apple's public iTunes
/// Search API), each drawn by its artwork; a press makes that artwork the icon. One row of cells, its height the same from
/// the first frame to the answer, so nothing under it moves when the App Store answers.
private struct AppStoreRow: View {
    let query: String
    let perRow: Int
    let gap: CGFloat
    let pick: (String) -> Void

    @State private var found: Found = .waiting
    /// The app whose icon is being fetched.
    @State private var fetching: Int?

    private enum Found {
        case waiting
        case apps([AppStoreApp])
        case failed
    }

    var body: some View {
        Group {
            if query.isEmpty {
                note("Type an app’s name in Search to use its icon.")
            } else {
                switch found {
                case .waiting:
                    HStack(spacing: gap) {
                        ForEach(0..<perRow, id: \.self) { _ in
                            IconSquircle().fill(.quaternary).frame(width: 30, height: 30).frame(width: 50, height: 50)
                        }
                    }
                    .accessibilityHidden(true)
                case .apps(let apps) where apps.isEmpty:
                    note("No apps found")
                case .apps(let apps):
                    HStack(spacing: gap) { ForEach(apps) { cell($0) } }
                case .failed:
                    note("The App Store can’t be reached.")
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50, alignment: .leading)
        .task(id: query) {
            found = .waiting
            guard !query.isEmpty else { return }
            // The API answers about 20 searches a minute from one device: it is asked once typing pauses, not per letter.
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            do {
                found = .apps(try await AppStoreSearch.apps(matching: query, limit: perRow))
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { found = .failed }
            }
        }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.subheadline).foregroundStyle(.secondary).padding(.leading, 6).lineLimit(2).minimumScaleFactor(0.8)
    }

    private func cell(_ app: AppStoreApp) -> some View {
        Button {
            fetching = app.id
            Task {
                if let icon = await AppStoreSearch.icon(of: app) { pick(icon) }
                fetching = nil
            }
        } label: {
            AsyncImage(url: app.thumbnail) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Rectangle().fill(.quaternary)
            }
            .frame(width: 30, height: 30)
            .clipShape(IconSquircle())
            .overlay { if fetching == app.id { ProgressView() } }
            .frame(width: 50, height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(fetching != nil)
        .accessibilityLabel(Text(verbatim: app.name))
    }
}

/// An app as Apple's iTunes Search API describes it.
struct AppStoreApp: Identifiable, Decodable, Sendable {
    let id: Int
    let name: String
    /// 100 px, for the row.
    let thumbnail: URL?
    /// 512 px, for the icon.
    let artwork: URL?

    private enum CodingKeys: String, CodingKey {
        case id = "trackId", name = "trackName", thumbnail = "artworkUrl100", artwork = "artworkUrl512"
    }
}

/// Apple's public iTunes Search API, the only place Cutling asks the network for an icon: the words searched go to
/// Apple, in the App Store of the person's region, and nothing else does.
enum AppStoreSearch {
    private struct Answer: Decodable { let results: [AppStoreApp] }

    static func apps(matching query: String, limit: Int, country: String? = Locale.current.region?.identifier) async throws -> [AppStoreApp] {
        var url = URLComponents(string: "https://itunes.apple.com/search")!
        url.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "entity", value: "software"),
            URLQueryItem(name: "limit", value: String(limit)),
        ] + (country.map { [URLQueryItem(name: "country", value: $0)] } ?? [])
        guard let request = url.url else { return [] }
        let (data, response) = try await URLSession.shared.data(from: request)
        // A region with no App Store of its own (Cuba, Antarctica) is refused: the API's default store answers for it.
        if country != nil, (response as? HTTPURLResponse)?.statusCode == 400 {
            return try await apps(matching: query, limit: limit, country: nil)
        }
        return try JSONDecoder().decode(Answer.self, from: data).results
    }

    /// The app's 512 px artwork as a picture icon, or nil when it could not be fetched.
    @MainActor static func icon(of app: AppStoreApp) async -> String? {
        guard let url = app.artwork ?? app.thumbnail, let fetched = try? await URLSession.shared.data(from: url) else { return nil }
        return await CutlingIcon.makePicture(from: fetched.0)
    }
}

#if os(iOS)
/// A form sheet, as Shortcuts', keeps its close button in a top bar on the open iPhone Duo, where a page sheet's bar goes
/// to a side column and leaves the small icon no bar to shrink into.
private struct FormSheet: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18, *) { content.presentationSizing(.form) } else { content }
    }
}
#endif

/// iOS 26's soft scroll edge at the top; earlier systems keep their own bar.
private struct SoftTopEdge: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, macOS 26, *) { content.scrollEdgeEffectStyle(.soft, for: .top) } else { content }
    }
}

/// The colours' way out while searching: blurred and faded together, as Shortcuts lets its colour card go.
private struct BlurFade: ViewModifier {
    let amount: CGFloat
    func body(content: Content) -> some View { content.blur(radius: 12 * amount).opacity(1 - amount) }
}

#if os(iOS)
/// UIKit's search field in SwiftUI, sized and filled as Shortcuts' Search Symbols measures (iOS 27.2): a 44 pt capsule of
/// the label colour at 7 %, 17 pt medium words, the system's magnifier, placeholder and keyboard behaviour, and a clear
/// button in the label colour that stays while the field holds words. UISearchBar would add its own margins and fix the
/// field at 36 pt.
private struct SystemSearchField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    /// How far the content was scrolled for the keyboard (see `IconPickerView.keyboardLift`).
    @Binding var lift: CGFloat
    let placeholder: String
    /// The mic stands in the clear button's place while it listens.
    var hidesClear = false
    /// The field was pressed and takes the keyboard.
    let began: () -> Void
    /// The clear button was pressed on a sheet that floats, where it ends the search.
    let cleared: () -> Void

    /// The field with its clear button where Shortcuts' sits: 20 pt square, 15 pt inside the field's right end.
    final class Field: UISearchTextField {
        /// Called as the field is about to take the keyboard, before the keyboard's own work.
        var willBegin: (() -> Void)?

        override func rightViewRect(forBounds bounds: CGRect) -> CGRect {
            CGRect(x: bounds.maxX - 35, y: bounds.midY - 10, width: 20, height: 20)
        }

        // Not textFieldShouldBeginEditing: UIKit asks it whenever it checks canBecomeFirstResponder, and the iPad asked it
        // as the sheet opened, so Choose Icon opened searching with no keyboard (filmed on iPad Air 13-inch).
        override func becomeFirstResponder() -> Bool {
            if !isFirstResponder, canBecomeFirstResponder { willBegin?() }
            return super.becomeFirstResponder()
        }
    }

    func makeUIView(context: Context) -> Field {
        let field = Field()
        // Shortcuts' words are 17 pt medium (its placeholder runs 124.5 pt where regular runs 121), growing with the text size.
        let font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 17, weight: .medium))
        field.font = font
        field.adjustsFontForContentSizeCategory = true
        // Its caret is the system's blue, not the app's green.
        field.tintColor = .systemBlue
        // Its placeholder is the secondary label grey, and its magnifier full black at medium weight.
        field.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: UIColor.secondaryLabel, .font: font])
        if let glass = field.leftView as? UIImageView {
            glass.tintColor = .label
            glass.preferredSymbolConfiguration = UIImage.SymbolConfiguration(weight: .medium)
        }
        // Its clear button: the filled x in the label colour at the words' size and weight (17.5 pt across), there
        // whenever the field holds words, also after the Search key has put the keyboard away.
        let clear = UIButton(type: .system)
        clear.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(font: font)), for: .normal)
        clear.tintColor = .label
        clear.accessibilityLabel = String(localized: "Clear text")
        clear.addTarget(context.coordinator, action: #selector(Coordinator.clear), for: .touchUpInside)
        clear.isHidden = true
        field.clearButtonMode = .never
        field.rightView = clear
        field.rightViewMode = .always
        field.borderStyle = .none
        field.backgroundColor = IconPickerView.fieldFill
        field.layer.cornerRadius = 22
        field.layer.cornerCurve = .continuous
        field.clipsToBounds = true
        // The keyboard comes up with Shift on, as in Shortcuts (the search itself ignores case).
        field.autocapitalizationType = .sentences
        field.autocorrectionType = .no
        field.returnKeyType = .search
        // The Search key stays grey until there is something to search for, as on Shortcuts' keyboard.
        field.enablesReturnKeyAutomatically = true
        field.accessibilityIdentifier = "iconSearch"
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        context.coordinator.field = field
        field.willBegin = { [weak coordinator = context.coordinator] in coordinator?.fieldWillBegin() }
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.keyboardWillShow(_:)),
                                               name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.keyboardWillHide(_:)),
                                               name: UIResponder.keyboardWillHideNotification, object: nil)
        return field
    }

    func updateUIView(_ field: Field, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
        field.rightView?.isHidden = text.isEmpty || hidesClear
        if !focused, field.isFirstResponder { field.resignFirstResponder() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: SystemSearchField
        weak var field: UITextField?
        /// The keyboard has not yet come up for this press.
        private var awaitsKeyboard = false
        init(_ parent: SystemSearchField) { self.parent = parent }

        /// The motion starts here, before the field takes the keyboard: begun once the field had it, the field stood
        /// still for the 170 ms the keyboard took to come up, where Shortcuts' moves from the first frame (filmed on iPad).
        func fieldWillBegin() {
            awaitsKeyboard = true
            // Focused from here on: the layout pass the keyboard sets off runs updateUIView before
            // textFieldDidBeginEditing, and found the field first responder while `focused` was still false, so it put
            // the keyboard away again (filmed on iPhone 18 Pro Max: no field took a letter).
            parent.focused = true
            parent.began()
        }
        func textFieldDidBeginEditing(_ field: UITextField) {
            parent.focused = true
        }
        func textFieldDidEndEditing(_ field: UITextField) {
            awaitsKeyboard = false
            parent.focused = false
        }
        @objc func changed(_ field: UITextField) {
            field.rightView?.isHidden = (field.text ?? "").isEmpty || parent.hidesClear
            parent.text = field.text ?? ""
        }
        /// The clear button as Shortcuts' acts. On a sheet that floats (the iPad's) it ends the search: the keyboard goes,
        /// a page of one row of results falls back to the top, the words go and the colours come back (filmed four times
        /// of five). On the iPhone it empties the field and leaves the keyboard and the search where they are.
        @objc func clear() {
            guard let field else { return }
            field.rightView?.isHidden = true
            guard let scrollView = scrollView(of: field), floats(scrollView) else {
                field.text = ""
                parent.text = ""
                return
            }
            let visible = scrollView.bounds.height - scrollView.adjustedContentInset.top - scrollView.adjustedContentInset.bottom
            let short = scrollView.contentSize.height <= visible + parent.lift + 1
            field.resignFirstResponder()
            if short {
                UIView.animate(springDuration: 0.36, bounce: 0) { scrollView.contentOffset.y = -scrollView.adjustedContentInset.top }
            }
            parent.cleared()
        }

        private func scrollView(of field: UIView) -> UIScrollView? {
            var ancestor = field.superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            return ancestor as? UIScrollView
        }

        /// The sheet stops short of the screen's lower edge: the system moves it clear of the keyboard.
        private func floats(_ scrollView: UIScrollView) -> Bool {
            guard let screen = scrollView.window?.screen else { return false }
            return scrollView.convert(scrollView.bounds, to: screen.coordinateSpace).maxY < screen.bounds.maxY - 1
        }
        /// The keyboard's Search key closes the keyboard and keeps the results, as in Shortcuts.
        func textFieldShouldReturn(_ field: UITextField) -> Bool { field.resignFirstResponder(); return true }

        /// A sheet that floats (the iPad's) is moved up clear of the keyboard by the system, and in Shortcuts its content
        /// ends 42 pt further up as well: the height by which the keyboard would have covered the sheet where it stood
        /// (sheet's lower edge 1004.5, keyboard's top 963, iPad Air 13-inch). The content stays there after the search,
        /// as Shortcuts' does. A sheet that reaches the screen's lower edge (the iPhone's) is covered, not moved, and its
        /// content stays where it is.
        @objc func keyboardWillShow(_ note: Notification) {
            guard awaitsKeyboard, let field, field.isFirstResponder, let window = field.window,
                  let keyboard = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
            awaitsKeyboard = false
            guard let scrollView = scrollView(of: field) else { return }
            let screen = window.screen
            let frame = scrollView.convert(scrollView.bounds, to: screen.coordinateSpace)
            // The floating sheet's view runs 9 pt below its visible lower edge (1013 against 1004 on the iPad Air
            // 13-inch, keyboard top 963): measured from the view, the content went up 50 pt where Shortcuts' goes 42.
            // The sheet's own bottom safe area is that strip.
            let sheetView = window.rootViewController?.presentedViewController?.view
            let strip = sheetView?.safeAreaInsets.bottom ?? scrollView.safeAreaInsets.bottom
            let covered = frame.maxY - strip - keyboard.minY
            Self.log.notice("keyboard top \(keyboard.minY, privacy: .public); scroll view bottom \(frame.maxY, privacy: .public); sheet safe area bottom \(strip, privacy: .public), scroll view's \(scrollView.safeAreaInsets.bottom, privacy: .public); covered \(covered, privacy: .public)")
            guard floats(scrollView), covered > 0 else { return }
            // The content is made tall enough to hold the scroll first, in the same pass.
            parent.lift = covered
            UIView.animate(springDuration: 0.36, bounce: 0) { scrollView.contentOffset.y += covered }
        }

        /// As the keyboard goes the content takes its own height again: a page shorter than the sheet falls back to the top
        /// in the field's motion, a longer one keeps its scroll (Shortcuts' field ends 42 pt higher than it began).
        @objc func keyboardWillHide(_ note: Notification) {
            guard parent.lift > 0 else { return }
            withAnimation(IconPickerView.searchMotion) { parent.lift = 0 }
        }

        private static let log = Logger(subsystem: "com.matsuokengo.Cutling", category: "ChooseIcon")
    }
}
#endif

#if os(iOS)
/// Choose Icon as people see it: a sheet over the grid, for comparing with Shortcuts' screens.
#Preview("Choose Icon sheet") {
    Color(uiColor: .systemGroupedBackground)
        .ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            // Shortcuts' reference state: its grey, a stack of squares, the grey well chosen.
            IconPickerView(selectedIcon: .constant("square.stack.3d.up.fill"), color: .constant(Cutling.color(fromHex: "7e8994") ?? .gray))
        }
}

#if MAIN_APP
/// Choose Icon opened from the editor, a sheet over the editor's sheet, where its icon was once clipped by the top edge.
#Preview("Choose Icon over the editor") {
    Color(uiColor: .systemGroupedBackground)
        .ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            TextDetailView(item: Cutling(name: "Address", value: "Citra 6 Blok H.11", icon: "house.fill", color: "1281ff"))
                .sheet(isPresented: .constant(true)) {
                    IconPickerView(selectedIcon: .constant("house.fill"), color: .constant(Cutling.color(fromHex: "1281ff") ?? .blue))
                }
        }
        .environmentObject(CutlingStore.shared)
}
#endif
#endif
