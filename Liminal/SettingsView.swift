import SwiftUI
import StoreKit
import PhotosUI
import AuthenticationServices
import UIKit

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @Environment(\.dismiss) private var dismiss
    @State private var page: SettingsRoute? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    SheetCard {
                        HStack(spacing: 14) {
                            Avatar(name: displayName, size: 54)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(displayName)
                                        .font(.k(.headline))
                                        .foregroundStyle(Palette.ink)
                                    if auth.session?.isAdmin == true {
                                        RoleBadge()
                                    }
                                }
                                Text(auth.session?.email ?? "")
                                    .font(.k(.subheadline))
                                    .foregroundStyle(Palette.ink3)
                                    .lineLimit(1)
                                StatusChip(text: "Plan \(store.prefs.plan.name.lowercased()) activo", level: .good)
                                    .padding(.top, 4)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(18)
                    }

                    SheetCard {
                        SettingsNavRow(title: "General", icon: "gearshape") { GeneralSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Apariencia", icon: "circle.lefthalf.filled") { AppearanceSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Modelos y modos", icon: "cpu") { ModelSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Navegación", icon: "globe") { NavigationSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Voz e Isla Dinámica", icon: "waveform") { VoiceSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Memoria", icon: "brain") { MemorySettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Conectores", icon: "puzzlepiece.extension") { ConnectorsSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Privacidad", icon: "lock") { PrivacySettings() }
                    }

                    SheetCard {
                        SettingsNavRow(title: "Plan y pagos", icon: "creditcard", accent: true) { PlanSettings() }
                        SheetDivider()
                        SettingsNavRow(title: "Puntos de fundador", icon: "star", accent: true) { PointsSettings() }
                    }

                    SheetCard {
                        SettingsNavRow(title: "Cuenta", icon: "person.crop.circle") { AccountSettings() }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Palette.bg)
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    SheetClose { dismiss() }
                }
            }
            .navigationDestination(item: $page) { route in destination(route) }
            .onAppear { openRequestedPage() }
            .onChange(of: store.openSettingsPage) { _, _ in openRequestedPage() }
        }
    }

    private var displayName: String {
        store.prefs.name.isEmpty ? (auth.session?.name ?? "Tú") : store.prefs.name
    }

    /// From a link or a widget: straight to that page (for example «Plan y pagos» or «Conectores»).
    private func openRequestedPage() {
        guard let requested = store.openSettingsPage else { return }
        store.openSettingsPage = nil
        page = requested
    }

    @ViewBuilder
    private func destination(_ route: SettingsRoute) -> some View {
        switch route {
        case .general: GeneralSettings()
        case .apariencia: AppearanceSettings()
        case .modelos: ModelSettings()
        case .navegacion: NavigationSettings()
        case .voz: VoiceSettings()
        case .memoria: MemorySettings()
        case .conectores: ConnectorsSettings()
        case .privacidad: PrivacySettings()
        case .plan: PlanSettings()
        case .puntos: PointsSettings()
        case .cuenta: AccountSettings()
        }
    }
}

/// The pages of Ajustes, by the name used in links (liminal://ajustes/conectores).
enum SettingsRoute: String, Hashable, Identifiable, CaseIterable {
    case general, apariencia, modelos, navegacion, voz, memoria, conectores, privacidad, plan, puntos, cuenta
    var id: String { rawValue }
}

// MARK: - General

struct GeneralSettings: View {
    @Environment(AppStore.self) private var store
    private let customLimit = 600
    private let languages: [String] = ["es-419", "es-ES", "pt-BR", "en"]

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "General") {
            SettingsGroup(header: "Cómo te llamamos") {
                FieldRow {
                    TextField("Tu nombre", text: $store.prefs.name)
                        .textContentType(.givenName)
                        .submitLabel(.done)
                }
            }

            SettingsGroup(header: "Respuestas", footer: toneNote) {
                ChoiceRow(icon: "globe", title: "Idioma", options: languages, name: languageName, selection: $store.prefs.language)
                SheetDivider(inset: 18)
                PillSegments(options: Tone.allCases, name: \.name, selection: $store.prefs.tone, label: "Tono")
            }

            SettingsGroup(header: "Instrucciones personalizadas", footer: customFooter) {
                ZStack(alignment: .topLeading) {
                    if store.prefs.custom.isEmpty {
                        Text("Por ejemplo: tengo una tienda de ropa en Valencia. Respóndeme corto y con ejemplos.")
                            .font(.k(.body))
                            .foregroundStyle(Palette.ink3)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $store.prefs.custom)
                        .font(.k(.body))
                        .foregroundStyle(Palette.ink)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 140)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                }
            }
        }
        .onChange(of: store.prefs.custom) { _, newValue in
            if newValue.count > customLimit {
                store.prefs.custom = String(newValue.prefix(customLimit))
            }
        }
    }

    private var customFooter: String {
        "Kuolki las tiene en cuenta en todos tus chats. \(store.prefs.custom.count) de \(customLimit) caracteres."
    }

    private func languageName(_ code: String) -> String {
        switch code {
        case "es-419": return "Español (Latinoamérica)"
        case "es-ES": return "Español (España)"
        case "pt-BR": return "Português (Brasil)"
        default: return "English"
        }
    }

    private var toneNote: String {
        switch store.prefs.tone {
        case .cercano: return "Cercano: como un amigo que sabe del tema."
        case .profesional: return "Profesional: formal y ordenado, para trabajo y estudios."
        case .directo: return "Directo: respuestas cortas, sin rodeos."
        }
    }
}

// MARK: - Voice and Dynamic Island

