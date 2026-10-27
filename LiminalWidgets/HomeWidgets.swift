import SwiftUI
import WidgetKit

// MARK: - Timeline

struct KuolkiEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
    /// False until the app has shared something (first launch, or a build without the App Group).
    let hasData: Bool
}

/// One provider for every Kuolki widget: it reads what the app shared and adds an entry for the moments
/// the session and the week start over, so the meters drop to 0 on time without opening the app.
struct KuolkiProvider: TimelineProvider {
    func placeholder(in context: Context) -> KuolkiEntry {
        KuolkiEntry(date: Date(), data: .sample, hasData: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (KuolkiEntry) -> Void) {
        let stored = WidgetData.load()
        let show = context.isPreview ? (stored ?? .sample) : (stored ?? WidgetData())
        completion(KuolkiEntry(date: Date(), data: show, hasData: stored != nil || context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KuolkiEntry>) -> Void) {
        let now = Date()
        let stored = WidgetData.load()
        let data = stored ?? WidgetData()
        var entries = [KuolkiEntry(date: now, data: data.at(now), hasData: stored != nil)]
        let moments = [data.sessionResetAt, data.weekResetAt].compactMap { $0 }.filter { $0 > now }.sorted()
        for moment in moments {
            entries.append(KuolkiEntry(date: moment, data: data.at(moment), hasData: stored != nil))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 3600))))
    }
}

// MARK: - The widgets

/// Ask Lithium: opens a new chat ready to type. The medium one adds talking, a photo and creating an image.
struct AskWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKinds.ask, provider: KuolkiProvider()) { entry in
            AskWidgetView(entry: entry)
        }
        .configurationDisplayName("Pregúntale a Lithium")
        .description("Abre un chat nuevo, habla con Lithium, manda una foto o crea una imagen.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

/// Your usage: the 5-hour session and the week, as on the plan page.
struct UsageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKinds.usage, provider: KuolkiProvider()) { entry in
            UsageWidgetView(entry: entry)
        }
        .configurationDisplayName("Tu uso")
        .description("Cuánto llevas de la sesión de 5 horas y de la semana, y cuándo se recargan.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

/// The official BCV rate the app uses for Pago Móvil and conversions.
struct RateWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKinds.rate, provider: KuolkiProvider()) { entry in
            RateWidgetView(entry: entry)
        }
        .configurationDisplayName("Tasa BCV")
        .description("La tasa oficial del euro y del dólar. Tócala para convertir un monto.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryInline])
    }
}

/// Your latest chats, one tap away.
struct ChatsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKinds.chats, provider: KuolkiProvider()) { entry in
            ChatsWidgetView(entry: entry)
        }
        .configurationDisplayName("Chats recientes")
        .description("Vuelve a tus últimos chats o empieza uno nuevo.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - Look

enum WidgetLook {
    static let accent = Color(red: 1, green: 0.176, blue: 0.333)
    static let flame = LinearGradient(colors: [Color(red: 1, green: 0.54, blue: 0.36), Color(red: 1, green: 0.176, blue: 0.333),
                                               Color(red: 0.85, green: 0.15, blue: 0.56)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Bricolage Grotesque, like the app (bundled with the widgets; the system font if it is missing).
    static func font(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        switch weight {
        case .regular: return .custom("BricolageGrotesque-Regular", size: size)
        case .semibold: return .custom("BricolageGrotesque-SemiBold", size: size)
        case .display: return .custom("BricolageGrotesqueDisplay-Bold", size: size)
        }
    }
    enum Weight { case regular, semibold, display }

    static func bs(_ value: Double) -> String {
        let format = NumberFormatter()
        format.locale = Locale(identifier: "es_VE")
        format.numberStyle = .decimal
        format.minimumFractionDigits = 2
        format.maximumFractionDigits = 2
        return format.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    static func time(_ date: Date) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "es_VE")
        format.dateFormat = Calendar.current.isDateInToday(date) ? "h:mm a" : "EEE h:mm a"
        return format.string(from: date).replacingOccurrences(of: "AM", with: "a. m.").replacingOccurrences(of: "PM", with: "p. m.")
    }

    static func day(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Hoy" }
        if Calendar.current.isDateInYesterday(date) { return "Ayer" }
        let format = DateFormatter()
        format.locale = Locale(identifier: "es_VE")
        format.dateFormat = "d MMM"
        return format.string(from: date)
    }

    static func ago(_ date: Date, from now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        if minutes < 1 { return "ahora" }
        if minutes < 60 { return "\(minutes) min" }
        if minutes < 24 * 60 { return "\(minutes / 60) h" }
        if Calendar.current.isDateInYesterday(date) { return "ayer" }
        return day(date)
    }
}

/// The widget's background: white or near black, with the flame's glow in one corner, like the app's aura.
struct WidgetSurface: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            dark ? Color(red: 0.055, green: 0.05, blue: 0.065) : Color.white
            RadialGradient(colors: [WidgetLook.accent.opacity(dark ? 0.34 : 0.14), WidgetLook.accent.opacity(0)],
                           center: .bottomTrailing, startRadius: 0, endRadius: 190)
            RadialGradient(colors: [Color(red: 0.55, green: 0.31, blue: 1).opacity(dark ? 0.2 : 0.07), Color.clear],
                           center: .topLeading, startRadius: 0, endRadius: 170)
        }
    }
}

