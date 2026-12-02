//
//  CutlingGrid.swift
//  Cutling
//
//  The main screen's grid of cards on Apple's own UICollectionView, the cards kept as SwiftUI cells
//  (UIHostingConfiguration): a held card lifts and is carried by the collection view's drag and drop as a Shortcuts
//  tile is, neighbours make room as it moves, Select mode is the collection view's own multiple selection (tap, and
//  the two-finger slide of Photos, Files and Mail), and the card's menu is a UIContextMenu. The screen around it
//  (title, search, toolbars, sheets, the tutorial) stays SwiftUI in MainContentView.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI
import UIKit
import TipKit

// MARK: - What the grid is given

/// A card to centre in the grid, or the end of the grid when `card` is nil; `token` makes each request a change.
struct GridScrollRequest: Equatable {
    let card: UUID?
    let token = UUID()
}

/// What a card's menu and tap do, written by the screen.
struct GridCardActions {
    var tap: (Cutling) -> Void
    var copy: (Cutling) -> Void
    var share: (Cutling) -> Void
    var togglePin: (Cutling) -> Void
    var copyPlain: (Cutling) -> Void
    /// The card, its frame in the window and a picture of it, which the editor's zoom grows out of.
    var edit: (Cutling, CGRect, UIImage?) -> Void
    /// The zoomed card changed while its editor was open (renamed, a new icon, moved by the sort): its new frame and
    /// picture, so the closing zoom lands on the card as it now is.
    var zoomPicture: (UUID, CGRect, UIImage) -> Void = { _, _, _ in }
    /// Opens the card's editor in a window of its own, as Shortcuts' Edit in New Window; offered where iOS runs more
    /// than one of the app's windows (iPad, the iPhone Duo).
    var editInNewWindow: (Cutling) -> Void = { _ in }
    var duplicate: (Cutling) -> Void
    var rename: (Cutling) -> Void
    var chooseIcon: (Cutling) -> Void
    var info: (Cutling) -> Void
    var delete: (Cutling) -> Void
}

/// How the walkthrough treats the cards: the card it points at, and what every card may do meanwhile.
struct GridTutorial: Equatable {
    var isActive = false
    var targetID: UUID?
    var targetMode: CardTutorialMode = .normal
    var otherMode: CardTutorialMode = .normal

    func mode(of id: UUID) -> CardTutorialMode { id == targetID ? targetMode : otherMode }
}

// MARK: - Sections and items

nonisolated enum GridSection: Hashable, Sendable { case tip, pinnedHeader, pinned, restHeader, rest }

nonisolated enum GridItemID: Hashable, Sendable {
    case tip
    case pinnedHeader
    case restHeader
    case card(UUID)

    var cardID: UUID? {
        if case .card(let id) = self { return id }
        return nil
    }
}

// MARK: - SwiftUI side

struct CutlingGridView: UIViewControllerRepresentable {
    let store: CutlingStore
    let pinned: [Cutling]
    let rest: [Cutling]
    /// The Pinned and Cutlings groups with their headers; false is one group without headers (searching, nothing pinned).
    let showsGroups: Bool
    let pinnedFolded: Bool
    let isSelecting: Bool
    /// Cards move only on the full grid, not while a search filters it.
    let canReorder: Bool
    let showsTip: Bool
    let copiedID: UUID?
    /// The card the editor is zoomed out of: hidden while the editor is open and through both zooms, as iOS hides a
    /// SwiftUI zoom source, so the card itself seems to become the editor and to come back (the picture laid over it stands in).
    let zoomedID: UUID?
    /// The namespace the editor's zoom finds its card in: each card is its own zoom source, as in 1.6's SwiftUI grid.
    var zoomNamespace: Namespace.ID? = nil
    let tutorial: GridTutorial
    let scrollRequest: GridScrollRequest?
    @Binding var selectedIDs: Set<UUID>
    let actions: GridCardActions
    let toggleFold: () -> Void
    /// A group's cards in the order a drop left them.
    let move: ([UUID]) -> Void

    func makeUIViewController(context: Context) -> CutlingGridController {
        let controller = CutlingGridController()
        controller.update(self)
        return controller
    }

    func updateUIViewController(_ controller: CutlingGridController, context: Context) {
        controller.update(self)
    }
}

// MARK: - The collection view