struct VoiceSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Voz e Isla Dinámica") {
            SettingsGroup(header: "Velocidad de la voz",
                          footer: "Con el chat vacío, toca el botón de ondas y habla. Cuando haces una pausa, \(Brand.modelName) responde en voz alta; tócalo para interrumpirlo. Cada respuesta cuenta como un mensaje de tu plan: escuchar y hablar no gastan nada más.") {
                PillSegments(options: VoiceSpeed.allCases, name: \.name, selection: $store.voiceSpeed, label: "Velocidad")
            }

            SettingsGroup(header: "Isla Dinámica y pantalla bloqueada", footer: liveFooter) {
                ToggleRow(icon: "capsule", title: "Mostrar el avance de \(Brand.modelName)", isOn: $store.liveActivitiesOn)
            }

            SettingsGroup(header: "Con la app cerrada",
                          footer: "Con el servidor nuevo, \(Brand.modelName) sigue escribiendo aunque cierres la app, y te avisa cuando termina o cuando necesita tu permiso.") {
                ToggleRow(icon: "bell", title: "Avisarme cuando termine una respuesta",
                          isOn: Binding(get: { store.prefs.notify ?? true }, set: { on in
                              store.prefs.notify = on
                              if on { Task { await Notifier.requestIfNeeded() } }
                          }))
            }

            SettingsGroup(header: "Privacidad de tu voz") {
                NoteRow(icon: "lock.fill", text: "Si tu iPhone lo permite, tu voz se convierte en texto dentro del teléfono y el audio no sale de él: lo verás con un candado durante la conversación. Si no, se usa el dictado del iPhone. \(Brand.modelName) solo recibe el texto.")
            }
        }
    }

    private var liveFooter: String {
        var text = "Ves cuándo está lista una imagen o una respuesta larga, y pausas o terminas la conversación en vivo sin abrir la app. En iPhone con Isla Dinámica (14 Pro y más nuevos) aparece arriba; en los demás, en la pantalla bloqueada."
        if store.liveActivitiesOn && !LiveActivityController.shared.systemAllows {
            text += " Ahora están apagadas en Ajustes del iPhone › Kuolki › Actividades en vivo."
        }
        return text
    }
}

// MARK: - Appearance

struct AppearanceSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let prefs = store.prefs
        SettingsPage(title: "Apariencia") {
            SettingsGroup(header: "Tema") {
                HStack(spacing: 10) {
                    ForEach(ThemeChoice.allCases) { theme in
                        ThemeTile(theme: theme, selected: prefs.theme == theme) {
                            withAnimation(.easeInOut(duration: 0.2)) { store.prefs.theme = theme }
                        }
                    }
                }
                .padding(12)
            }

            SettingsGroup(header: "Letra") {
                ForEach(Array(FontFamily.allCases.enumerated()), id: \.element) { index, family in
                    if index > 0 { SheetDivider(inset: 18) }
                    Button {
                        choose(family)
                    } label: {
                        HStack(spacing: 14) {
                            Text("Aa")
                                .font(sample(family, size: 24))
                                .foregroundStyle(Palette.ink)
                                .frame(width: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(family.name)
                                    .font(sample(family, size: 17))
                                    .foregroundStyle(Palette.ink)
                                Text(family.detail)
                                    .font(.k(.subheadline))
                                    .foregroundStyle(Palette.ink3)
                            }
                            Spacer(minLength: 8)
                            if (prefs.fontFamily ?? .kuolki) == family {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(Palette.accent)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits((prefs.fontFamily ?? .kuolki) == family ? .isSelected : [])
                }
            }

            SettingsGroup(header: "Tamaño del texto") {
                PillSegments(options: FontScale.allCases, name: \.name, selection: $store.prefs.fontScale, label: "Tamaño")
            }

            SettingsGroup(header: "Vista previa", footer: "Así se ven tus chats con el tema, la letra y el tamaño que elegiste.") {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Spacer(minLength: 40)
                        Text("¿Me ayudas con un mensaje para mis clientes?")
                            .font(.k(.body))
                            .foregroundStyle(Palette.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Palette.bubble, in: UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 22,
                                                                                     bottomTrailingRadius: 8, topTrailingRadius: 22,
                                                                                     style: .continuous))
                    }
                    HStack(spacing: 6) {
                        LogoMark().fill(Palette.ink).frame(width: 15, height: 15)
                        Text(Brand.modelName)
                            .font(.k(.subheadline).weight(.semibold))
                            .foregroundStyle(Palette.ink)
                    }
                    Text("Claro. Cuéntame qué vendes y te propongo tres versiones: una corta para WhatsApp, una para Instagram y una más formal.")
                        .font(.k(.body))
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: prefs.fontScale)
    }

    /// Each typeface written in itself.
    private func sample(_ family: FontFamily, size: CGFloat) -> Font {
        switch family {
        case .kuolki: return .custom(KFont.text, size: size).weight(.semibold)
        case .sistema: return .system(size: size, weight: .semibold)
        case .clasica: return .system(size: size, weight: .semibold, design: .serif)
        }
    }

    /// The typeface changes before anything redraws, so the whole app switches at once.
    private func choose(_ family: FontFamily) {
        KFont.family = family
        KFont.applyToBars()
        store.prefs.fontFamily = family
    }
}

/// A small picture of the app in each theme: light, dark, or half and half for «Sistema».
struct ThemeTile: View {
    let theme: ThemeChoice
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    switch theme {
                    case .light: mock(dark: false)
                    case .dark: mock(dark: true)
                    case .system:
                        mock(dark: false)
                        mock(dark: true).mask { HalfMask() }
                    }
                }
                .frame(height: 92)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(selected ? Palette.accent : Palette.line, lineWidth: selected ? 2.5 : 1)
                }
                HStack(spacing: 5) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selected ? Palette.accent : Palette.ink3)
                    Text(theme.name)
                        .font(.k(.subheadline).weight(selected ? .semibold : .regular))
                        .foregroundStyle(Palette.ink)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tema \(theme.name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// A tiny chat: a bubble on the right, two lines of answer.
    private func mock(dark: Bool) -> some View {
        let bg = dark ? Color(red: 0, green: 0, blue: 0) : Color(red: 0.95, green: 0.95, blue: 0.97)
        let bubble = dark ? Color(red: 0.17, green: 0.17, blue: 0.18) : Color(red: 0.91, green: 0.91, blue: 0.93)
        let ink = dark ? Color(red: 0.96, green: 0.96, blue: 0.97) : Color(red: 0.11, green: 0.11, blue: 0.12)
        return ZStack(alignment: .topLeading) {
            bg
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Spacer()
                    Capsule().fill(bubble).frame(width: 42, height: 12)
                }
                Capsule().fill(ink.opacity(0.85)).frame(width: 56, height: 5)
                Capsule().fill(ink.opacity(0.45)).frame(width: 70, height: 5)
                Capsule().fill(ink.opacity(0.45)).frame(width: 44, height: 5)
                Spacer(minLength: 0)
                Capsule().fill(bubble).frame(height: 14)
            }
            .padding(10)
        }
    }
}