/// The round send button in the flame gradient.
struct FlameDot: View {
    var size: CGFloat = 30
    var icon = "arrow.up"

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.44, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(WidgetLook.flame, in: Circle())
            .widgetAccentable()
    }
}

/// A pretend composer: tapping it opens a new chat with the keyboard up.
struct ComposerPill: View {
    var text = "Pregúntale a Lithium"
    var height: CGFloat = 38

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(WidgetLook.font(13))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            FlameDot(size: height - 8)
        }
        .padding(.leading, 13)
        .padding(.trailing, 4)
        .frame(height: height)
        .background(Color.primary.opacity(0.07), in: Capsule())
    }
}

/// Session (or week) as a ring in the flame gradient.
struct UsageRing: View {
    let percent: Double
    var size: CGFloat = 70
    var line: CGFloat = 8
    var caption = "sesión"

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.1), lineWidth: line)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, percent / 100)))
                .stroke(WidgetLook.flame, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(percent > 0 ? 1 : 0)
                .widgetAccentable()
            VStack(spacing: -1) {
                Text(percentText(percent))
                    .font(WidgetLook.font(size * 0.27, .display))
                    .minimumScaleFactor(0.7)
                Text(caption)
                    .font(WidgetLook.font(size * 0.14))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

func percentText(_ value: Double) -> String {
    value > 0 && value < 1 ? "<1%" : "\(Int(value.rounded(.down)))%"
}

/// A thin bar for the week.
struct UsageBar: View {
    let percent: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.1))
                if percent > 0 {
                    Capsule()
                        .fill(WidgetLook.flame)
                        .frame(width: max(5, geo.size.width * min(1, percent / 100)))
                        .widgetAccentable()
                }
            }
        }
        .frame(height: 5)
    }
}

// MARK: - Ask

