import SwiftUI
import UIKit

// MARK: - Photos for the server

/// A lighter copy of each photo, kept only while it waits to be sent (never saved in the chats).
enum VisionCache {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var storage: [UUID: String] = [:]
    static func get(_ id: UUID) -> String? { lock.lock(); defer { lock.unlock() }; return storage[id] }
    static func set(_ id: UUID, _ value: String?) { lock.lock(); storage[id] = value; lock.unlock() }

    /// At most 1,600 pixels on the longest side, as JPEG: enough to read a receipt, light on 3G.
    static func store(_ image: UIImage, for id: UUID) {
        let longest = max(image.size.width, image.size.height)
        let ratio = longest > 1600 ? 1600 / longest : 1
        let size = CGSize(width: max(1, image.size.width * ratio), height: max(1, image.size.height * ratio))
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard let data = resized.jpegData(compressionQuality: 0.8) else { return }
        set(id, "data:image/jpeg;base64," + data.base64EncodedString())
    }
}

// MARK: - Created images

/// Created images live as files in the app, not inside the saved chats (they would make saving slow).
enum ImageFiles {
    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Imagenes", isDirectory: true)
    }

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    /// Saves the image and returns its file name, or nil if it could not be written.
    static func save(_ data: Data, id: UUID) -> String? {
        let name = "kuolki-\(id.uuidString.prefix(8).lowercased()).jpg"
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url(name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    static func image(_ name: String?) -> UIImage? {
        guard let name else { return nil }
        return UIImage(contentsOfFile: url(name).path)
    }

    static func remove(_ names: [String]) {
        for name in names { try? FileManager.default.removeItem(at: url(name)) }
    }

    static func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }
}

// MARK: - Usage, measured in tokens

/// Tokens of one answer, as the server reports them (photos are counted apart).
struct TokenUsage: Equatable, Sendable {
    var input = 0
    var cached = 0
    var output = 0
    var visionInput = 0
    var visionOutput = 0
}

/// One measure for the whole plan, like on the web: answers fill the 5-hour session and the week,
/// priced at each engine's real rates: Fast = DeepSeek V4.1 Flash (half price off-peak),
/// Advanced = MiniMax M4 ($0.80 in / $3.10 out / $0.05 cached, flat rate).
enum UsagePrice {
    struct Rates { let hit: Double; let miss: Double; let out: Double }
    static let advanced = Rates(hit: 0.05, miss: 0.80, out: 3.10)    // MiniMax M4 (USD per 1M tokens)
    static let fast = Rates(hit: 0.006, miss: 0.30, out: 1.20)       // DeepSeek V4.1 Flash (peak; 0.5x off-peak)
    static let sessionLimit = 0.30                                   // USD of compute per 5 hours, Semanal and Mensual
    static let weekLimit = 1.80                                      // USD of compute per week, Semanal and Mensual

    static func isOffPeak(_ date: Date) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let hour = calendar.component(.hour, from: date)
        let weekday = calendar.component(.weekday, from: date)   // 1 = Sunday
        let weekdayPeak = (2...6).contains(weekday) && ((1..<4).contains(hour) || (6..<10).contains(hour))
        return !weekdayPeak
    }

    static func cost(_ usage: TokenUsage, tier: Tier, at date: Date = Date()) -> Double {
        let rates = tier == .adv ? advanced : fast
        let hit = Double(min(usage.cached, usage.input))
        let miss = Double(usage.input) - hit
        let text = (miss * rates.miss + hit * rates.hit + Double(usage.output) * rates.out) / 1_000_000
        let photos = (Double(usage.visionInput) * 0.2 + Double(usage.visionOutput) * 1.6) / 1_000_000
        // Off-peak 50% discount applies only to DeepSeek V4.1 Flash (.fast), not MiniMax M4 (.adv).
        let multiplier = (tier == .fast && isOffPeak(date)) ? 0.5 : 1.0
        return text * multiplier + photos
    }
}

