https://developer.apple.com/documentation/UIKit/UICollectionViewDragDelegate | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE UICollectionViewDragDelegate PLATFORMS [('iOS', '11.0'), ('iPadOS', '11.0'), ('Mac Catalyst', '13.1'), ('visionOS', '1.0')]
The interface for initiating drags from a collection view.
  
## Overview
 Implement this protocol in the object that you use to initiate drags from your collection view. The only required method of this protocol is the  [collectionView(_:itemsForBeginning:at:)]  method, but you can implement other methods as needed to customize the drag behavior of your collection view. 
 Assign your custom delegate object to the  [dragDelegate]  property of your collection view. 
 
