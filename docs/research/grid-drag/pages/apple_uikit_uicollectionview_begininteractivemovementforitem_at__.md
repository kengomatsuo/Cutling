https://developer.apple.com/documentation/UIKit/UICollectionView/beginInteractiveMovementForItem(at:) | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE beginInteractiveMovementForItem(at:) PLATFORMS [('iOS', '9.0'), ('iPadOS', '9.0'), ('Mac Catalyst', '13.1'), ('tvOS', '9.0'), ('visionOS', '1.0')]
Initiates the interactive movement of the item at the specified index path.
  
## Return Value
  [true]  if it is possible to move the item or  [false]  if the item is not allowed to move. 
  
## Discussion
 Call this method when you want to begin the interactive movement of an item from its current location to a new location within the same collection view. When using a gesture recognizer to track movements of the item, call this method from your handler method when the gesture recognition process begins. When interactions with the item end, you must call either the  [endInteractiveMovement()]  or  [cancelInteractiveMovement()]  method to inform the collection view of that fact. 
 When you call this method, the collection view consults its delegate to make sure the item can be moved. If the data source does not support the movement of the item, this method returns  [false] . 
 
