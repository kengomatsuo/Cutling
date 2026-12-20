//
//  CutlingKeyGrid.swift
//  CutlingKeyboard
//
//  The keyboard's grid of cutling keys as a UICollectionView that reuses its cells,
//  each cell hosting the SwiftUI key through UIHostingConfiguration. A SwiftUI lazy
//  stack keeps every key it has built, so the keyboard's memory grew with each key
//  scrolled past (95 MB through 1,000 snippets and 100 photos, against iOS's 77 MB
//  keyboard limit); reused cells hold about one screen of keys at any count, the way
//  Gladys and the open-source GIF keyboards do (docs/research/keyboard-unbounded-items.md).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import SwiftUI
import UIKit

/// One key of the grid: a cutling, a folder that opens in place, or the open folder's back key, the first key inside it.
enum KeyGridEntry {
    case cutling(Cutling)
    /// A folder, with the names of the first cutlings in it, which its key shows where a cutling's key shows its text.
    case folder(CutlingFolder, contents: String)
    case back(CutlingFolder)

    /// One id for the back key, whichever folder is open: only one folder is open at a time.
    static let backID = UUID(uuidString: "5B1D0C2A-0000-4000-8000-00000000BAC0")!

    var id: UUID {
        switch self {
        case .cutling(let cutling): cutling.id
        case .folder(let folder, _): folder.id
        case .back: Self.backID
        }
    }
}

/// One section of keys, with an optional title row and a hairline after it.
struct CutlingKeySection {
    var title: Text?
    var entries: [KeyGridEntry]
    var dividerAfter = false
}