struct AskWidgetView: View {
    let entry: KuolkiEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(for: .widget) { WidgetSurface() }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                LogoMark().fill(Color.primary).frame(width: 24, height: 24)
            }
            .widgetURL(WidgetLink.ask)
            .accessibilityLabel("Pregúntale a Lithium")
        case .accessoryRectangular:
            HStack(spacing: 8) {
                LogoMark().fill(Color.primary).frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Kuolki").font(.headline)
                    Text("Pregúntale a Lithium").font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .widgetURL(WidgetLink.ask)
        case .systemMedium:
            medium
        default:
            small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            LogoMark().fill(Color.primary).frame(width: 22, height: 22)
            Spacer(minLength: 6)
            Text(greeting)
                .font(WidgetLook.font(12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("Pregúntale\na Lithium")
                .font(WidgetLook.font(19, .semibold))
                .minimumScaleFactor(0.8)
                .padding(.bottom, 8)
            ComposerPill(text: "Escribe…", height: 34)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetLink.ask)
    }

    private var medium: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                LogoMark().fill(Color.primary).frame(width: 20, height: 20)
                Text(greeting)
                    .font(WidgetLook.font(15, .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("Lithium 1.1")
                    .font(WidgetLook.font(11))
                    .foregroundStyle(.secondary)
            }
            Link(destination: WidgetLink.ask) {
                ComposerPill()
            }
            HStack(spacing: 8) {
                action("Hablar", icon: "waveform", url: WidgetLink.voice)
                action("Foto", icon: "camera", url: WidgetLink.camera)
                action("Imagen", icon: "photo.badge.plus", url: WidgetLink.image)
            }
        }
    }

    private func action(_ title: String, icon: String, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(WidgetLook.accent)
                    .widgetAccentable()
                Text(title)
                    .font(WidgetLook.font(12, .semibold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: entry.date)
        let part = hour < 12 ? "Buenos días" : hour < 19 ? "Buenas tardes" : "Buenas noches"
        let first = entry.data.name.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? part : "\(part), \(first)"
    }
}

// MARK: - Usage

struct UsageWidgetView: View {
    let entry: KuolkiEntry
    @Environment(\.widgetFamily) private var family

    private var data: WidgetData { entry.data }

