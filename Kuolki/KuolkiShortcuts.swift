import AppIntents

/// Registers Siri phrases and Action Button / Shortcuts actions on the main app target only.
struct KuolkiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartKuolkiVoiceIntent(),
            phrases: [
                "Hablar con \(.applicationName)",
                "Conversación en vivo en \(.applicationName)",
                "Abre voz en \(.applicationName)"
            ],
            shortTitle: "Hablar con Kuolki",
            systemImageName: "waveform"
        )
        AppShortcut(
            intent: NewKuolkiChatIntent(),
            phrases: [
                "Nuevo chat en \(.applicationName)",
                "Preguntar a \(.applicationName)"
            ],
            shortTitle: "Nuevo chat",
            systemImageName: "square.and.pencil"
        )
        AppShortcut(
            intent: CheckBCVRateIntent(),
            phrases: [
                "Tasa BCV en \(.applicationName)",
                "Convertir bolívares en \(.applicationName)"
            ],
            shortTitle: "Tasa BCV",
            systemImageName: "dollarsign.arrow.circlepath"
        )
    }
}
