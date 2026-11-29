https://developer.apple.com/documentation/uikit/uicollectionviewdropdelegate | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE UICollectionViewDropDelegate PLATFORMS [('iOS', '11.0'), ('iPadOS', '11.0'), ('Mac Catalyst', '13.1'), ('visionOS', '1.0')]
The interface for handling drops in a collection view.
  
## Overview
 Implement this protocol in the object that you use to incorporate dropped data into your collection view. The only required method of this protocol is the  [collectionView(_:performDropWith:)]  method, but you can implement other methods as needed to customize the drop behavior of your collection view. 
 Assign your custom delegate object to the  [dropDelegate]  property of your collection view. 
 
