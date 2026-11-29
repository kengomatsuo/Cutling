https://developer.apple.com/documentation/SwiftUI/View/reorderContainer(for:isEnabled:move:) | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE reorderContainer(for:isEnabled:move:) PLATFORMS [('iOS', '27.0'), ('iPadOS', '27.0'), ('Mac Catalyst', '27.0'), ('macOS', '27.0'), ('visionOS', '27.0'), ('watchOS', '27.0')]
Defines a container of reorderable views.
   
## Discussion
 Declare this modifier on your list, stack, grid, or custom layout to   define a reorderable container. Then, apply   [reorderable()]  to the content of your container   to make those views reorderable. 
 Use this overload if your container only has one collection within it.   If you have multiple collections of reorderable views, use   [reorderContainer(for:in:isEnabled:move:)]  instead and provide a   type for collection identifiers. 
 A person can lift a reorderable view within the container using a drag   gesture. As they lift the item, the system puts a placeholder view in   its place to indicate where the view can drop. As they move the item   through the container, the position of the placeholder updates to   reflect which view the person drags over. When they drop the view, the   system calls the  `move`  closure and provides the change. 
 The system provides the change as a different to the closure. The   difference contains the identifiers of items to move, in the order that   the person selected them. It also contains a destination value, which   indicates where to insert the item or items. 
 The following example shows a list of landmark views that a person can   move to reorder inside the  [VStack] : 
 
```
struct ContentView: View {
    @State private var landmarks: [Landmark] = []

    var body: some View {
        VStack {
            ForEach(landmarks) { landmark in
                LandmarkView(landmark)
            }
            .reorderable()
        }
        .reorderContainer(for: Landmark.self) { difference in
            apply(difference: difference)
        }
    }
}
```
 
