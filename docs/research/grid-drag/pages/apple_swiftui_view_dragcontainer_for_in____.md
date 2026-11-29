https://developer.apple.com/documentation/SwiftUI/View/dragContainer(for:in:_:) | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE dragContainer(for:in:_:) PLATFORMS [('iOS', '27.0'), ('iPadOS', '27.0'), ('Mac Catalyst', '27.0'), ('macOS', '26.0'), ('visionOS', '27.0')]
A container with draggable views where the drag payload is based   on multiple identifiers of dragged items.
  
## Return Value
 A view that can be activated as the source of a drag and   drop operation, beginning with user gesture input. 
   
## Discussion
 Provide the selected identifiers list to SwiftUI using   `dragContainerSelection(_:containerNamespace)`  modifier.   In a case when there’s no selection information available,   SwiftUI passes the dragged item identifier to the  `payload`  closure. 
 In an example below, an app presents a view with  `Fruit`  values.   When a user starts drag, SwiftUI uses the selection to put together   the list of item identifiers to drag. 
 
```
var fruits: [Fruit]
@State private var selection: [Fruit.ID]

var body: some View {
    VStack {
        ForEach(fruits) { fruit in
            FruitView(fruit)
                .draggable(containerItemID: fruit.id)
        }
    }
    .dragContainer(for: Fruit.self) { ids in
       fruits(with: ids)
    }
    .dragContainerSelection(selection)
}

func fruits(with ids: [UUID]) -> [Fruit] { ... }

struct Fruit: Transferable, Identifiable { ... }
```
 To enable multi-item drag, apply this modifier to a container   view and mark each draggable child with  [draggable(_:)]   or  [draggable(containerItemID:containerNamespace:)] . 
 
