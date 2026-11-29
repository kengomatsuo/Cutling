https://developer.apple.com/documentation/widgetkit/widgetfamily | fetched 2026-11-29 with curl (JSON behind the doc page)
TITLE WidgetFamily PLATFORMS [('iOS', '14.0'), ('iPadOS', '14.0'), ('Mac Catalyst', '14.0'), ('macOS', '11.0'), ('visionOS', '26.0'), ('watchOS', '9.0')]
Values that define the widget’s size and shape.
 
## Overview
 Widgets can support one or more sizes, giving users the flexibility to   configure their widgets however they like. Each widget size provides a   different amount of space for detail, so consider which sizes work best for   the type of information the widget displays. For more information about   designing widgets, see   []    or  [] . 
 The sizes of widgets may vary across devices. Your widget content   should be flexible and avoid using fixed values. 
  You specify the sizes your widget supports using the  [supportedFamilies(_:)]   property modifier when defining your widget’s configuration. 
 
```
struct GameStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "com.mygame.game-status",
            provider: GameStatusProvider(),
            placeholder: GameStatusPlaceholderView()
        ) { entry in
            GameStatusView(entry.gameStatus)
        }
        .configurationDisplayName("Game Status")
        .description("Shows an overview of your game status")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
```
 When WidgetKit needs to load a widget’s timeline, it calls the   [TimelineProvider]  class’s   [getTimeline(in:completion:)]  method. The system   passes a  [TimelineProviderContext]  instance to the method’s   `context`  parameter. Use the context’s   [family]  property to determine the   widget’s size and shape. For example, the   [systemSmall]  family represents a small, square   widget on the Home Screen or Today View in iOS or iPadOS, while, in watchOS   the [accessoryCorner]  family appears as   a widget-based complication in the corner of a watch face. 
 Use the  [WidgetFamily]  value to return the appropriate content   given the widget’s size. For example,   a  [systemSmall]  widget may focus on showing only   the most critical data, such as a single image or a simple gauge, while   a  [systemLarge]  widget can contain additional   details, more-complex graphs, and even small blocks of text. 
 