    var body: some View {
        content
            .widgetURL(WidgetLink.plan)
            .containerBackground(for: .widget) { WidgetSurface() }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: min(1, data.sessionPercent / 100)) {
                LogoMark().fill(Color.primary).frame(width: 10, height: 10)
            } currentValueLabel: {
                Text("\(Int(data.sessionPercent.rounded(.down)))")
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityLabel("Sesión al \(Int(data.sessionPercent)) por ciento")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    LogoMark().fill(Color.primary).frame(width: 11, height: 11)
                    Text("Tu uso").font(.headline)
                }
                lockRow("Sesión", data.sessionPercent)
                lockRow("Semana", data.weekPercent)
            }
        case .systemMedium:
            medium
        default:
            small
        }
    }

    private func lockRow(_ title: String, _ percent: Double) -> some View {
        HStack(spacing: 6) {
            Text(title).font(.caption).frame(width: 50, alignment: .leading)
            UsageBar(percent: percent)
            Text(percentText(percent)).font(.caption).monospacedDigit()
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("Tu uso").font(WidgetLook.font(14, .semibold))
            Spacer(minLength: 4)
            Text(data.plan)
                .font(WidgetLook.font(10, .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Spacer(minLength: 4)
            HStack(spacing: 12) {
                UsageRing(percent: data.sessionPercent, size: 66, line: 7)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Semana").font(WidgetLook.font(11)).foregroundStyle(.secondary)
                    Text(percentText(data.weekPercent)).font(WidgetLook.font(18, .display))
                    UsageBar(percent: data.weekPercent).frame(width: 44)
                }
            }
            Spacer(minLength: 4)
            Text(resetLine)
                .font(WidgetLook.font(10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        HStack(spacing: 16) {
            UsageRing(percent: data.sessionPercent, size: 92, line: 9, caption: "sesión")
            UsageRing(percent: data.weekPercent, size: 92, line: 9, caption: "semana")
            VStack(alignment: .leading, spacing: 5) {
                header
                Text(resetLine)
                    .font(WidgetLook.font(11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if data.weekImages > 0 {
                    Label("\(data.weekImages) \(data.weekImages == 1 ? "imagen" : "imágenes") esta semana", systemImage: "photo")
                        .font(WidgetLook.font(11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Text("El chat, las imágenes y Kuolki Dev usan la misma medida.")
                    .font(WidgetLook.font(10))
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
            }
        }
    }

    private var resetLine: String {
        if !entry.hasData { return "Abre Kuolki para ver tu uso" }
        if let reset = data.sessionResetAt, data.sessionPercent > 0 { return "Sesión nueva a las \(WidgetLook.time(reset))" }
        if let reset = data.weekResetAt { return "La semana se recarga el \(WidgetLook.day(reset).lowercased())" }
        return "Todo disponible"
    }
}

// MARK: - BCV rate

struct RateWidgetView: View {
    let entry: KuolkiEntry
    @Environment(\.widgetFamily) private var family

    private var data: WidgetData { entry.data }
    private var known: Bool { data.rateEur > 0 }

    var body: some View {
        content
            .widgetURL(WidgetLink.rate)
            .containerBackground(for: .widget) { WidgetSurface() }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            Text(known ? "€ \(WidgetLook.bs(data.rateEur)) · $ \(WidgetLook.bs(data.rateUsd))" : "Tasa BCV: abre Kuolki")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text("Tasa BCV").font(.headline)
                if known {
                    Text("€ \(WidgetLook.bs(data.rateEur)) Bs").font(.caption).monospacedDigit()
                    Text("$ \(WidgetLook.bs(data.rateUsd)) Bs").font(.caption).monospacedDigit()
                } else {
                    Text("Abre Kuolki para verla").font(.caption)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text("Tasa BCV").font(WidgetLook.font(14, .semibold))
                Spacer(minLength: 4)
                if let date = data.rateDate, known {
                    Text(WidgetLook.day(date))
                        .font(WidgetLook.font(10, .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            if known {
                line("€", data.rateEur, big: true)
                line("$", data.rateUsd, big: false)
                    .padding(.top, 4)
                Spacer(minLength: 4)
                Text("Bolívares · toca para convertir")
                    .font(WidgetLook.font(10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                Text("Abre Kuolki para ver la tasa del día.")
                    .font(WidgetLook.font(13))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func line(_ symbol: String, _ value: Double, big: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(symbol)
                .font(WidgetLook.font(big ? 15 : 12, .semibold))
                .foregroundStyle(big ? AnyShapeStyle(WidgetLook.flame) : AnyShapeStyle(.secondary))
                .widgetAccentable()
            Text(WidgetLook.bs(value))
                .font(WidgetLook.font(big ? 27 : 16, .display))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
    }
}

// MARK: - Recent chats

struct ChatsWidgetView: View {
    let entry: KuolkiEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                LogoMark().fill(Color.primary).frame(width: 18, height: 18)
                Text("Recientes").font(WidgetLook.font(15, .semibold))
                Spacer(minLength: 4)
                Link(destination: WidgetLink.ask) {
                    FlameDot(size: 28, icon: "plus")
                }
                .accessibilityLabel("Nuevo chat")
            }
            .padding(.bottom, 6)
            let chats = Array(entry.data.chats.prefix(family == .systemLarge ? 6 : 3))
            if chats.isEmpty {
                Spacer(minLength: 0)
                Text("Tus chats aparecen aquí. Toca + para empezar uno.")
                    .font(WidgetLook.font(13))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            } else {
                ForEach(chats) { chat in
                    Link(destination: WidgetLink.chat(chat.id)) {
                        row(chat)
                    }
                }
                Spacer(minLength: 0)
            }
            if family == .systemLarge {
                Link(destination: WidgetLink.ask) {
                    ComposerPill()
                }
            }
        }
        .containerBackground(for: .widget) { WidgetSurface() }
    }

    private func row(_ chat: WidgetData.ChatLine) -> some View {
        HStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "bubble.left")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                if let hex = chat.colorHex {
                    Circle()
                        .fill(Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255))
                        .frame(width: 6, height: 6)
                        .offset(x: 2, y: 1)
                }
            }
            .frame(width: 18)
            Text(chat.title)
                .font(WidgetLook.font(13))
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(WidgetLook.ago(chat.updated, from: entry.date))
                .font(WidgetLook.font(11))
                .foregroundStyle(.secondary)
        }
        .frame(height: family == .systemLarge ? 38 : 30)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 0.5).padding(.leading, 28)
        }
    }
}
