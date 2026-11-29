https://developer.apple.com/documentation/SwiftUI/Drag-and-drop | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE Drag and drop PLATFORMS []
Enable people to move or duplicate items by dragging them from one location to another.

## Overview
 Drag and drop offers people a convenient way to move content from one part of your app to another, from one app to another, or to reorder content using an intuitive dragging gesture. Support this feature in your app by adding view modifiers to potential source and destination views within your app’s interface. 
  
 In your modifiers, provide or accept types that conform to the  [Transferable]  protocol, or that conform to  [NSItemProviderReading]  and/or  [NSItemProviderWriting] . In Swift, prefer using transferable items. 
 For design guidance, see  [drag-and-drop]  in the Human Interface Guidelines. 
 
