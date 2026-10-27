import SwiftUI
import WidgetKit

/// Kuolki's extension: the Home Screen and Lock Screen widgets, and the Live Activity
/// (Dynamic Island and Lock Screen).
@main
struct LiminalWidgetsBundle: WidgetBundle {
    var body: some Widget {
        AskWidget()
        UsageWidget()
        RateWidget()
        ChatsWidget()
        LiminalLiveActivity()
    }
}
