import Foundation

/// What the Home Screen and Lock Screen widgets show. The app writes it to the shared App Group each time
/// something they show changes; the widgets only read it. Nothing private beyond chat titles goes in here.
struct WidgetData: Codable, Equatable, Sendable {
    struct ChatLine: Codable, Equatable, Identifiable, Sendable {
        var id: UUID
        var title: String
        var updated: Date
        /// The project's color (hex), if the chat is in one.
        var colorHex: UInt32? = nil
    }

    var name: String = ""
    var plan: String = "Mensual"
    var sessionPercent: Double = 0
    var weekPercent: Double = 0
    var sessionResetAt: Date? = nil
    var weekResetAt: Date? = nil
    var weekImages: Int = 0
    var rateEur: Double = 0
    var rateUsd: Double = 0
    var rateDate: Date? = nil
    var chats: [ChatLine] = []

    /// Shared by the app and its widgets (Signing & Capabilities › App Groups, in both targets).
    static let group = "group.app.liminal.Liminal"
    private static let key = "kuolki.widget"

    static func load() -> WidgetData? {
        guard let defaults = UserDefaults(suiteName: group), let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetData.self, from: data)
    }

    /// Saves it for the widgets. Returns false when there is no App Group (for example, a build signed without it).
    @discardableResult
    func save() -> Bool {
        guard let defaults = UserDefaults(suiteName: Self.group), let data = try? JSONEncoder().encode(self) else { return false }
        defaults.set(data, forKey: Self.key)
        return true
    }

    /// The same data as it will be at a later moment: the meters go back to 0 when their window starts over.
    func at(_ date: Date) -> WidgetData {
        var copy = self
        if let reset = sessionResetAt, date >= reset { copy.sessionPercent = 0; copy.sessionResetAt = nil }
        if let reset = weekResetAt, date >= reset { copy.weekPercent = 0; copy.sessionPercent = 0; copy.weekImages = 0; copy.weekResetAt = nil }
        return copy
    }

    /// What the widget gallery shows before the app has shared anything.
    static let sample: WidgetData = {
        let now = Date()
        return WidgetData(
            name: "Gabriel", plan: "Mensual", sessionPercent: 23, weekPercent: 41,
            sessionResetAt: now.addingTimeInterval(3 * 3600), weekResetAt: now.addingTimeInterval(4 * 86400),
            weekImages: 6, rateEur: 982.76, rateUsd: 877.90, rateDate: now,
            chats: [
                ChatLine(id: UUID(), title: "Menú de la panadería en PDF", updated: now.addingTimeInterval(-600)),
                ChatLine(id: UUID(), title: "Plan de estudio para el parcial", updated: now.addingTimeInterval(-7200), colorHex: 0x28C840),
                ChatLine(id: UUID(), title: "Ideas para el Instagram de la tienda", updated: now.addingTimeInterval(-86400)),
                ChatLine(id: UUID(), title: "Presupuesto de la mudanza", updated: now.addingTimeInterval(-2 * 86400)),
                ChatLine(id: UUID(), title: "Carta de renuncia", updated: now.addingTimeInterval(-3 * 86400)),
                ChatLine(id: UUID(), title: "Receta de arepas rellenas", updated: now.addingTimeInterval(-4 * 86400))
            ])
    }()
}

/// The widget kinds, to reload them by name.
enum WidgetKinds {
    static let ask = "KuolkiAsk"
    static let usage = "KuolkiUsage"
    static let rate = "KuolkiRate"
    static let chats = "KuolkiChats"
}

/// The links the widgets open. The app handles them in `AppStore.open(_:)`.
enum WidgetLink {
    static let ask = URL(string: "liminal://new")!
    static let voice = URL(string: "liminal://voice")!
    static let camera = URL(string: "liminal://camera")!
    static let image = URL(string: "liminal://image")!
    static let plan = URL(string: "liminal://plan")!
    static let rate = URL(string: "liminal://tasa")!
    static func chat(_ id: UUID) -> URL { URL(string: "liminal://chat/\(id.uuidString)")! }
}