struct CutlingKeyGrid<Key: View>: UIViewRepresentable {
    /// The space bar is a trackpad: section titles fade with the keys' labels, as every label on Apple's keyboard does.
    var isBlank = false
    /// How the titles fade in and out: the keys' own blank-cap animation, handed in by the keyboard.
    var blankAnimation: Animation = .default
    var sections: [CutlingKeySection]
    var cardHeight: CGFloat
    var cardMinWidth: CGFloat
    var spacing: CGFloat
    var horizontalPadding: CGFloat
    /// Scrolls to this key when it changes, centred.
    var scrollTarget: UUID?
    /// Which page of keys this is (the open folder, or nil for the top): a new page replaces the keys at once, scrolled to
    /// its start, as Apple's keyboard swaps its layouts.
    var page: UUID?
    /// A key's tap, from UIKit's own selection: `collectionView(_:didSelectItemAt:)` fires only for a tap that lands, and a
    /// scroll that starts on a key cancels it, where a SwiftUI button in the cell could still fire (and click) as a real
    /// finger's scroll ended.
    var onSelect: (KeyGridEntry) -> Void = { _ in }
    @ViewBuilder var key: (KeyGridEntry) -> Key

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UICollectionView {
        let coordinator = context.coordinator
        let collection = KeyGridCollectionView(frame: .zero, collectionViewLayout: coordinator.layout())
        collection.backgroundColor = .clear
        collection.showsVerticalScrollIndicator = false
        collection.alwaysBounceVertical = true
        // Keys highlight on touch-down, as they did in the SwiftUI scroll view; a UIKit scroll view delays it.
        collection.delaysContentTouches = false
        // The grid lays out its own edges: a host that gives the keyboard a top safe area (a third-party app's
        // window) made UIKit add it to the inset while the grid opened at offset 0, scrolling the first row's
        // top spacing away so the cards touched the keyboard's edge.
        collection.contentInsetAdjustmentBehavior = .never
        if #available(iOS 26.0, *) {
            // Both of iOS's edge effects are hidden and KeyGridCollectionView fades the edges itself: in a keyboard on
            // iPhone iOS drew its top band of about 90 pt even at rest, blurring the whole first row (taigikeyboard PR 379
            // hides it for the same reason), and its bottom effect drew nothing over the peeking row.
            collection.topEdgeEffect.isHidden = true
            collection.bottomEdgeEffect.isHidden = true
        }
        coordinator.attach(to: collection)
        return collection
    }

    func updateUIView(_ collection: UICollectionView, context: Context) {
        let coordinator = context.coordinator
        coordinator.grid = self
        coordinator.apply(to: collection)
        if let target = scrollTarget, target != coordinator.lastScrollTarget,
           let path = coordinator.dataSource?.indexPath(for: .key(target)),
           let frame = collection.layoutAttributesForItem(at: path)?.frame {
            // The old grid's withAnimation(.easeInOut) { scrollTo(id, anchor: .center) }.
            let maxY = max(0, collection.contentSize.height - collection.bounds.height)
            let y = min(max(0, frame.midY - collection.bounds.height / 2), maxY)
            UIView.animate(withDuration: 0.35, delay: 0, options: [.curveEaseInOut, .allowUserInteraction]) {
                collection.contentOffset = CGPoint(x: 0, y: y)
            }
        }
        coordinator.lastScrollTarget = scrollTarget
    }

    enum Item: Hashable {
        case title(Int)
        case divider(Int)
        case key(UUID)
    }

    @MainActor
    final class Coordinator: NSObject, UICollectionViewDelegate {
        var grid: CutlingKeyGrid?
        var dataSource: UICollectionViewDiffableDataSource<Int, Item>?
        var lastScrollTarget: UUID?
        private var entriesByID: [UUID: KeyGridEntry] = [:]
        private var appliedOrder: [[Item]] = []
        private var appliedPage: UUID?
        private var hasApplied = false

        /// Each section is a title row, a grid of keys, then a hairline, as the SwiftUI grid laid them out.
        func layout() -> UICollectionViewCompositionalLayout {
            KeyGridLayout { [weak self] sectionIndex, environment in
                guard let self, let grid = self.grid, sectionIndex < grid.sections.count else { return nil }
                let rows = self.appliedOrder.indices.contains(sectionIndex) ? self.appliedOrder[sectionIndex] : []
                let width = environment.container.effectiveContentSize.width - grid.horizontalPadding * 2
                let columns = max(1, Int((width + grid.spacing) / (grid.cardMinWidth + grid.spacing)))
                let keyWidth = (width - grid.spacing * CGFloat(columns - 1)) / CGFloat(columns)

                var groups: [NSCollectionLayoutItem] = []
                if rows.contains(where: { if case .title = $0 { true } else { false } }) {
                    // The title row sizes itself: its text with the old paddings (top: spacing, bottom: 4).
                    let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(30))
                    groups.append(NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)]))
                }
                let keyCount = rows.filter { if case .key = $0 { true } else { false } }.count
                if keyCount > 0 {
                    let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
                        widthDimension: .absolute(keyWidth), heightDimension: .absolute(grid.cardHeight)))
                    let row = NSCollectionLayoutGroup.horizontal(
                        layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(grid.cardHeight)),
                        repeatingSubitem: item, count: columns)
                    row.interItemSpacing = .fixed(grid.spacing)
                    // Whole rows, then a last row with only as many slots as it has keys: a last row of `columns`
                    // slots took the section's next item (its divider) into its empty slot, beside the keys.
                    let fullRows = keyCount / columns
                    let rest = keyCount % columns
                    if fullRows > 0 {
                        let block = NSCollectionLayoutGroup.vertical(
                            layoutSize: NSCollectionLayoutSize(
                                widthDimension: .fractionalWidth(1),
                                heightDimension: .absolute(CGFloat(fullRows) * grid.cardHeight + CGFloat(fullRows - 1) * grid.spacing)),
                            repeatingSubitem: row, count: fullRows)
                        block.interItemSpacing = .fixed(grid.spacing)
                        if rest > 0 { block.edgeSpacing = NSCollectionLayoutEdgeSpacing(leading: nil, top: nil, trailing: nil, bottom: .fixed(grid.spacing)) }
                        groups.append(block)
                    }
                    if rest > 0 {
                        let last = NSCollectionLayoutGroup.horizontal(
                            layoutSize: NSCollectionLayoutSize(
                                widthDimension: .absolute(keyWidth * CGFloat(rest) + grid.spacing * CGFloat(rest - 1)),
                                heightDimension: .absolute(grid.cardHeight)),
                            repeatingSubitem: item, count: rest)
                        last.interItemSpacing = .fixed(grid.spacing)
                        groups.append(last)
                    }
                }
                if rows.contains(where: { if case .divider = $0 { true } else { false } }) {
                    let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(0.5 + grid.spacing * 2))
                    groups.append(NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)]))
                }
                guard !groups.isEmpty else { return nil }
                let whole = NSCollectionLayoutGroup.vertical(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(200)),
                    subitems: groups)
                let section = NSCollectionLayoutSection(group: whole)
                // Keys sit `spacing` below the top when nothing comes before them, whichever section they open
                // (an untitled first section followed by others had none, so its cards touched the keyboard's edge),
                // and `spacing` above the bottom; a titled section's title row carries its own top padding.
                let isLast = sectionIndex == grid.sections.count - 1
                let anythingBefore = self.appliedOrder.prefix(sectionIndex).contains { !$0.isEmpty }
                let titled = rows.contains { if case .title = $0 { true } else { false } }
                section.contentInsets = NSDirectionalEdgeInsets(
                    top: !anythingBefore && !titled ? grid.spacing : 0, leading: grid.horizontalPadding,
                    bottom: isLast ? grid.spacing : 0, trailing: grid.horizontalPadding)
                return section
            }
        }

        func attach(to collection: UICollectionView) {
            collection.delegate = self
            let keyCell = UICollectionView.CellRegistration<UICollectionViewCell, UUID> { [weak self] cell, _, id in
                // Keyed by the cutling, so a reused cell starts its key's own state (the Inserted mark) afresh. The cell's
                // highlight (touch-down, dropped by UIKit when a scroll starts) lights the key.
                cell.configurationUpdateHandler = { [weak self] cell, state in
                    guard let grid = self?.grid, let entry = self?.entriesByID[id] else { return }
                    cell.contentConfiguration = UIHostingConfiguration {
                        grid.key(entry).id(entry.id).environment(\.keyPressed, state.isHighlighted)
                    }.margins(.all, 0)
                }
                cell.setNeedsUpdateConfiguration()
            }
            let titleCell = UICollectionView.CellRegistration<UICollectionViewCell, Int> { [weak self] cell, _, section in
                guard let title = self?.grid?.sections[safe: section]?.title else { return }
                cell.contentConfiguration = UIHostingConfiguration {
                    title
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                        .padding(.top, self?.grid?.spacing ?? 0)
                        .padding(.bottom, 4)
                        .opacity(self?.grid?.isBlank == true ? 0 : 1)
                        .animation(self?.grid?.blankAnimation, value: self?.grid?.isBlank == true)
                }.margins(.all, 0)
            }
            let dividerCell = UICollectionView.CellRegistration<UICollectionViewCell, Int> { cell, _, _ in
                cell.contentConfiguration = UIHostingConfiguration {
                    Rectangle().fill(.secondary.opacity(0.2)).frame(height: 0.5).padding(.horizontal, 8)
                }.margins(.all, 0)
            }
            dataSource = UICollectionViewDiffableDataSource(collectionView: collection) { collection, path, item in
                switch item {
                case .key(let id): collection.dequeueConfiguredReusableCell(using: keyCell, for: path, item: id)
                case .title(let section): collection.dequeueConfiguredReusableCell(using: titleCell, for: path, item: section)
                case .divider(let section): collection.dequeueConfiguredReusableCell(using: dividerCell, for: path, item: section)
                }
            }
        }

        func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
            if case .key = dataSource?.itemIdentifier(for: indexPath) { return true }
            return false
        }

        func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
            collectionView.deselectItem(at: indexPath, animated: false)
            guard case .key(let id) = dataSource?.itemIdentifier(for: indexPath), let entry = entriesByID[id] else { return }
            grid?.onSelect(entry)
        }

        /// Applies new sections; keys already on screen are reconfigured so a copied or highlighted key redraws.
        func apply(to collection: UICollectionView) {
            guard let grid, let dataSource else { return }
            var byID: [UUID: KeyGridEntry] = [:]
            var order: [[Item]] = []
            for (index, section) in grid.sections.enumerated() {
                var rows: [Item] = []
                if section.title != nil, !section.entries.isEmpty { rows.append(.title(index)) }
                for entry in section.entries where byID[entry.id] == nil {
                    byID[entry.id] = entry
                    rows.append(.key(entry.id))
                }
                if section.dividerAfter, !section.entries.isEmpty { rows.append(.divider(index)) }
                order.append(rows)
            }
            entriesByID = byID
            let turnedPage = hasApplied && grid.page != appliedPage
            appliedPage = grid.page
            if order != appliedOrder {
                appliedOrder = order
                var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
                for (index, rows) in order.enumerated() {
                    snapshot.appendSections([index])
                    snapshot.appendItems(rows, toSection: index)
                }
                collection.collectionViewLayout.invalidateLayout()
                // Keys on screen are redrawn once the move has landed: a card that moved in the same update (a pin, a
                // rename from iCloud, the Suggestions row taking the card just tapped) kept its old face and missed its
                // Inserted mark. A separate apply, since iOS 17 aborts on a snapshot that moves and reconfigures an item at once.
                let redrawShown = { [weak collection] in
                    guard let collection, var now = Optional(dataSource.snapshot()) else { return }
                    let shown = collection.indexPathsForVisibleItems.compactMap { dataSource.itemIdentifier(for: $0) }
                    guard !shown.isEmpty else { return }
                    now.reconfigureItems(shown)
                    dataSource.apply(now, animatingDifferences: false)
                }
                if hasApplied, collection.window != nil, !turnedPage {
                    UIView.animate(springDuration: 0.4, bounce: 0.2) {
                        dataSource.apply(snapshot, animatingDifferences: true, completion: redrawShown)
                    }
                } else {
                    dataSource.apply(snapshot, animatingDifferences: false, completion: redrawShown)
                }
                if turnedPage { collection.setContentOffset(.zero, animated: false) }
                hasApplied = true
            } else {
                var snapshot = dataSource.snapshot()
                let visible = collection.indexPathsForVisibleItems.compactMap { dataSource.itemIdentifier(for: $0) }
                guard !visible.isEmpty else { return }
                snapshot.reconfigureItems(visible)
                dataSource.apply(snapshot, animatingDifferences: false)
            }
        }
    }
}

