import SwiftUI
import WidgetKit

/// Kuolki's extension: the Home Screen and Lock Screen widgets, Control Center controls (iOS 18+),
/// and the Live Activity (Dynamic Island and Lock Screen).
@main
struct KuolkiWidgetsBundle: WidgetBundle {
    var body: some Widget {
        AskWidget()
        UsageWidget()
        RateWidget()
        ChatsWidget()
        KuolkiLiveActivity()
        if #available(iOS 18.0, *) {
            KuolkiVoiceControl()
            KuolkiNewChatControl()
        }
    }
}