/// The right half, cut on a slant, for the «Sistema» tile.
struct HalfMask: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.62, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: rect.width * 0.38, y: rect.height))
        path.closeSubpath()
        return path
    }
}

// MARK: - Models and modes

struct ModelSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Modelos y modos") {
            SettingsGroup(header: "Modelo",
                          footer: store.prefs.tier == .adv
                            ? "Razona antes de responder. Usa tu ventana de 5 horas."
                            : "Responde al instante. Tiene su propio límite diario.") {
                PillSegments(options: Tier.allCases, name: \.name, selection: $store.prefs.tier, label: "Modelo")
            }

            if store.prefs.tier == .adv {
                SettingsGroup(header: "Esfuerzo", footer: store.prefs.effort.note) {
                    PillSegments(options: Effort.allCases, name: \.name, selection: $store.prefs.effort, label: "Esfuerzo")
                }
            }

            SettingsGroup(footer: "\(Brand.modelName) combina varios motores abiertos y elige el mejor para cada mensaje. Si uno se satura, pasa al siguiente sin que lo notes. Puede usar herramientas: buscar en internet, calcular exacto, recordar, crear imágenes y tus apps conectadas.") {
                ValueRow(icon: "cpu", title: "Modelo", value: Brand.modelName)
            }

            SettingsGroup(header: "Modos", footer: "Los modos ajustan el tono y el formato: ventas, estudio, empleo o el día a día.") {
                ChoiceRow(icon: store.prefs.defaultMode.icon, title: "Modo al empezar", options: ChatMode.allCases, name: \.name,
                        selection: $store.prefs.defaultMode)
                SheetDivider()
                ToggleRow(icon: "brain.head.profile", title: "Mostrar el razonamiento", isOn: $store.prefs.showThinking)
            }
        }
    }
}

// MARK: - Privacy

struct PrivacySettings: View {
    @Environment(AppStore.self) private var store
    @State private var confirmDeleteAll = false

