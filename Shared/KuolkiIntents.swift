import Foundation
import AppIntents

extension Notification.Name {
    static let kuolkiOpenURL = Notification.Name("KuolkiOpenURLNotification")
}

/// Bridges App Intents (Siri, Action Button, Control Center) into the running app,
/// queuing the URL if the app is launching cold.
@MainActor
enum KuolkiIntentBridge {
    private static var pendingURL: URL?

    static func route(_ url: URL) {
        pendingURL = url
        NotificationCenter.default.post(name: .kuolkiOpenURL, object: url)
    }

    static func consumePendingURL() -> URL? {
        defer { pendingURL = nil }
        return pendingURL
    }
}

struct StartKuolkiVoiceIntent: AppIntent {
    static let title: LocalizedStringResource = "Hablar con Kuolki"
    static let description = IntentDescription("Inicia una conversación en vivo por voz con Lithium.")
    static let openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        if let url = URL(string: "kuolki://voice") {
            await KuolkiIntentBridge.route(url)
        }
        return .result()
    }
}

struct NewKuolkiChatIntent: AppIntent {
    static let title: LocalizedStringResource = "Nuevo chat en Kuolki"
    static let description = IntentDescription("Abre un chat nuevo listo para escribir.")
    static let openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        if let url = URL(string: "kuolki://new") {
            await KuolkiIntentBridge.route(url)
        }
        return .result()
    }
}

struct CheckBCVRateIntent: AppIntent {
    static let title: LocalizedStringResource = "Convertir con tasa BCV"
    static let description = IntentDescription("Abre Kuolki listo para convertir montos con la tasa oficial del BCV.")
    static let openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        if let url = URL(string: "kuolki://tasa") {
            await KuolkiIntentBridge.route(url)
        }
        return .result()
    }
}