@MainActor
final class CutlingGridController: UIViewController {
    private var props: CutlingGridView!
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<GridSection, GridItemID>!
    private var cutlings: [UUID: Cutling] = [:]
    private var lastLayout: Layout?
    /// The card being carried: its place is empty while it is away, as in Shortcuts.
    private var carriedID: UUID?
    /// The last place a card was proposed to land, for a release where UIKit reports none.
    private var lastProposed: IndexPath?
    private var lastScrollToken: UUID?

    private static let gap: CGFloat = 12
    private static let inset: CGFloat = 16
    private static let tapHaptic = UIImpactFeedbackGenerator(style: .light)

    /// The order and grouping of what the collection view holds, compared to see whether its snapshot must be applied again.
    private struct Layout: Equatable {
        var pinned: [UUID]
        var rest: [UUID]
        var showsGroups: Bool
        var pinnedFolded: Bool
        var showsTip: Bool
    }

    /// What a card shows beyond its cutling and its selection.
    private struct CardState {
        var isSelecting: Bool
        var isCopied: Bool
        var tutorialMode: CardTutorialMode
    }

    // MARK: Setup

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: makeLayout())
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.alwaysBounceVertical = true
        collectionView.keyboardDismissMode = .onDrag
        collectionView.delegate = self
        collectionView.dragDelegate = self
        collectionView.dropDelegate = self
        collectionView.reorderingCadence = .immediate
        collectionView.allowsMultipleSelectionDuringEditing = true
        collectionView.allowsSelectionDuringEditing = true
        collectionView.allowsSelection = true
        view.addSubview(collectionView)
        // The grid ends where the keyboard begins, so the last cards can be scrolled above it while a search is typed; with
        // no keyboard it runs under the bottom bar, as the cards did.
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
        ])

        let cell = UICollectionView.CellRegistration<UICollectionViewCell, GridItemID> { [weak self] cell, _, item in
            cell.backgroundConfiguration = .clear()
            cell.automaticallyUpdatesBackgroundConfiguration = false
            cell.configurationUpdateHandler = { [weak self] cell, state in
                guard let self else { return }
                cell.contentConfiguration = self.configuration(for: item, selected: state.isSelected)
                // The zoomed card is hidden on the cell, not in its SwiftUI content, so a fresh picture can be drawn of it.
                if case .card(let id) = item { cell.contentView.alpha = self.props.zoomedID == id ? 0 : 1 } else { cell.contentView.alpha = 1 }
            }
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { collectionView, indexPath, item in
            collectionView.dequeueConfiguredReusableCell(using: cell, for: indexPath, item: item)
        }

        // Dynamic Type changes the cards' height and column count.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: CutlingGridController, _) in
            controller.collectionView.collectionViewLayout.invalidateLayout()
        }

        render()
    }

    /// The navigation bar's large title and its search field follow this scroll view, not the hosting controller's own.
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        var ancestor = parent
        while let controller = ancestor, !(controller is UINavigationController) {
            controller.setContentScrollView(collectionView, for: .top)
            controller.setContentScrollView(collectionView, for: .bottom)
            ancestor = controller.parent
        }
    }

    // MARK: Scroll position

    /// How far the cards were scrolled from the top when the screen went away (the editor opened over it); the bars'
    /// insets change while it is away, and UIKit then leaves the cards where they were in points, not where they were scrolled to.
    private var scrolledFromTop: CGFloat?

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        scrolledFromTop = collectionView.contentOffset.y + collectionView.adjustedContentInset.top
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        restoreScroll()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        restoreScroll()
        scrolledFromTop = nil
    }

    private func restoreScroll() {
        guard let scrolledFromTop else { return }
        let target = scrolledFromTop - collectionView.adjustedContentInset.top
        if abs(collectionView.contentOffset.y - target) > 0.5 { collectionView.setContentOffset(CGPoint(x: 0, y: target), animated: false) }
    }

    // MARK: Layout

    /// The cards' size: 140 pt at the default text size, growing with it, as `CardGrid` sizes them for the other lists.
    private func cardHeight(_ traits: UITraitCollection) -> CGFloat {
        UIFontMetrics(forTextStyle: .body).scaledValue(for: 140, compatibleWith: traits)
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            guard let self, let section = self.dataSource.sectionIdentifier(for: index) else { return nil }
            let layout: NSCollectionLayoutSection
            switch section {
            case .tip, .pinnedHeader, .restHeader:
                let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(44))
                let item = NSCollectionLayoutItem(layoutSize: size)
                layout = NSCollectionLayoutSection(group: .horizontal(layoutSize: size, subitems: [item]))
            case .pinned, .rest:
                let traits = environment.traitCollection
                let accessibility = traits.preferredContentSizeCategory.isAccessibilityCategory
                let width = environment.container.effectiveContentSize.width - 2 * Self.inset
                let minimum: CGFloat = accessibility ? 320 : 160
                let count = GridColumns.count(width: width, minimum: minimum, spacing: Self.gap)
                let itemWidth = GridColumns.itemWidth(width: width, count: count, maximum: accessibility ? 520 : 240, spacing: Self.gap)
                let height = self.cardHeight(traits)
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(itemWidth), heightDimension: .absolute(height)))
                let group = NSCollectionLayoutGroup.horizontal(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(height)),
                    subitems: [item]
                )
                group.interItemSpacing = .fixed(Self.gap)
                layout = NSCollectionLayoutSection(group: group)
                layout.interGroupSpacing = Self.gap
            }
            // The rows sit 12 pt apart, 16 pt in from the edges; the tip above the cards pads itself, so an absent tip leaves no gap.
            let first = index == 0
            let last = index == self.collectionView.numberOfSections - 1
            let top: CGFloat = section == .tip ? 0 : (first || self.dataSource.sectionIdentifier(for: index - 1) == .tip ? Self.inset : Self.gap)
            layout.contentInsets = NSDirectionalEdgeInsets(top: top, leading: Self.inset, bottom: last ? Self.inset : 0, trailing: Self.inset)
            return layout
        }
    }

    // MARK: Update from SwiftUI

    func update(_ new: CutlingGridView) {
        props = new
        if isViewLoaded { render() }
    }

    #if DEBUG
    /// `-GRID_TIMING <file>` (Debug builds) appends one line per `render()`: the cards it held and its milliseconds.
    private static let timingFile: String? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-GRID_TIMING"), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }()
    #endif

    /// Puts what the screen gave the grid on the collection view: the cards that changed are redrawn, the rest move or stay.
    private func render() {
        #if DEBUG
        guard let file = Self.timingFile else { return renderNow() }
        let start = CACurrentMediaTime()
        renderNow()
        let line = String(format: "render %d cards %.1f ms\n", props.pinned.count + props.rest.count, (CACurrentMediaTime() - start) * 1000)
        if !FileManager.default.fileExists(atPath: file) { FileManager.default.createFile(atPath: file, contents: nil) }
        if let handle = FileHandle(forWritingAtPath: file) {
            handle.seekToEndOfFile()
            handle.write(Data(line.utf8))
            try? handle.close()
        }
        #else
        renderNow()
        #endif
    }

    private func renderNow() {
        let new = props!

        cutlings = Dictionary((new.pinned + new.rest).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        if collectionView.isEditing != new.isSelecting { collectionView.isEditing = new.isSelecting }
        // The two-finger slide leaves the collection view in multiple selection, which browsing must not keep.
        if !new.isSelecting { collectionView.allowsMultipleSelection = false }
        collectionView.dragInteractionEnabled = !new.isSelecting

        // The cards and headers are re-applied only when their order or the groups changed, which is the only part that
        // costs time with thousands of cards; what a card shows is read again by the cells on screen.
        let layout = Layout(pinned: new.pinned.map(\.id), rest: new.rest.map(\.id), showsGroups: new.showsGroups, pinnedFolded: new.pinnedFolded, showsTip: new.showsTip)
        if layout != lastLayout {
            lastLayout = layout
            var snapshot = NSDiffableDataSourceSnapshot<GridSection, GridItemID>()
            if new.showsTip {
                snapshot.appendSections([.tip])
                snapshot.appendItems([.tip])
            }
            if new.showsGroups {
                snapshot.appendSections([.pinnedHeader])
                snapshot.appendItems([.pinnedHeader])
                if !new.pinnedFolded {
                    snapshot.appendSections([.pinned])
                    snapshot.appendItems(layout.pinned.map { .card($0) })
                }
                snapshot.appendSections([.restHeader])
                snapshot.appendItems([.restHeader])
                snapshot.appendSections([.rest])
                snapshot.appendItems(layout.rest.map { .card($0) })
            } else {
                snapshot.appendSections([.rest])
                snapshot.appendItems((layout.pinned + layout.rest).map { .card($0) })
            }
            let animate = view.window != nil && !(unsafe UIAccessibility.isReduceMotionEnabled)
            dataSource.apply(snapshot, animatingDifferences: animate) { [weak self] in self?.publishTutorialFrames() }
        }
        for cell in collectionView.visibleCells { cell.setNeedsUpdateConfiguration() }
        refreshZoomPicture()

        syncSelection(new.selectedIDs)
        if let request = new.scrollRequest, request.token != lastScrollToken {
            lastScrollToken = request.token
            scroll(to: request)
        }
    }

    /// The collection view's selection follows the screen's (cleared after a delete or on leaving Select).
    private func syncSelection(_ ids: Set<UUID>) {
        let selected = Set((collectionView.indexPathsForSelectedItems ?? []).compactMap { dataSource.itemIdentifier(for: $0)?.cardID })
        guard selected != ids else { return }
        for id in selected.subtracting(ids) {
            if let path = dataSource.indexPath(for: .card(id)) { collectionView.deselectItem(at: path, animated: false) }
        }
        for id in ids.subtracting(selected) {
            if let path = dataSource.indexPath(for: .card(id)) { collectionView.selectItem(at: path, animated: false, scrollPosition: []) }
        }
    }

    private func scroll(to request: GridScrollRequest) {
        if let card = request.card {
            guard let path = dataSource.indexPath(for: .card(card)) else { return }
            collectionView.scrollToItem(at: path, at: .centeredVertically, animated: true)
        } else {
            let snapshot = dataSource.snapshot()
            guard let last = snapshot.itemIdentifiers.last, let path = dataSource.indexPath(for: last) else { return }
            collectionView.scrollToItem(at: path, at: .bottom, animated: true)
        }
    }

    // MARK: Cell content

    private func configuration(for item: GridItemID, selected: Bool) -> UIContentConfiguration {
        // The view is built here, so the cell's configuration holds no reference to the controller.
        let view = content(for: item, selected: selected)
        return UIHostingConfiguration { view }.margins(.all, 0)
    }

    @ViewBuilder
    private func content(for item: GridItemID, selected: Bool) -> some View {
        switch item {
        case .tip:
            TipView(DragToSelectTip())
                .padding(.top, 8)
        case .pinnedHeader:
            PinnedHeaderRow(count: props.pinned.count, isFolded: props.pinnedFolded, toggle: props.toggleFold)
        case .restHeader:
            GroupHeaderRow(title: "Cutlings")
        case .card(let id):
            if let cutling = cutlings[id] {
                let state = CardState(
                    isSelecting: props.isSelecting,
                    isCopied: props.copiedID == id,
                    tutorialMode: props.tutorial.mode(of: id)
                )
                CardView(
                    item: cutling,
                    isSelecting: state.isSelecting,
                    isSelected: selected,
                    isCopied: state.isCopied,
                    onCopy: { [weak self] in self?.copy(id) },
                    onTogglePin: { [weak self] in self?.togglePin(id) },
                    tutorialMode: state.tutorialMode
                )
                .opacity(carriedID == id ? 0 : 1)
                .environmentObject(props.store)
                .modifier(CardZoomSource(id: id, namespace: props.zoomNamespace))
            }
        }
    }

    private func togglePin(_ id: UUID) {
        guard let cutling = cutlings[id] else { return }
        props.actions.togglePin(cutling)
    }

    private func edit(_ id: UUID) {
        guard let cutling = cutlings[id], let path = dataSource.indexPath(for: .card(id)),
              let cell = collectionView.cellForItem(at: path) else { return }
        let picture = UIGraphicsImageRenderer(bounds: cell.bounds).image { _ in
            cell.drawHierarchy(in: cell.bounds, afterScreenUpdates: false)
        }
        zoomedCutling = cutling
        // In window coordinates, which SwiftUI calls global, wherever the grid sits in the window.
        props.actions.edit(cutling, cell.convert(cell.bounds, to: nil), picture)
    }

    /// The zoomed card as its picture last showed it.
    private var zoomedCutling: Cutling?

    /// While the editor is open, a change to its card is drawn again once the cell has taken it, with the cell shown
    /// for that one drawing (the editor covers the grid), so the closing zoom lands on the card as it now is.
    private func refreshZoomPicture() {
        guard let id = props.zoomedID else { zoomedCutling = nil; return }
        guard let cutling = cutlings[id], cutling != zoomedCutling else { return }
        zoomedCutling = cutling
        DispatchQueue.main.async { [weak self] in
            guard let self, self.props.zoomedID == id, let path = self.dataSource.indexPath(for: .card(id)),
                  let cell = self.collectionView.cellForItem(at: path) else { return }
            cell.contentView.alpha = 1
            cell.layoutIfNeeded()
            let picture = UIGraphicsImageRenderer(bounds: cell.bounds).image { _ in
                cell.drawHierarchy(in: cell.bounds, afterScreenUpdates: true)
            }
            cell.contentView.alpha = 0
            self.props.actions.zoomPicture(id, cell.convert(cell.bounds, to: nil), picture)
        }
    }

    // MARK: Walkthrough frames

    /// The walkthrough's spotlight reads window frames; the target card moves with every scroll.
    private func publishTutorialFrames() {
        guard props.tutorial.isActive, let id = props.tutorial.targetID,
              let path = dataSource.indexPath(for: .card(id)), let cell = collectionView.cellForItem(at: path) else { return }
        let card = cell.convert(cell.bounds, to: nil)
        let tutorial = TutorialCoordinator.shared
        tutorial.frames[.card] = card
    }

    // MARK: Card shape of the lift and the menu

    /// The card's outline for the lift and the drop: continuous corners, no background. Its radius is 25.1 pt, not the card's 24:
    /// lifted at x1.047 it then measures 26.3 pt, the corner of Shortcuts' lifted tile (round 2: 25.3 against 26.3). The
    /// larger radius only cuts the lifted copy's corners a little deeper, inside the card's own.
    private func shapeOf(_ path: IndexPath) -> UIBezierPath? {
        guard let cell = collectionView.cellForItem(at: path) else { return nil }
        return UIBezierPath(cgPath: RoundedRectangle(cornerRadius: 25.1, style: .continuous).path(in: cell.bounds).cgPath)
    }

    private func isCard(_ path: IndexPath) -> Bool { dataSource.itemIdentifier(for: path)?.cardID != nil }
}

