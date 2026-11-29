https://developer.apple.com/documentation/swiftui/view/sensoryfeedback(_:trigger:) | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE sensoryFeedback(_:trigger:) PLATFORMS [('iOS', '17.0'), ('iPadOS', '17.0'), ('Mac Catalyst', '17.0'), ('macOS', '14.0'), ('tvOS', '17.0'), ('visionOS', '26.0'), ('watchOS', '10.0')]
Plays the specified  `feedback`  when the provided  `trigger`  value   changes.
  
## Discussion
 For example, you could play feedback when a state value changes: 
 
```
struct MyView: View {
    @State private var showAccessory = false

    var body: some View {
        ContentView()
            .sensoryFeedback(.selection, trigger: showAccessory)
            .onLongPressGesture {
                showAccessory.toggle()
            }

        if showAccessory {
            AccessoryView()
        }
    }
}
```
 