    var body: some View {
        @Bindable var store = store
        let connected = ConnectorKind.allCases.filter { store.isConnected($0) }
        SettingsPage(title: "Privacidad") {
            SettingsGroup(header: "Historial", footer: "Los chats temporales no se guardan y desaparecen al salir de ellos.") {
                ToggleRow(icon: "clock.arrow.circlepath", title: "Guardar el historial de chats", isOn: $store.prefs.saveHistory)
                SheetDivider()
                ToggleRow(icon: "hourglass", title: "Empezar siempre en chat temporal", isOn: $store.prefs.tempDefault)
            }

            SettingsGroup(header: "Lo que \(Brand.modelName) sabe de ti") {
                NavValueRow(icon: "brain", title: "Memoria", value: store.prefs.memory ? "\(store.memories.count) \(store.memories.count == 1 ? "dato" : "datos")" : "Apagada") {
                    MemorySettings()
                }
                SheetDivider()
                NavValueRow(icon: "puzzlepiece.extension", title: "Conectores", value: connected.isEmpty ? "Ninguno" : "\(connected.count) \(connected.count == 1 ? "conectado" : "conectados")") {
                    ConnectorsSettings()
                }
            }

            SettingsGroup(header: "Dónde se procesan tus mensajes") {
                NoteRow(icon: "server.rack", text: "\(Brand.modelName) funciona en servidores de proveedores contratados por Kuolki. Las conexiones con tus apps quedan cifradas en el servidor y las quitas cuando quieras.")
            }

            SettingsGroup(header: "Tus datos") {
                ShareLink(item: store.exportText(), subject: Text("Mis datos de Kuolki")) {
                    HStack {
                        RowLabel(icon: "square.and.arrow.up", title: "Exportar mis datos")
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                SheetDivider()
                ActionRow(icon: "trash", title: "Borrar todos los chats", destructive: true) { confirmDeleteAll = true }
            }

            SettingsGroup(header: "Nuestro compromiso") {
                promise("Sin anuncios y sin vender tus datos.")
                SheetDivider()
                promise("No entrenamos modelos con tus chats.")
                SheetDivider()
                promise("\(Brand.modelName) lee tus apps solo cuando se lo pides, y no envía ni borra nada por su cuenta.")
                SheetDivider()
                promise("Pagas con Apple o en la web con Pago Móvil, USDT, USDC o tarjeta.")
            }
        }
        .confirmationDialog("¿Borrar todos tus chats?", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
            Button("Borrar todo", role: .destructive) { store.deleteAllChats() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se borran de este dispositivo y de tu cuenta. No se puede deshacer.")
        }
    }

    private func promise(_ text: String) -> some View {
        NoteRow(icon: "checkmark.circle.fill", iconTint: Palette.green, text: text)
    }
}

// MARK: - Plan and payments

struct PlanSettings: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @State private var showCheckout = false

    var body: some View {
        let usage = store.usage
        let plan = store.prefs.plan
        SettingsPage(title: "Plan y pagos") {
            // The plan you have now
            SettingsGroup {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: plan.isFree ? "bolt" : "sparkles")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(Palette.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Plan \(store.planLabel.lowercased())")
                            .font(.k(.headline))
                            .foregroundStyle(Palette.ink)
                        Text(plan.isFree ? "Modo rápido con un límite por sesión y por semana" : priceLine(plan, annual: store.isAnnual))
                            .font(.k(.subheadline))
                            .foregroundStyle(Palette.ink3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    StatusChip(text: "Activo", level: .good)
                }
                .padding(18)
                if !plan.isFree {
                    SheetDivider(inset: 18)
                    ValueRow(icon: "calendar", title: "Pagado hasta", value: Fmt.day(store.paidUntil))
                }
            }

            SettingsGroup(header: "Tu uso", footer: "Una sola medida para todo tu plan: el chat, las imágenes y Kuolki Dev comparten la sesión y la semana. Se mide en tokens (cada imagen cuenta como unos pocos); el modo rápido gasta varias veces menos porque no se pone a pensar, y sigue disponible aunque se acabe la sesión.") {
                VStack(alignment: .leading, spacing: 16) {
                    PercentMeter(title: "Sesión actual · 5 horas", percent: store.sessionPercent,
                                 detail: (usage.sessionUSD ?? 0) > 0 ? "Se recarga \(Fmt.relative(usage.sessionResetAt ?? Date()))" : "Empieza con tu primer mensaje")
                    PercentMeter(title: "Esta semana", percent: store.weekPercent,
                                 detail: "Se recarga \(Fmt.relative(usage.weekResetAt)) · \(Fmt.tokens(usage.weekTokens ?? 0)) tokens")
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                if let images = usage.weekImages, images > 0 {
                    SheetDivider(inset: 18)
                    ValueRow(icon: "photo", title: "Imágenes esta semana", value: "\(images)")
                }
            }

            SettingsGroup(header: "Cambiar o renovar", footer: "Precios con IVA incluido. Pagando el año te ahorras hasta 2 meses. \(plan.research).") {
                PillSegments(options: [false, true], name: { $0 ? "Anual" : "Mensual" },
                             selection: Binding(get: { store.prefs.annual ?? false }, set: { store.prefs.annual = $0 }),
                             label: "Cómo pagar")
                ForEach(PlanKind.allCases) { option in
                    SheetDivider(inset: 18)
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { store.prefs.plan = option }
                    } label: {
                        PlanChoiceRow(plan: option, annual: store.prefs.annual ?? false,
                                      admin: store.admin, selected: option == plan)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(option == plan ? Palette.sunk.opacity(0.6) : Color.clear)
                    }
                    .buttonStyle(.plain)
                }
            }

            if plan.needsStudentCheck {
                StudentSection()
            }
            if plan.isTeam {
                TeamSection()
            }

            if !plan.isFree {
                VStack(alignment: .leading, spacing: 8) {
                    BigButton(title: "Pagar \(Fmt.money(store.planPrice))", icon: "creditcard", enabled: store.canPay) {
                        showCheckout = true
                    }
                    Text(payNote(plan))
                        .font(.k(.footnote))
                        .foregroundStyle(Palette.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 18)
                }
                .padding(.top, 24)
            }

            SettingsGroup(header: "Historial de pagos") {
                if myPayments.isEmpty {
                    NoteRow(icon: "doc.text", text: "Todavía no hay pagos.")
                }
                ForEach(Array(myPayments.enumerated()), id: \.element.id) { index, payment in
                    if index > 0 { SheetDivider(inset: 18) }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(payment.amount)
                                .font(.k(.body))
                                .foregroundStyle(Palette.ink)
                            Text("\(Fmt.day(payment.date)) · \(payment.plan.name)\(payment.annual == true ? " anual" : "") · \(payment.method)")
                                .font(.k(.caption))
                                .foregroundStyle(Palette.ink3)
                        }
                        Spacer(minLength: 8)
                        StatusChip(text: payment.status.label, level: payment.status.level)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .sheet(isPresented: $showCheckout) {
            CheckoutSheet()
        }
    }

    private var myPayments: [Payment] {
        let email = auth.session?.email ?? ""
        return store.payments.filter { $0.email == email }.sorted { $0.date > $1.date }
    }

    private func priceLine(_ plan: PlanKind, annual: Bool) -> String {
        let total = plan.price(annual: annual, admin: store.admin)
        return annual && plan.hasAnnual ? "\(Fmt.money(total)) al año" : "\(Fmt.money(total)) \(plan.unit)"
    }

    private func payNote(_ plan: PlanKind) -> String {
        if !store.canPay { return "Primero verifica que estudias. Lo revisamos en menos de 48 horas." }
        if plan.isTeam { return "En la web, con Pago Móvil, transferencia, USDT, USDC o tarjeta. Un solo pago y factura a nombre de tu empresa." }
        return store.showsWebPay ? "Con tu cuenta de Apple, o en la web con Pago Móvil, USDT, USDC o tarjeta." : "Con tu cuenta de Apple."
    }
}

/// The big button of a page: «Pagar $12».
struct BigButton: View {
    let title: String
    var icon: String? = nil
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.k(.headline))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background {
                if enabled {
                    Capsule().fill(Palette.accentGradient)
                } else {
                    Capsule().fill(Palette.ink3)
                }
            }
        }
        .buttonStyle(PressScale())
        .disabled(!enabled)
    }
}

/// One plan to pick: name, price and what it is for.
struct PlanChoiceRow: View {
    let plan: PlanKind
    let annual: Bool
    let admin: AdminConfig
    let selected: Bool

    var body: some View {
        let yearly = annual && plan.hasAnnual
        let total = plan.price(annual: yearly, admin: admin)
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 21))
                .foregroundStyle(selected ? Palette.accent : Palette.ink3)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(plan.name)
                    .font(.k(.body).weight(.semibold))
                    .foregroundStyle(Palette.ink)
                Text(detail(yearly: yearly, total: total))
                    .font(.k(.caption))
                    .foregroundStyle(Palette.ink3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(yearly ? total / 12 : total))
                .font(.k(.title3).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func detail(yearly: Bool, total: Double) -> String {
        switch plan {
        case .gratis: return "Solo modo rápido"
        case .semanal: return annual ? "Solo se paga por semana" : "Por semana"
        case .estudiante: return yearly ? "Al mes · \(Fmt.money(total)) al año · con verificación" : "Al mes · con verificación"
        case .negocios: return yearly ? "Por persona al mes · \(Fmt.money(total)) al año" : "Por persona al mes · desde 2"
        default: return yearly ? "Al mes · \(Fmt.money(total)) al año" : "Al mes"
        }
    }
}

// MARK: - Students and teams

/// Proof of studying for the Estudiantes plan: where you study, a student email or a photo of the card.
struct StudentSection: View {
    @Environment(AppStore.self) private var store
    @State private var institution = ""
    @State private var email = ""
    @State private var photo: PhotosPickerItem?
    @State private var photoName = ""