/// Keys come and go as the old grid's did: from 0.8 scale and transparent, and back.
final class KeyGridLayout: UICollectionViewCompositionalLayout {
    override func initialLayoutAttributesForAppearingItem(at itemIndexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        faded(super.initialLayoutAttributesForAppearingItem(at: itemIndexPath))
    }

    override func finalLayoutAttributesForDisappearingItem(at itemIndexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        faded(super.finalLayoutAttributesForDisappearingItem(at: itemIndexPath))
    }

    private func faded(_ attributes: UICollectionViewLayoutAttributes?) -> UICollectionViewLayoutAttributes? {
        guard let attributes = attributes?.copy() as? UICollectionViewLayoutAttributes else { return nil }
        attributes.alpha = 0
        attributes.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        return attributes
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}


/// The grid's collection view. Its edges fade over about 20 pt only while cards lie beyond them: the top once a card is
/// scrolled under it, the bottom while cards continue below, which at rest makes the peeking next row melt into the keys
/// so the grid reads as one that scrolls; a first row at rest and a last row scrolled into view stay sharp.
final class KeyGridCollectionView: UICollectionView {
    private static let topDepth: CGFloat = 20
    private static let bottomDepth: CGFloat = 26
    private let fade = CAGradientLayer()
    private var fadesTop = false
    private var fadesBottom = false