// MARK: - Selection, taps and the menu

extension CutlingGridController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        isCard(indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, shouldBeginMultipleSelectionInteractionAt indexPath: IndexPath) -> Bool {
        props.isSelecting && isCard(indexPath)
    }

    /// Outside Select mode a tap opens the card's editor, zooming out of the card, as a tap on a Shortcuts tile opens
    /// its editor (iOS 27); the selection it left is cleared at once.
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard !props.isSelecting else { return publishSelection() }
        collectionView.deselectItem(at: indexPath, animated: false)
        guard let id = dataSource.itemIdentifier(for: indexPath)?.cardID else { return }
        let mode = props.tutorial.mode(of: id)
        guard mode == .normal || mode == .tapToOpen else { return }
        edit(id)
    }

    /// The card's Copy button.
    private func copy(_ id: UUID) {
        guard let cutling = cutlings[id], props.tutorial.mode(of: id) == .normal else { return }
        Self.tapHaptic.impactOccurred()
        props.actions.tap(cutling)
    }
    func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) { publishSelection() }

    private func publishSelection() {
        let ids = Set((collectionView.indexPathsForSelectedItems ?? []).compactMap { dataSource.itemIdentifier(for: $0)?.cardID })
        if ids != props.selectedIDs { props.selectedIDs = ids }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) { publishTutorialFrames() }

    // MARK: Context menu

    func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemsAt indexPaths: [IndexPath], point: CGPoint) -> UIContextMenuConfiguration? {
        guard indexPaths.count == 1, let indexPath = indexPaths.first else { return nil }
        guard !props.isSelecting, let id = dataSource.itemIdentifier(for: indexPath)?.cardID, let cutling = cutlings[id],
              props.tutorial.mode(of: id) == .normal else { return nil }
        // No preview controller: the system lifts the card itself at its own size, as Shortcuts lifts a tile, so the menu
        // opens under it on iPhone and iPad alike (a wider preview of the whole text pushed the iPad's menu to its side).
        return UIContextMenuConfiguration(identifier: id as NSUUID, previewProvider: nil,
                                          actionProvider: { [weak self] _ in self?.menu(for: cutling) })
    }

    // The system lifts the cell itself (x1.06, as Shortcuts lifts a tile), clipped to the card's own shape: its default clip
    // is a smaller plain rounded rectangle, which left the grid's grey in the card's corners.
    func collectionView(_ collectionView: UICollectionView, contextMenuConfiguration configuration: UIContextMenuConfiguration,
                        highlightPreviewForItemAt indexPath: IndexPath) -> UITargetedPreview? {
        cardPreview(at: indexPath)
    }

    func collectionView(_ collectionView: UICollectionView, contextMenuConfiguration configuration: UIContextMenuConfiguration,
                        dismissalPreviewForItemAt indexPath: IndexPath) -> UITargetedPreview? {
        cardPreview(at: indexPath)
    }

    private func cardPreview(at indexPath: IndexPath) -> UITargetedPreview? {
        guard let cell = collectionView.cellForItem(at: indexPath) else { return nil }
        let parameters = UIPreviewParameters()
        // The card's shape: 24 pt continuous corners (cardShape in CardView).
        let shape = UIBezierPath(roundedRect: cell.contentView.bounds, cornerRadius: 24)
        parameters.visiblePath = shape
        parameters.shadowPath = shape
        parameters.backgroundColor = .clear
        return UITargetedPreview(view: cell.contentView, parameters: parameters)
    }

    private func menu(for cutling: Cutling) -> UIMenu {
        let actions = props.actions
        // Laid out as Shortcuts lays out a shortcut's menu: what changes the card, then Share; then Duplicate, Pin
        // (where Shortcuts has Move) and Delete. A tap on the card copies it, so Copy needs no row.
        let editAction = UIAction(title: String(localized: "Edit"), image: UIImage(systemName: "ellipsis.circle")) { [weak self] _ in self?.edit(cutling.id) }
        editAction.accessibilityIdentifier = "editButton"   // UI tests find Edit by it in every language, as when the menu was SwiftUI's
        var first: [UIMenuElement] = [editAction]
        if UIApplication.shared.supportsMultipleScenes {
            first.append(UIAction(title: String(localized: "Edit in New Window"), image: UIImage(systemName: "plus.square")) { _ in actions.editInNewWindow(cutling) })
        }
        first.append(UIAction(title: String(localized: "Rename"), image: UIImage(systemName: "pencil")) { _ in actions.rename(cutling) })
        if cutling.kind == .text {
            first.append(UIAction(title: String(localized: "Choose Icon"), image: UIImage(systemName: "square.dashed")) { _ in actions.chooseIcon(cutling) })
        }
        first.append(UIAction(title: String(localized: "Details"), image: UIImage(systemName: "info.circle")) { _ in actions.info(cutling) })
        first.append(UIAction(title: String(localized: "Share"), image: UIImage(systemName: "square.and.arrow.up")) { _ in actions.share(cutling) })
        // Copy keeps formatting; this drops it.
        if cutling.kind == .text, cutling.textFormat == .rich {
            first.append(UIAction(title: String(localized: "Copy as Plain Text"), image: UIImage(systemName: "textformat")) { _ in actions.copyPlain(cutling) })
        }
        let second: [UIMenuElement] = [
            UIAction(title: String(localized: "Duplicate"), image: UIImage(systemName: "plus.square.on.square")) { _ in actions.duplicate(cutling) },
            cutling.isPinned
                ? UIAction(title: String(localized: "Unpin"), image: UIImage(systemName: "pin.slash")) { _ in actions.togglePin(cutling) }
                : UIAction(title: String(localized: "Pin"), image: UIImage(systemName: "pin")) { _ in actions.togglePin(cutling) },
            UIAction(title: String(localized: "Delete"), image: UIImage(systemName: "trash"), attributes: .destructive) { _ in actions.delete(cutling) },
        ]
        return UIMenu(children: [UIMenu(options: .displayInline, children: first), UIMenu(options: .displayInline, children: second)])
    }
}