extension AppStore {
    /// Brings the token meters up to date: a new session every 5 hours, a new week every 7 days.
    func checkTokenUsage() {
        let now = Date()
        if self.usage.sessionResetAt == nil || now > (self.usage.sessionResetAt ?? now) {
            self.usage.sessionUSD = 0
            self.usage.sessionResetAt = now.addingTimeInterval(5 * 3600)
        }
        if self.usage.weekUSD == nil || now > self.usage.weekResetAt {
            if now > self.usage.weekResetAt { self.usage.weekResetAt = now.addingTimeInterval(7 * 86400) }
            self.usage.weekUSD = 0
            self.usage.weekTokens = 0
            self.usage.weekImages = 0
            self.usage.weekImagesUSD = 0
        }
    }

    /// This plan's limits: the Mensual ones times the plan's factor.
    var sessionLimit: Double { UsagePrice.sessionLimit * self.prefs.plan.sessionFactor }
    var weekLimit: Double { UsagePrice.weekLimit * self.prefs.plan.weekFactor }
    var sessionPercent: Double { checkTokenUsage(); return min(100, (self.usage.sessionUSD ?? 0) / sessionLimit * 100) }
    var weekPercent: Double { checkTokenUsage(); return min(100, (self.usage.weekUSD ?? 0) / weekLimit * 100) }

    /// Why a new message can't go out right now, or nil. Fast keeps working when a session runs out.
    func usageBlock(tier: Tier) -> String? {
        if self.prefs.plan.isFree && tier == .adv {
            return "El modo Avanzado está en los planes de pago. Sigue con el modo rápido o cambia tu plan en Ajustes › Plan y pagos."
        }
        if weekPercent >= 100 { return "Llegaste al límite de esta semana. Se recarga \(Fmt.relative(self.usage.weekResetAt))." }
        if tier == .adv && sessionPercent >= 100 {
            return "Llegaste al límite de esta sesión. Se recarga \(Fmt.relative(self.usage.sessionResetAt ?? Date())); mientras tanto sigue con el modo rápido."
        }
        return nil
    }

    func addUsage(_ usage: TokenUsage, tier: Tier) {
        checkTokenUsage()
        if (self.usage.sessionUSD ?? 0) == 0 { self.usage.sessionResetAt = Date().addingTimeInterval(5 * 3600) }
        let cost = UsagePrice.cost(usage, tier: tier)
        self.usage.sessionUSD = (self.usage.sessionUSD ?? 0) + cost
        self.usage.weekUSD = (self.usage.weekUSD ?? 0) + cost
        self.usage.weekTokens = (self.usage.weekTokens ?? 0) + usage.input + usage.output
    }

    /// A created image, counted like the tokens of an answer (same session and week).
    func addImageUsage(_ cost: Double) {
        checkTokenUsage()
        if (self.usage.sessionUSD ?? 0) == 0 { self.usage.sessionResetAt = Date().addingTimeInterval(5 * 3600) }
        let cost = max(0, cost)
        self.usage.sessionUSD = (self.usage.sessionUSD ?? 0) + cost
        self.usage.weekUSD = (self.usage.weekUSD ?? 0) + cost
        self.usage.weekImages = (self.usage.weekImages ?? 0) + 1
        self.usage.weekImagesUSD = (self.usage.weekImagesUSD ?? 0) + cost
    }

    /// Without a server (demonstration), tokens are estimated from the text: about 4 characters per token.
    func countDemoUsage(characters: Int, tier: Tier) {
        guard LithiumClient(admin: self.admin) == nil else { return }
        addUsage(TokenUsage(input: (4000 + characters * 3) / 4, cached: 600, output: 450), tier: tier)
    }
}

/// A usage meter as a percentage.
struct PercentMeter: View {
    let title: String
    let percent: Double
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.k(.subheadline).weight(.medium))
                Spacer()
                Text(percent > 0 && percent < 1 ? "<1% usado" : "\(Int(percent))% usado")
                    .font(.k(.subheadline)).foregroundStyle(Palette.ink2)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.sunk)
                    // Nothing at 0 %, then at least a short bar so a little use still shows.
                    if percent > 0 {
                        Capsule().fill(percent >= 90 ? Palette.red : percent >= 70 ? Palette.yellow : Palette.green)
                            .frame(width: min(geo.size.width, max(6, geo.size.width * percent / 100)))
                    }
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
            Text(detail).font(.k(.caption)).foregroundStyle(Palette.ink3)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Charts and calculators inside an answer