    override init(frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) {
        super.init(frame: frame, collectionViewLayout: layout)
        fade.colors = Self.colors(top: false, bottom: false)
        layer.mask = fade
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private static func colors(top: Bool, bottom: Bool) -> [CGColor] {
        let opaque = UIColor.black.cgColor, clear = UIColor.clear.cgColor
        return [top ? clear : opaque, opaque, opaque, bottom ? clear : opaque]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // The mask follows the visible bounds, so it stays at the edges while the content scrolls beneath it.
        fade.frame = bounds
        let h = max(bounds.height, 1)
        fade.locations = [0, NSNumber(value: Double(Self.topDepth / h)), NSNumber(value: Double(1 - Self.bottomDepth / h)), 1]
        CATransaction.commit()
        let top = contentOffset.y > -adjustedContentInset.top + 0.5
        let bottom = contentOffset.y + bounds.height < contentSize.height + adjustedContentInset.bottom - 0.5
        guard top != fadesTop || bottom != fadesBottom else { return }
        let from = Self.colors(top: fadesTop, bottom: fadesBottom)
        fadesTop = top
        fadesBottom = bottom
        let animation = CABasicAnimation(keyPath: "colors")
        let still = UIAccessibility.isReduceMotionEnabled
        animation.duration = still ? 0 : 0.15
        animation.fromValue = from
        fade.colors = Self.colors(top: top, bottom: bottom)
        fade.add(animation, forKey: "fade")
    }
}


extension EnvironmentValues {
    /// The grid's cell is highlighted: a finger is down on this key and no scroll has taken the touch.
    @Entry var keyPressed = false
}
