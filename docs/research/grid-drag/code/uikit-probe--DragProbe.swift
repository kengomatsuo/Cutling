//  DragProbe.swift: clone-only probe of what UIKit gives for carrying a collection view cell (launch with -DRAGPROBE YES -PROBEMODE n).
#if DEBUG && os(iOS)
import SwiftUI
import UIKit

struct DragProbeView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ProbeController { ProbeController(mode: Int(UserDefaults.standard.string(forKey: "PROBEMODE") ?? "") ?? 1) }
    func updateUIViewController(_ vc: ProbeController, context: Context) {}
}

private struct ProbeCard: View {
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "house.fill").font(.title2).foregroundStyle(.blue)
            Text(title).font(.headline)
            Text("123 Main Street, Apt 4B").font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("cutlingCard")
        .accessibilityLabel(title)
    }
}

final class ProbeController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate,
                             UICollectionViewDragDelegate, UICollectionViewDropDelegate {
    var titles = (1...11).map { "Card \($0)" }
    let mode: Int
    var collection: UICollectionView!

    init(mode: Int) { self.mode = mode; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        let layout = UICollectionViewFlowLayout()
        let width = (UIScreen.main.bounds.width - 32 - 12) / 2
        layout.itemSize = CGSize(width: width, height: 139)
        layout.minimumLineSpacing = 12; layout.minimumInteritemSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 120, left: 16, bottom: 16, right: 16)
        collection = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collection.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collection.backgroundColor = .clear
        collection.dataSource = self; collection.delegate = self
        collection.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c")
        view.addSubview(collection)
        if mode == 1 {
            let press = UILongPressGestureRecognizer(target: self, action: #selector(longPress(_:)))
            press.minimumPressDuration = 0.4
            collection.addGestureRecognizer(press)
        } else {
            collection.dragInteractionEnabled = true
            collection.dragDelegate = self; collection.dropDelegate = self
        }
    }

    @objc func longPress(_ g: UILongPressGestureRecognizer) {
        let point = g.location(in: collection)
        switch g.state {
        case .began:
            guard let ip = collection.indexPathForItem(at: point) else { return }
            _ = collection.beginInteractiveMovementForItem(at: ip)
        case .changed: collection.updateInteractiveMovementTargetPosition(point)
        case .ended: collection.endInteractiveMovement()
        default: collection.cancelInteractiveMovement()
        }
    }

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int { titles.count }
    func collectionView(_ cv: UICollectionView, cellForItemAt ip: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: "c", for: ip)
        cell.contentConfiguration = UIHostingConfiguration { ProbeCard(title: titles[ip.item]) }.margins(.all, 0)
        cell.backgroundColor = .clear
        return cell
    }
    func collectionView(_ cv: UICollectionView, canMoveItemAt ip: IndexPath) -> Bool { true }
    func collectionView(_ cv: UICollectionView, moveItemAt s: IndexPath, to d: IndexPath) {
        titles.insert(titles.remove(at: s.item), at: d.item)
    }

    // drag and drop (modes 2, 3)
    func collectionView(_ cv: UICollectionView, itemsForBeginning session: UIDragSession, at ip: IndexPath) -> [UIDragItem] {
        [UIDragItem(itemProvider: NSItemProvider(object: titles[ip.item] as NSString))]
    }
    func collectionView(_ cv: UICollectionView, dragPreviewParametersForItemAt ip: IndexPath) -> UIDragPreviewParameters? {
        guard mode == 3 else { return nil }
        let p = UIDragPreviewParameters()
        p.backgroundColor = .clear
        p.visiblePath = UIBezierPath(roundedRect: cv.cellForItem(at: ip)?.bounds ?? .zero, cornerRadius: 24)
        return p
    }
    func collectionView(_ cv: UICollectionView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath d: IndexPath?) -> UICollectionViewDropProposal {
        UICollectionViewDropProposal(operation: session.localDragSession != nil ? .move : .cancel, intent: .insertAtDestinationIndexPath)
    }
    func collectionView(_ cv: UICollectionView, performDropWith coordinator: UICollectionViewDropCoordinator) {
        guard let item = coordinator.items.first, let src = item.sourceIndexPath, let dst = coordinator.destinationIndexPath else { return }
        cv.performBatchUpdates { titles.insert(titles.remove(at: src.item), at: dst.item); cv.moveItem(at: src, to: dst) }
        coordinator.drop(item.dragItem, toItemAt: dst)
    }
}
#endif
