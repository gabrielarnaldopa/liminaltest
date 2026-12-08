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
                        SettingsNavRow(title: "Rutinas proactivas", icon: "calendar.badge.clock") { ProactiveRoutinesSettings() }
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
        case .rutinas: ProactiveRoutinesSettings()
        case .privacidad: PrivacySettings()
        case .plan: PlanSettings()
        case .puntos: PointsSettings()
        case .cuenta: AccountSettings()
        }
    }
}

/// The pages of Ajustes, by the name used in links (kuolki://ajustes/conectores).
enum SettingsRoute: String, Hashable, Identifiable, CaseIterable {
    case general, apariencia, modelos, navegacion, voz, memoria, conectores, rutinas, privacidad, plan, puntos, cuenta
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