    var body: some View {
        let check = store.prefs.student
        let canSend = check == nil || check?.status == .rechazado || (check?.status == .verificado && check?.isValid == false)
        SettingsGroup(header: "Verificación de estudiante",
                      footer: "Para estudiantes de universidad, institutos y bachillerato. Se renueva cada año. Si tienes entre 13 y 17 años, el pago lo hace o autoriza tu representante. El documento solo lo ve el equipo de Kuolki y se borra al terminar.") {
            HStack {
                RowLabel(icon: "graduationcap", title: "Estado")
                Spacer(minLength: 8)
                StatusChip(text: statusText(check), level: check?.isValid == true ? .good : check?.status == .rechazado ? .bad : .warn)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            if let note = check?.note, check?.status == .rechazado {
                SheetDivider(inset: 18)
                NoteRow(text: note)
            }
            if canSend {
                SheetDivider(inset: 18)
                FieldRow {
                    TextField("Universidad, instituto o liceo", text: $institution)
                        .textContentType(.organizationName)
                }
                SheetDivider(inset: 18)
                FieldRow {
                    TextField("Correo de estudiante (si tienes)", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                SheetDivider(inset: 18)
                PhotosPicker(selection: $photo, matching: .images) {
                    HStack {
                        RowLabel(icon: "person.text.rectangle", title: photoName.isEmpty ? "Foto del carnet o la constancia" : photoName)
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onChange(of: photo) { _, item in
                    photoName = item == nil ? "" : "Foto lista para enviar"
                }
                SheetDivider(inset: 18)
                ActionRow(icon: "paperplane", title: "Enviar para verificar") { send() }
            }
        }
    }

    private func statusText(_ check: StudentCheck?) -> String {
        guard let check else { return "Sin verificar" }
        switch check.status {
        case .revision: return "En revisión"
        case .verificado: return check.isValid ? "Verificado hasta el \(Fmt.day(check.until ?? Date()))" : "Vencido"
        case .rechazado: return "No se pudo verificar"
        }
    }

    private func send() {
        let place = institution.trimmingCharacters(in: .whitespaces)
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard place.count >= 2 else { store.show("Escribe dónde estudias."); return }
        let domain = mail.split(separator: "@").last.map(String.init) ?? ""
        let schoolMail = domain.hasSuffix(".edu") || domain.contains(".edu.")
        guard photo != nil || schoolMail else {
            store.show("Sube una foto de tu carnet o constancia, o usa un correo de tu universidad (.edu).")
            return
        }
        store.sendStudentCheck(institution: place, email: mail, proof: photo != nil ? "Foto del carnet" : "")
    }
}

/// The team for the Negocios plan: how many people, the company for the invoice, and invitations.
struct TeamSection: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @State private var invite = ""

    var body: some View {
        let team = store.prefs.team ?? Team()
        let unit = PlanKind.negocios.price(annual: store.isAnnual, admin: store.admin)
        SettingsGroup(header: "Tu equipo",
                      footer: "Desde 2 personas; cada una con 1,5 veces el uso del Mensual y su propia cuenta. Los proyectos que compartan los ve todo el equipo. Un solo pago, con factura a nombre de tu empresa.") {
            Stepper(value: Binding(get: { store.seats },
                                   set: { value in edit { $0.seats = max(2, max(value, $0.members.count + 1)) } }),
                    in: 2...500) {
                RowLabel(icon: "person.2", title: "\(store.seats) personas",
                         detail: "\(store.seats) × \(Fmt.money(unit)) = \(Fmt.money(unit * Double(store.seats))) \(store.isAnnual ? "al año" : "al mes")")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            SheetDivider(inset: 18)
            FieldRow {
                TextField("Empresa o negocio", text: Binding(get: { team.name }, set: { value in edit { $0.name = value } }))
                    .textContentType(.organizationName)
            }
            SheetDivider(inset: 18)
            FieldRow {
                TextField("RIF (J-12345678-9)", text: Binding(get: { team.rif }, set: { value in edit { $0.rif = value.uppercased() } }))
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            }
            SheetDivider(inset: 18)
            ValueRow(icon: "person.crop.circle", title: auth.session?.email ?? "Tú", value: "Administra")
            ForEach(team.members, id: \.self) { member in
                SheetDivider()
                HStack(spacing: 10) {
                    RowLabel(icon: "envelope", title: member, detail: "Invitación enviada")
                    Spacer(minLength: 8)
                    Button {
                        edit { $0.members.removeAll { $0 == member } }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Palette.ink3)
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Quitar a \(member)")
                }
                .padding(.leading, 18)
                .padding(.trailing, 8)
                .padding(.vertical, 6)
            }
            if team.members.count + 1 < store.seats {
                SheetDivider(inset: 18)
                HStack(spacing: 10) {
                    TextField("correo@tuempresa.com", text: $invite)
                        .font(.k(.body))
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    RowButton(title: "Invitar", prominent: invite.contains("@")) { sendInvite() }
                        .disabled(!invite.contains("@"))
                }
                .padding(.leading, 18)
                .padding(.trailing, 12)
                .padding(.vertical, 10)
            }
        }
    }

    private func edit(_ change: (inout Team) -> Void) {
        var team = store.prefs.team ?? Team()
        change(&team)
        store.prefs.team = team
    }

    private func sendInvite() {
        let email = invite.trimmingCharacters(in: .whitespaces).lowercased()
        let team = store.prefs.team ?? Team()
        guard email.contains("@"), email.contains(".") else { store.show("Escribe un correo válido."); return }
        guard !team.members.contains(email), email != auth.session?.email else { store.show("Esa persona ya está en el equipo."); return }
        edit { $0.members.append(email) }
        invite = ""
        store.show("Invitación enviada a \(email).")
    }
}

// MARK: - Founder points

struct PointsSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        SettingsPage(title: "Puntos de fundador") {
            SettingsGroup {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tus puntos")
                        .font(.k(.subheadline))
                        .foregroundStyle(Palette.ink3)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Palette.yellow)
                        Text(Fmt.int(store.points))
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                    Text("Ganas 300 puntos por cada mes activo y 250 por cada amigo que se suscriba con tu código. Los puntos no son dinero ni una inversión.")
                        .font(.k(.footnote))
                        .foregroundStyle(Palette.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }

            SettingsGroup(header: "Tu código para invitar") {
                HStack {
                    Text(store.referralCode)
                        .font(.body.monospaced())
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    RowButton(title: "Copiar") {
                        UIPasteboard.general.string = store.referralCode
                        store.show("Código copiado")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                SheetDivider(inset: 18)
                ShareLink(item: "Prueba Kuolki, una IA en español a precio justo. Usa mi código \(store.referralCode).") {
                    HStack {
                        RowLabel(icon: "square.and.arrow.up", title: "Compartir invitación")
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            SettingsGroup(header: "Historial") {
                ForEach(Array(store.pointsHistory.enumerated()), id: \.element.id) { index, entry in
                    if index > 0 { SheetDivider(inset: 18) }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.reason)
                                .font(.k(.body))
                                .foregroundStyle(Palette.ink)
                            Text(entry.month)
                                .font(.k(.caption))
                                .foregroundStyle(Palette.ink3)
                        }
                        Spacer()
                        Text("+\(Fmt.int(entry.points))")
                            .font(.k(.body))
                            .monospacedDigit()
                            .foregroundStyle(Palette.yellowText)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
            }
        }
    }
}

// MARK: - Account

struct AccountSettings: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @State private var confirmSignOut = false
    @State private var confirmReset = false

    var body: some View {
        SettingsPage(title: "Cuenta") {
            if let session = auth.session {
                SettingsGroup {
                    HStack(spacing: 14) {
                        Avatar(name: session.name.isEmpty ? session.email : session.name, size: 46)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(session.name.isEmpty ? "Tu cuenta" : session.name)
                                    .font(.k(.headline))
                                    .foregroundStyle(Palette.ink)
                                if session.isAdmin { RoleBadge() }
                            }
                            Text(session.email)
                                .font(.k(.subheadline))
                                .foregroundStyle(Palette.ink3)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(18)
                    SheetDivider(inset: 18)
                    ValueRow(icon: "person.badge.key", title: "Rol", value: session.isAdmin ? "Administra Kuolki" : "Usuario")
                    SheetDivider()
                    ValueRow(icon: "clock", title: "Sesión activa hasta", value: Fmt.dayTime(session.expires))
                }
            }

            DevicesGroup()

            SettingsGroup {
                ActionRow(icon: "rectangle.portrait.and.arrow.right", title: "Cerrar sesión", destructive: true) { confirmSignOut = true }
            }

            if auth.session?.isAdmin == true {
                SettingsGroup(footer: "Vuelve a cargar los chats, proyectos y usuarios de ejemplo. Borra lo que hayas creado.") {
                    ActionRow(icon: "arrow.counterclockwise", title: "Restablecer datos de ejemplo") { confirmReset = true }
                }
            }

            NoticeView(level: .warn, text: "Este inicio de sesión es de prueba y funciona solo en este dispositivo. Antes del lanzamiento, el acceso pasa a un servidor propio.")
                .padding(.top, 24)
        }
        .confirmationDialog("¿Cerrar sesión?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Cerrar sesión", role: .destructive) {
                store.stop()
                store.saveNow()
                Task {
                    await store.forgetDevice()
                    auth.signOut()
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
        .confirmationDialog("¿Restablecer los datos de ejemplo?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Restablecer", role: .destructive) { store.resetDemo() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("No se puede deshacer.")
        }
    }
}

// MARK: - Memory

struct MemorySettings: View {
    @Environment(AppStore.self) private var store
    @State private var newText = ""
    @State private var newCategory: MemoryCategory = .perfil
    @State private var editingID: UUID? = nil
    @State private var editText = ""
    @State private var showEdit = false
    @State private var confirmForget = false

    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Memoria") {
            SettingsGroup(footer: store.serverReady
                ? "\(Brand.modelName) guarda por sí solo lo importante que le cuentas (tu nombre, tu negocio, cómo te gusta que responda) y lo olvida si se lo pides. Te avisa debajo de la respuesta, con un botón para deshacer. Nunca guarda contraseñas ni datos de tarjetas."
                : "\(Brand.modelName) recuerda lo importante entre chats: tu nombre, tu negocio y cómo te gusta que responda. También puedes decirle «recuerda que…».") {
                ToggleRow(icon: "brain", title: "Usar memoria", isOn: $store.prefs.memory)
            }

            SettingsGroup(header: "Agregar un recuerdo") {
                FieldRow {
                    TextField("Por ejemplo: mi tienda se llama Cami", text: $newText, axis: .vertical)
                        .lineLimit(1...3)
                }
                SheetDivider(inset: 18)
                ChoiceRow(title: "Tipo", options: MemoryCategory.allCases, name: \.name, selection: $newCategory)
                SheetDivider(inset: 18)
                ActionRow(icon: "plus.circle", title: "Agregar") {
                    store.addMemory(newText, category: newCategory)
                    newText = ""
                }
                .disabled(newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }

            ForEach(MemoryCategory.allCases) { category in
                let items = store.memories.filter { $0.category == category }
                SettingsGroup(header: category.name) {
                    if items.isEmpty {
                        NoteRow(text: "Nada todavía.")
                    }
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, memory in
                        if index > 0 { SheetDivider(inset: 18) }
                        HStack(spacing: 8) {
                            Button {
                                editingID = memory.id
                                editText = memory.text
                                showEdit = true
                            } label: {
                                Text(memory.text)
                                    .font(.k(.body))
                                    .foregroundStyle(Palette.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Editar")
                            Button {
                                withAnimation { store.deleteMemory(memory.id) }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 15))
                                    .foregroundStyle(Palette.ink3)
                                    .frame(width: 36, height: 36)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Olvidar: \(memory.text)")
                        }
                        .padding(.leading, 18)
                        .padding(.trailing, 8)
                        .padding(.vertical, 8)
                    }
                }
            }

            SettingsGroup(footer: "Toca un recuerdo para editarlo.") {
                ActionRow(icon: "trash", title: "Olvidar todo", destructive: true) { confirmForget = true }
                    .disabled(store.memories.isEmpty)
                    .opacity(store.memories.isEmpty ? 0.45 : 1)
            }
        }
        .alert("Editar recuerdo", isPresented: $showEdit) {
            TextField("Recuerdo", text: $editText)
            Button("Cancelar", role: .cancel) {}
            Button("Guardar") {
                if let editingID { store.updateMemory(editingID, text: editText) }
            }
        }
        .confirmationDialog("¿Olvidar todo?", isPresented: $confirmForget, titleVisibility: .visible) {
            Button("Olvidar todo", role: .destructive) { store.forgetAll() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("\(Brand.modelName) borra todos sus recuerdos sobre ti. Tus chats no se tocan.")
        }
    }
}

// MARK: - Connectors

struct ConnectorsSettings: View {
    @Environment(AppStore.self) private var store
    @Environment(\.webAuthenticationSession) private var webAuth
    @State private var name = ""
    @State private var url = ""
    @State private var token = ""
    @State private var busy: ConnectorKind? = nil
    @State private var testing: UUID? = nil
    @State private var leaving: ConnectorKind? = nil

    var body: some View {
        let live = store.serverReady
        let status = store.connectorStatus
        SettingsPage(title: "Conectores") {
            Text(intro(live: live))
                .font(.k(.subheadline))
                .foregroundStyle(Palette.ink3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 18)
                .padding(.top, 14)

            if live, let status, status.off {
                NoticeView(level: .warn, text: "Los conectores no están activados en tu servidor. Quien administra Kuolki tiene que agregar las claves de Google y Notion (la guía está en LEEME-VPS).")
                    .padding(.top, 16)
            } else if live, let problem = status?.problem {
                NoticeView(level: .warn, text: problem)
                    .padding(.top, 16)
            }

            SettingsGroup(header: "Tus apps") {
                ForEach(Array(ConnectorKind.allCases.enumerated()), id: \.element) { index, kind in
                    if index > 0 { SheetDivider(inset: 70) }
                    row(kind, live: live, status: status)
                }
            }

            if live {
                SettingsGroup(footer: "Crear eventos y dejar borradores de correo sin pedirte permiso cada vez. Nada se envía solo: los correos quedan como borrador.") {
                    ToggleRow(icon: "checkmark.shield", title: "Hacer cambios sin preguntar",
                              isOn: Binding(get: { store.prefs.allowWrites ?? false }, set: { store.prefs.allowWrites = $0 ? true : nil }))
                }
            }

            SettingsGroup(header: "Tus propios conectores (MCP)",
                          footer: "MCP es el estándar abierto para conectar la IA con cualquier sistema: tu inventario, tu tienda, tu CRM. Pega la dirección de un servidor MCP remoto (https). La clave se guarda en el llavero de este iPhone.") {
                ForEach(store.customConnectors) { connector in
                    customRow(connector, live: live)
                    SheetDivider(inset: 18)
                }
                FieldRow {
                    TextField("Nombre, por ejemplo: Mi inventario", text: $name)
                }
                SheetDivider(inset: 18)
                FieldRow {
                    TextField("https://tu-servidor.com/mcp", text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                SheetDivider(inset: 18)
                FieldRow {
                    SecureField("Clave de acceso (opcional)", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                SheetDivider(inset: 18)
                ActionRow(icon: "plus.circle", title: "Agregar servidor") {
                    if let problem = store.addCustomConnector(name: name, url: url, token: token) {
                        store.show(problem)
                    } else {
                        name = ""
                        url = ""
                        token = ""
                    }
                }
            }
        }
        .task {
            guard store.serverReady else { return }
            await store.refreshServer()
            await store.refreshConnectors()
        }
        .refreshable { await store.refreshConnectors() }
        .confirmationDialog("¿Desconectar \(leaving?.name ?? "")?", isPresented: Binding(get: { leaving != nil }, set: { if !$0 { leaving = nil } }),
                            titleVisibility: .visible) {
            Button("Desconectar", role: .destructive) {
                if let kind = leaving { Task { await store.disconnect(kind) } }
                leaving = nil
            }
            Button("Cancelar", role: .cancel) { leaving = nil }
        } message: {
            Text("\(Brand.modelName) deja de verlo y Kuolki borra el acceso guardado. Puedes volver a conectarlo cuando quieras.")
        }
    }

    private func intro(live: Bool) -> String {
        live ? "\(Brand.modelName) usa estas apps solo cuando se lo pides. Leer es automático; crear un evento o dejar un borrador te pide permiso. El acceso queda cifrado en el servidor y lo quitas cuando quieras."
             : "Demostración: con el servidor de \(Brand.modelName) conectado, al tocar Conectar se abre la autorización de cada servicio y \(Brand.modelName) puede buscar, leer y preparar cosas ahí por ti."
    }

    @ViewBuilder
    private func row(_ kind: ConnectorKind, live: Bool, status: ConnectorStatus?) -> some View {
        let connected = live && store.isConnected(kind)
        let account = kind.serverID.flatMap { store.prefs.connected?[$0]?.account } ?? ""
        let paused = connected && store.isPaused(kind)
        HStack(spacing: 12) {
            ServiceIcon(symbol: kind.icon, tint: connected && !paused ? Palette.ink : Palette.ink2)
            VStack(alignment: .leading, spacing: 2) {
                Text(paused ? "\(kind.name) · en pausa" : kind.name)
                    .font(.k(.body))
                    .foregroundStyle(Palette.ink)
                Text(connected ? (account.isEmpty ? "Conectado" : "Conectado como \(account)") : kind.note)
                    .font(.k(.caption))
                    .foregroundStyle(Palette.ink3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            trailing(kind, live: live, connected: connected, paused: paused, status: status)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private func trailing(_ kind: ConnectorKind, live: Bool, connected: Bool, paused: Bool, status: ConnectorStatus?) -> some View {
        if kind.serverID == nil {
            StatusChip(text: "Próximamente", level: .neutral)
        } else if !live {
            RowButton(title: store.connectors.contains(kind) ? "Desconectar" : "Conectar") { store.toggleConnector(kind) }
        } else if connected {
            HStack(spacing: 4) {
                Toggle("Usar \(kind.name)", isOn: Binding(get: { !paused }, set: { _ in store.togglePause(kind) }))
                    .labelsHidden()
                    .tint(Palette.green)
                Menu {
                    Button(role: .destructive) { leaving = kind } label: { Label("Desconectar", systemImage: "xmark.circle") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.ink2)
                        .frame(width: 32, height: 34)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Opciones de \(kind.name)")
            }
        } else if status == nil {
            ProgressView().controlSize(.small)
        } else if status?.off == true || status?.available[kind.serverID ?? ""] != true {
            StatusChip(text: "Sin activar", level: .neutral)
        } else {
            RowButton(title: "Conectar", prominent: true, busy: busy == kind) { connect(kind) }
        }
    }

    @ViewBuilder
    private func customRow(_ connector: CustomConnector, live: Bool) -> some View {
        HStack(spacing: 12) {
            ServiceIcon(symbol: "puzzlepiece.extension", tint: connector.off == true ? Palette.ink3 : Palette.ink)
            VStack(alignment: .leading, spacing: 2) {
                Text(connector.hasToken == true ? "\(connector.name) · con clave" : connector.name)
                    .font(.k(.body))
                    .foregroundStyle(Palette.ink)
                Text(detail(connector))
                    .font(.k(.caption))
                    .foregroundStyle(connector.problem == nil ? Palette.ink3 : Palette.redText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("Usar \(connector.name)", isOn: Binding(get: { connector.off != true }, set: { _ in store.toggleCustomConnector(connector.id) }))
                .labelsHidden()
                .tint(Palette.green)
            Menu {
                if live {
                    Button {
                        testing = connector.id
                        Task {
                            await store.testCustomConnector(connector.id)
                            testing = nil
                        }
                    } label: { Label("Probar", systemImage: "bolt.horizontal") }
                }
                Button(role: .destructive) { store.removeCustomConnector(connector.id) } label: { Label("Quitar", systemImage: "trash") }
            } label: {
                Group {
                    if testing == connector.id {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .frame(width: 32, height: 34)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Opciones de \(connector.name)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func detail(_ connector: CustomConnector) -> String {
        if let problem = connector.problem { return problem }
        if let tools = connector.tools {
            let names = tools.prefix(4).joined(separator: ", ") + (tools.count > 4 ? "…" : "")
            return "\(tools.count) \(tools.count == 1 ? "herramienta" : "herramientas")" + (names.isEmpty ? "" : ": " + names)
        }
        return connector.url
    }

    /// Opens Google's or Notion's page in a secure window; it comes back to Kuolki by itself.
    private func connect(_ kind: ConnectorKind) {
        busy = kind
        Task {
            defer { busy = nil }
            do {
                let url = try await store.connectURL(kind)
                let callback = try await webAuth.authenticate(using: url, callbackURLScheme: "liminal")
                await store.finishConnect(callback)
            } catch let failure as LithiumClient.Failure {
                store.show(failure.message)
            } catch {
                // closed the window: nothing changed
                await store.refreshConnectors()
            }
        }
    }
}

// MARK: - Choose how to pay

/// Pay the chosen plan with Apple (App Store subscription) or on the web
/// (Pago Móvil, USDT, USDC or card), which opens in Safari with this account.
struct CheckoutSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.purchase) private var purchase

    var body: some View {
        let plan = store.prefs.plan
        let annual = store.isAnnual
        NavigationStack {
            SettingsPage(title: "Elige cómo pagar") {
                SettingsGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Plan \(store.planLabel.lowercased())")
                            .font(.k(.headline))
                            .foregroundStyle(Palette.ink)
                        Text(Fmt.money(store.planPrice))
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                        Text("\(annual ? "al año" : plan.unit) · IVA incluido")
                            .font(.k(.subheadline))
                            .foregroundStyle(Palette.ink3)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }

                if plan.productID(annual: annual) != nil {
                    SettingsGroup(footer: "Se cobra a tu cuenta de Apple y se renueva sola. La cancelas cuando quieras en Ajustes del iPhone › tu nombre › Suscripciones.") {
                        Button {
                            Task { await payWithApple(plan, annual: annual) }
                        } label: {
                            HStack(spacing: 10) {
                                RowLabel(icon: "apple.logo", title: "Pagar con Apple", detail: "Suscripción de la App Store")
                                Spacer(minLength: 8)
                                if purchases.busy {
                                    ProgressView()
                                } else if let price = purchases.displayPrice(plan, annual: annual) {
                                    Text(price)
                                        .font(.k(.body).weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(Palette.ink)
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(purchases.busy)
                    }
                }

                if store.showsWebPay || plan.productID(annual: annual) == nil {
                    SettingsGroup(footer: "Se abre Kuolki en Safari con tu cuenta y este plan. Pago Móvil en bolívares a la tasa oficial del euro del BCV. Tu plan se activa cuando confirmamos el pago.") {
                        Button {
                            if let url = store.webPayURL(plan: plan, annual: annual) {
                                openURL(url)
                                dismiss()
                            } else {
                                store.show("Falta la dirección de la app web en Administración.")
                            }
                        } label: {
                            HStack(spacing: 10) {
                                RowLabel(icon: "safari", title: "Pagar en la web", detail: "Pago Móvil, USDT, USDC o tarjeta")
                                Spacer(minLength: 8)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.ink3)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                SettingsGroup {
                    ActionRow(icon: "arrow.clockwise", title: "Restaurar compras de Apple") {
                        Task { await purchases.restore() }
                    }
                    .disabled(purchases.busy)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    SheetClose { dismiss() }
                }
            }
            .task { await purchases.load() }
            .onChange(of: purchases.message) { _, text in
                if let text {
                    store.show(text)
                    purchases.message = nil
                }
            }
        }
    }

    private func payWithApple(_ plan: PlanKind, annual: Bool) async {
        if await purchases.buy(plan, annual: annual, account: store.appAccountToken, using: purchase) {
            store.show("Listo: tu plan \(store.planLabel.lowercased()) quedó activo.")
            dismiss()
        }
    }
}