// MARK: - Drag out and reorder

extension CutlingGridController: UICollectionViewDragDelegate {
    func collectionView(_ collectionView: UICollectionView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        guard !props.isSelecting, let id = dataSource.itemIdentifier(for: indexPath)?.cardID, let cutling = cutlings[id],
              props.tutorial.mode(of: id) == .normal else { return [] }
        let provider = NSItemProvider()
        let payload = props.store.dragPayload(for: cutling)
        provider.register(payload)
        let item = UIDragItem(itemProvider: provider)
        item.localObject = id
        return [item]
    }

    func collectionView(_ collectionView: UICollectionView, dragSessionWillBegin session: UIDragSession) {
        carriedID = session.items.first?.localObject as? UUID
        for cell in collectionView.visibleCells { cell.setNeedsUpdateConfiguration() }
    }

    func collectionView(_ collectionView: UICollectionView, dragSessionDidEnd session: UIDragSession) {
        carriedID = nil
        lastProposed = nil
        for cell in collectionView.visibleCells { cell.setNeedsUpdateConfiguration() }
    }

    func collectionView(_ collectionView: UICollectionView, dragPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters? {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        parameters.visiblePath = shapeOf(indexPath)
        return parameters
    }
}

extension CutlingGridController: UICollectionViewDropDelegate {
    /// Only the grid's own cards are taken here, to move them; what other apps drop in is taken by the screen around the grid.
    func collectionView(_ collectionView: UICollectionView, canHandle session: UIDropSession) -> Bool {
        session.localDragSession != nil && session.localDragSession?.items.first?.localObject is UUID
    }

