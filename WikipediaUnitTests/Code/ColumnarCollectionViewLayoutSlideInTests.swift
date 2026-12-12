import XCTest
import UIKit
@testable import WMF

// When new content slides in from the top of the Explore feed, a card that moves into the new
// first section arrives as a delete and an insert. The deleted copy must leave with the old
// content. Before the fix it kept its old frame, so it stayed in place under the new content
// while the new copy slid in over it.
final class ColumnarCollectionViewLayoutSlideInTests: XCTestCase {

    private var window: UIWindow!
    private var collectionView: UICollectionView!
    private var layout: RecordingColumnarCollectionViewLayout!
    private var dataSource: SectionedDataSource!

    @MainActor
    private func setUpCollectionView(itemCounts: [Int]) {
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        layout = RecordingColumnarCollectionViewLayout()
        dataSource = SectionedDataSource(itemCounts: itemCounts)
        collectionView = UICollectionView(frame: window.bounds, collectionViewLayout: layout)
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: SectionedDataSource.cellIdentifier)
        collectionView.dataSource = dataSource
        collectionView.delegate = dataSource
        window.addSubview(collectionView)
        window.makeKeyAndVisible()
        collectionView.layoutIfNeeded()
    }

    @MainActor
    private func frameOfItem(at indexPath: IndexPath, file: StaticString = #filePath, line: UInt = #line) throws -> CGRect {
        return try XCTUnwrap(layout.layoutAttributesForItem(at: indexPath), "no layout attributes for \(indexPath)", file: file, line: line).frame
    }

    // The daily rollover: a new first section appears, and the item at 0,1 moves into it.
    @MainActor
    func testDeletedItemLeavesWithOldContentWhenNewSectionSlidesIn() throws {
        setUpCollectionView(itemCounts: [3])
        let movedItemOldIndexPath = IndexPath(item: 1, section: 0)
        let movedItemOldFrame = try frameOfItem(at: movedItemOldIndexPath)
        let stayingItemOldFrame = try frameOfItem(at: IndexPath(item: 0, section: 0))

        layout.animateItems = true
        layout.slideInNewContentFromTheTop = true
        dataSource.itemCounts = [2, 2]
        collectionView.performBatchUpdates({
            collectionView.deleteItems(at: [movedItemOldIndexPath])
            collectionView.insertItems(at: [IndexPath(item: 0, section: 0), IndexPath(item: 1, section: 0)])
            collectionView.insertSections(IndexSet(integer: 0))
        })
        collectionView.layoutIfNeeded()

        // The old content moves down by the height of the new section.
        let stayingItemNewFrame = try frameOfItem(at: IndexPath(item: 0, section: 1))
        let slideDistance = stayingItemNewFrame.minY - stayingItemOldFrame.minY
        XCTAssertGreaterThan(slideDistance, 0)

        let finalAttributes = try XCTUnwrap(layout.finalAttributesByDisappearingIndexPath[movedItemOldIndexPath], "the layout was not asked for the final attributes of the deleted item")
        XCTAssertEqual(finalAttributes.frame.minY, movedItemOldFrame.minY + slideDistance, accuracy: 0.5, "the deleted item must move down with the old content")
        XCTAssertEqual(finalAttributes.alpha, 0)
    }

    // What the feed sends on a new day: a new first section, and every old item as a move to the
    // next section. The updater applies each move as a delete and an insert.
    @MainActor
    func testMovedItemsTravelWithOldContentWhenNewSectionSlidesIn() throws {
        setUpCollectionView(itemCounts: [3])
        let oldIndexPaths = (0..<3).map { IndexPath(item: $0, section: 0) }
        let newIndexPaths = (0..<3).map { IndexPath(item: $0, section: 1) }
        let oldFrames = try oldIndexPaths.map { try frameOfItem(at: $0) }

        layout.animateItems = true
        layout.slideInNewContentFromTheTop = true
        dataSource.itemCounts = [1, 3]
        collectionView.performBatchUpdates({
            for (old, new) in zip(oldIndexPaths, newIndexPaths) {
                collectionView.deleteItems(at: [old])
                collectionView.insertItems(at: [new])
            }
            collectionView.insertItems(at: [IndexPath(item: 0, section: 0)])
            collectionView.insertSections(IndexSet(integer: 0))
        })
        collectionView.layoutIfNeeded()

        for (index, oldFrame) in oldFrames.enumerated() {
            let newFrame = try frameOfItem(at: newIndexPaths[index])
            XCTAssertGreaterThan(newFrame.minY, oldFrame.minY)

            let finalAttributes = try XCTUnwrap(layout.finalAttributesByDisappearingIndexPath[oldIndexPaths[index]], "the layout was not asked for the final attributes of the deleted copy")
            XCTAssertEqual(finalAttributes.frame.minY, newFrame.minY, accuracy: 0.5, "the deleted copy must end where the item ends")

            let initialAttributes = try XCTUnwrap(layout.initialAttributesByAppearingIndexPath[newIndexPaths[index]], "the layout was not asked for the initial attributes of the inserted copy")
            XCTAssertEqual(initialAttributes.frame.minY, oldFrame.minY, accuracy: 0.5, "the inserted copy must start where the item was")
        }
    }

    // Control: with no slide, a deleted item fades where it is.
    @MainActor
    func testDeletedItemFadesInPlaceWhenNoContentSlidesIn() throws {
        setUpCollectionView(itemCounts: [3])
        let deletedIndexPath = IndexPath(item: 1, section: 0)
        let deletedItemOldFrame = try frameOfItem(at: deletedIndexPath)

        layout.animateItems = true
        layout.slideInNewContentFromTheTop = false
        dataSource.itemCounts = [2]
        collectionView.performBatchUpdates({
            collectionView.deleteItems(at: [deletedIndexPath])
        })
        collectionView.layoutIfNeeded()

        let finalAttributes = try XCTUnwrap(layout.finalAttributesByDisappearingIndexPath[deletedIndexPath], "the layout was not asked for the final attributes of the deleted item")
        XCTAssertEqual(finalAttributes.frame.minY, deletedItemOldFrame.minY, accuracy: 0.5)
        XCTAssertEqual(finalAttributes.alpha, 0)
    }
}