/// Draws a ```grafico or ```calculadora block with the same page the web app uses.
struct WidgetBlockView: View {
    let lang: String
    let code: String

    var isCalculator: Bool { lang.lowercased().hasPrefix("calc") }

    var html: String {
        let spec: [String: String] = ["kind": isCalculator ? "calc" : "chart", "code": code]
        let data = (try? JSONSerialization.data(withJSONObject: spec)) ?? Data("{}".utf8)
        let json = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "</", with: "<\\/")
        return WidgetPage.template.replacingOccurrences(of: "__SPEC__", with: json)
    }

    /// The web view can't size itself inside a list, so the height comes from what the block holds.
    var height: CGFloat {
        guard let data = code.data(using: .utf8), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return 120 }
        if isCalculator {
            let fields = (json["campos"] as? [Any])?.count ?? 1
            let results = (json["resultados"] as? [Any])?.count ?? 1
            return 96 + CGFloat((fields + 1) / 2) * 66 + CGFloat(results) * 30
        }
        let kind = (json["tipo"] as? String ?? "").lowercased()
        if ["torta", "pie", "dona", "donut", "pastel"].contains(kind) {
            let parts = min(6, (json["etiquetas"] as? [Any])?.count ?? 3)
            return 330 + CGFloat(parts) * 24
        }
        let series = (json["series"] as? [Any])?.count ?? 1
        return 300 + (series > 1 ? 24 : 0)
    }

    var body: some View {
        WebView(content: .html(html))
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Kuolki Dev on the iPhone

/// Kuolki Dev runs as the web app does (projects, editor, preview, the agent), opened here with this
/// account and this server, so nothing has to be typed again.
struct DevWebSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var address = ""

    var target: URL? {
        guard let base = store.admin.webAppURL, var parts = URLComponents(string: base), parts.scheme?.hasPrefix("http") == true else { return nil }
        parts.queryItems = [URLQueryItem(name: "dev", value: "1")]
        var handoff: [String: Any] = ["email": store.accountEmail ?? "", "name": store.prefs.name]
        if let url = store.admin.serverURL, let key = store.admin.serverKey { handoff["api"] = ["url": url, "key": key] }
        if let data = try? JSONSerialization.data(withJSONObject: handoff) {
            parts.fragment = "lm=" + data.base64EncodedString()
        }
        return parts.url
    }

    var body: some View {
        NavigationStack {
            Group {
                if let target {
                    WebView(content: .url(target), cleanupHash: true)
                        .ignoresSafeArea()
                } else {
                    Form {
                        Section {
                            Text("Kuolki Dev usa la app web que publicaste en GitHub Pages. Pega su dirección una vez y se abre aquí con tu cuenta y tu servidor.")
                                .foregroundStyle(Palette.ink2)
                            TextField("https://tuusuario.github.io/kuolki/", text: $address)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.URL)
                                .autocorrectionDisabled()
                            Button("Guardar y abrir") {
                                let clean = address.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard clean.hasPrefix("http") else { store.show("Escribe la dirección completa, con https://"); return }
                                store.admin.webAppURL = clean
                                store.scheduleSave()
                            }
                        } header: {
                            Text("Dirección de la app web")
                        }
                    }
                }
            }
            .navigationTitle("Kuolki Dev")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
                if store.admin.webAppURL != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cambiar dirección") { store.admin.webAppURL = nil }
                    }
                }
            }
        }
    }
}

extension Fmt {
    /// 764800 → «764,8 K»; 1250000 → «1,3 M».
    static func tokens(_ n: Int) -> String {
        let value = Double(n)
        func short(_ v: Double) -> String { String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",").replacingOccurrences(of: ",0", with: "") }
        if value >= 1_000_000 { return short(value / 1_000_000) + " M" }
        if value >= 1_000 { return short(value / 1_000) + " K" }
        return String(n)
    }
}
