https://developer.apple.com/documentation/uikit/uicollectionview/updateinteractivemovementtargetposition(_:) | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE updateInteractiveMovementTargetPosition(_:) PLATFORMS [('iOS', '9.0'), ('iPadOS', '9.0'), ('Mac Catalyst', '13.1'), ('tvOS', '9.0'), ('visionOS', '1.0')]
Updates the position of the item within the collection view’s bounds.
  
## Discussion
 When moving an item interactively, use this method to provide the collection view with the item’s new position. When using a gesture recognizer to track user interactions with the item, call this method each time the gesture recognizer reports a location change. The collection view uses the new point to determine if the item needs to be repositioned and if the current layout needs to be updated. 
 For each position change, the collection view reports the change to the  [collectionView(_:targetIndexPathForMoveFromItemAt:toProposedIndexPath:)]  method of its delegate 
 
