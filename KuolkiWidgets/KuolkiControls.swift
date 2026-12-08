import SwiftUI
import WidgetKit
import AppIntents

@available(iOS 18.0, *)
struct KuolkiVoiceControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.kuolki.control.voice") {
            ControlWidgetButton(action: StartKuolkiVoiceIntent()) {
                Label("Hablar con Kuolki", systemImage: "waveform")
            }
        }
        .displayName("Hablar con Kuolki")
        .description("Inicia una conversación de voz al instante desde el Centro de Control.")
    }
}

@available(iOS 18.0, *)
struct KuolkiNewChatControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.kuolki.control.newchat") {
            ControlWidgetButton(action: NewKuolkiChatIntent()) {
                Label("Nuevo chat", systemImage: "square.and.pencil")
            }
        }
        .displayName("Nuevo chat en Kuolki")
        .description("Abre un chat nuevo en Kuolki desde el Centro de Control.")
    }
}