private final class RecordingColumnarCollectionViewLayout: ColumnarCollectionViewLayout {
    var finalAttributesByDisappearingIndexPath: [IndexPath: UICollectionViewLayoutAttributes] = [:]

    var initialAttributesByAppearingIndexPath: [IndexPath: UICollectionViewLayoutAttributes] = [:]

    override func initialLayoutAttributesForAppearingItem(at itemIndexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        let attributes = super.initialLayoutAttributesForAppearingItem(at: itemIndexPath)
        if let recorded = attributes?.copy() as? UICollectionViewLayoutAttributes {
            initialAttributesByAppearingIndexPath[itemIndexPath] = recorded
        }
        return attributes
    }

    override func finalLayoutAttributesForDisappearingItem(at itemIndexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        let attributes = super.finalLayoutAttributesForDisappearingItem(at: itemIndexPath)
        if let recorded = attributes?.copy() as? UICollectionViewLayoutAttributes {
            finalAttributesByDisappearingIndexPath[itemIndexPath] = recorded
        }
        return attributes
    }
}

private final class SectionedDataSource: NSObject, UICollectionViewDataSource, UICollectionViewDelegate, ColumnarCollectionViewLayoutDelegate {
    static let cellIdentifier = "Cell"
    private let itemHeight: CGFloat = 100

    var itemCounts: [Int]

    init(itemCounts: [Int]) {
        self.itemCounts = itemCounts
        super.init()
    }

    // MARK: - UICollectionViewDataSource

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return itemCounts.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return itemCounts[section]
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        return collectionView.dequeueReusableCell(withReuseIdentifier: SectionedDataSource.cellIdentifier, for: indexPath)
    }

    // MARK: - ColumnarCollectionViewLayoutDelegate

    func collectionView(_ collectionView: UICollectionView, estimatedHeightForItemAt indexPath: IndexPath, forColumnWidth columnWidth: CGFloat) -> ColumnarCollectionViewLayoutHeightEstimate {
        return ColumnarCollectionViewLayoutHeightEstimate(precalculated: true, height: itemHeight)
    }

    func collectionView(_ collectionView: UICollectionView, estimatedHeightForHeaderInSection section: Int, forColumnWidth columnWidth: CGFloat) -> ColumnarCollectionViewLayoutHeightEstimate {
        return ColumnarCollectionViewLayoutHeightEstimate(precalculated: true, height: 0)
    }

    func collectionView(_ collectionView: UICollectionView, estimatedHeightForFooterInSection section: Int, forColumnWidth columnWidth: CGFloat) -> ColumnarCollectionViewLayoutHeightEstimate {
        return ColumnarCollectionViewLayoutHeightEstimate(precalculated: true, height: 0)
    }

    func collectionView(_ collectionView: UICollectionView, shouldShowFooterForSection section: Int) -> Bool {
        return false
    }

    func metrics(with boundsSize: CGSize, readableWidth: CGFloat, layoutMargins: UIEdgeInsets) -> ColumnarCollectionViewLayoutMetrics {
        return ColumnarCollectionViewLayoutMetrics.tableViewMetrics(with: boundsSize, readableWidth: readableWidth, layoutMargins: layoutMargins)
    }
}