    func collectionView(_ collectionView: UICollectionView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath destination: IndexPath?) -> UICollectionViewDropProposal {
        // A card lands only among the cards of its own group, and never while searching or selecting.
        guard !props.isSelecting, props.canReorder,
              let id = session.localDragSession?.items.first?.localObject as? UUID,
              let source = dataSource.indexPath(for: .card(id)),
              let destination, destination.section == source.section else {
            return UICollectionViewDropProposal(operation: .cancel)
        }
        lastProposed = destination
        return UICollectionViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    func collectionView(_ collectionView: UICollectionView, performDropWith coordinator: UICollectionViewDropCoordinator) {
        // A release over a gap between cards reports no destination; the last place the drag proposed stands.
        guard let dropped = coordinator.items.first, let id = dropped.dragItem.localObject as? UUID,
              let destination = coordinator.destinationIndexPath ?? lastProposed else { return }
        var snapshot = dataSource.snapshot()
        guard let section = snapshot.sectionIdentifier(containingItem: .card(id)) else { return }
        let group = snapshot.itemIdentifiers(inSection: section).compactMap(\.cardID)
        // The index is where the card ends up once it is taken out of its old place.
        let before = GridReorder.before(group, moving: id, atIndex: destination.item)
        guard let order = GridReorder.moved(group, sources: [id], before: before), order != group else {
            coordinator.drop(dropped.dragItem, toItemAt: destination)
            return
        }
        if let before {
            snapshot.moveItem(.card(id), beforeItem: .card(before))
        } else if let last = group.last(where: { $0 != id }) {
            snapshot.moveItem(.card(id), afterItem: .card(last))
        }
        dataSource.apply(snapshot, animatingDifferences: !(unsafe UIAccessibility.isReduceMotionEnabled))
        coordinator.drop(dropped.dragItem, toItemAt: dataSource.indexPath(for: .card(id)) ?? destination)
        props.move(order)
    }

    func collectionView(_ collectionView: UICollectionView, dropPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters? {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        parameters.visiblePath = shapeOf(indexPath)
        return parameters
    }
}

// MARK: - Header rows

/// The Pinned group's title row: the fold chevron sits on the cards' ••• centres, the folded group shows its count.
private struct PinnedHeaderRow: View {
    let count: Int
    let isFolded: Bool
    let toggle: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 8) {
            Text("Pinned")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if isFolded {
                Text(count, format: .number)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(action: toggle) {
                Image(systemName: isFolded ? "chevron.right" : "chevron.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(colorScheme == .dark ? Color.accentColor : Color(red: 0, green: 115 / 255, blue: 80 / 255))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 12)
            .frame(height: 25)
            .accessibilityLabel(isFolded ? Text("Show Pinned") : Text("Hide Pinned"))
        }
        .padding(.leading, 4)
        .frame(maxWidth: .infinity)
    }
}

private struct GroupHeaderRow: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .padding(.leading, 4)
            .padding(.top, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
#endif

/// A card is the source its editor zooms out of and back into, as in 1.6, where the zoom source was the card itself.
private struct CardZoomSource: ViewModifier {
    let id: UUID
    let namespace: Namespace.ID?
    func body(content: Content) -> some View {
        if let namespace { content.zoomSource(id: id, in: namespace, cornerRadius: 24) } else { content }
    }
}
