import SwiftUI
import UserNotifications

/// A scheduled proactive automation powered by Lithium 1.1 + Google Calendar & Gmail.
struct ProactiveRoutine: Codable, Identifiable, Equatable, Sendable {
    enum Source: String, Codable, CaseIterable, Identifiable, Sendable {
        case both, calendar, gmail
        var id: String { rawValue }
        var name: String {
            switch self {
            case .both: return "Calendar y Gmail"
            case .calendar: return "Google Calendar"
            case .gmail: return "Gmail"
            }
        }
        var icon: String {
            switch self {
            case .both: return "sparkles.rectangle.stack"
            case .calendar: return "calendar.badge.clock"
            case .gmail: return "envelope.badge"
            }
        }
    }

    var id = UUID()
    var title: String
    var source: Source
    var hour: Int
    var minute: Int
    var enabled: Bool
    var prompt: String
    var lastRun: Date? = nil

    var timeLabel: String {
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "AM" : "PM"
        return String(format: "%d:%02d %@", h12, minute, suffix)
    }

    static var defaults: [ProactiveRoutine] {
        [
            ProactiveRoutine(
                title: "Resumen matutino del día",
                source: .both,
                hour: 7,
                minute: 30,
                enabled: false,
                prompt: "Revisa mi Google Calendar de hoy y mis correos importantes sin leer en Gmail. Dame un resumen ejecutivo con prioridades, reuniones del día y borradores sugeridos."
            ),
            ProactiveRoutine(
                title: "Detector de correos urgentes",
                source: .gmail,
                hour: 13,
                minute: 0,
                enabled: false,
                prompt: "Busca en mi Gmail correos urgentes de clientes, pagos o entregas recibidos hoy y prepara borradores de respuesta listos para enviar."
            ),
            ProactiveRoutine(
                title: "Preparar agenda de mañana",
                source: .calendar,
                hour: 20,
                minute: 0,
                enabled: false,
                prompt: "Revisa mis eventos de mañana en Google Calendar, detecta posibles choques de horario y prepárame una lista breve de lo que debo llevar listo."
            )
        ]
    }
}

/// Schedules local reminders for enabled proactive routines so iOS prompts or launches them on time.
enum RoutineScheduler {
    static func sync(_ routines: [ProactiveRoutine]) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let oldIDs = pending.map(\.identifier).filter { $0.hasPrefix("kuolki.routine.") }
        center.removePendingNotificationRequests(withIdentifiers: oldIDs)

        let active = routines.filter(\.enabled)
        guard !active.isEmpty else { return }
        await Notifier.requestIfNeeded()

        for routine in active {
            let content = UNMutableNotificationContent()
            content.title = routine.title
            content.body = "Toca para ver tu resumen proactivo de \(routine.source.name) con Lithium."
            content.sound = .default
            content.userInfo = ["routineID": routine.id.uuidString]

            var dc = DateComponents()
            dc.hour = routine.hour
            dc.minute = routine.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
            let req = UNNotificationRequest(identifier: "kuolki.routine.\(routine.id.uuidString)",
                                            content: content, trigger: trigger)
            try? await center.add(req)
        }
    }
}

// MARK: - Settings UI for Proactive Routines

struct ProactiveRoutinesSettings: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showNew = false
    @State private var title = ""
    @State private var source: ProactiveRoutine.Source = .both
    @State private var time = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var prompt = ""

    var body: some View {
        let routines = store.activeRoutines
        SettingsPage(title: "Rutinas proactivas") {
            Text("Lithium puede revisar tu Google Calendar y Gmail de forma proactiva a la hora que elijas para prepararte resúmenes diarios, alertas de reuniones y borradores de respuesta.")
                .font(.k(.subheadline))
                .foregroundStyle(Palette.ink3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 18)
                .padding(.top, 14)

            if !store.isConnected(.gmail) && !store.isConnected(.calendar) && store.serverReady {
                NoticeView(level: .warn, text: "Conecta Gmail o Google Calendar en Ajustes › Conectores para que las rutinas lean tus datos reales.")
                    .padding(.top, 14)
            }

            SettingsGroup(header: "Tus rutinas",
                          footer: "Cada ejecución cuenta dentro de tu uso normal de Kuolki. Nada se envía ni se borra sin tu confirmación.") {
                ForEach(Array(routines.enumerated()), id: \.element.id) { index, routine in
                    if index > 0 { SheetDivider(inset: 18) }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            ServiceIcon(symbol: routine.source.icon, tint: routine.enabled ? Palette.accent : Palette.ink2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(routine.title)
                                    .font(.k(.body).weight(.medium))
                                    .foregroundStyle(Palette.ink)
                                Text("\(routine.source.name) · Todos los días a las \(routine.timeLabel)")
                                    .font(.k(.caption))
                                    .foregroundStyle(Palette.ink3)
                            }
                            Spacer(minLength: 8)
                            Toggle("", isOn: Binding(
                                get: { routine.enabled },
                                set: { _ in store.toggleRoutine(routine.id) }
                            ))
                            .labelsHidden()
                            .tint(Palette.green)
                        }
                        HStack(spacing: 10) {
                            Button {
                                store.runRoutine(routine)
                                store.showSettings = false
                            } label: {
                                Label("Ejecutar ahora", systemImage: "play.fill")
                                    .font(.k(.caption).weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .frame(height: 30)
                                    .background(Palette.accent, in: Capsule())
                            }
                            .buttonStyle(PressScale())

                            if let last = routine.lastRun {
                                Text("Última vez: \(Fmt.relative(last))")
                                    .font(.k(.caption))
                                    .foregroundStyle(Palette.ink3)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                store.deleteRoutine(routine.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 14))
                                    .foregroundStyle(Palette.ink3)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }

            SettingsGroup(header: "Crear rutina") {
                ActionRow(icon: "plus.circle", title: "Nueva acción proactiva") {
                    showNew = true
                }
            }
        }
        .sheet(isPresented: $showNew) {
            NavigationStack {
                Form {
                    Section("Nombre") {
                        TextField("Ej. Revisar pagos y citas", text: $title)
                    }
                    Section("Conector y horario") {
                        Picker("Fuente", selection: $source) {
                            ForEach(ProactiveRoutine.Source.allCases) { item in
                                Text(item.name).tag(item)
                            }
                        }
                        DatePicker("Hora diaria", selection: $time, displayedComponents: .hourAndMinute)
                    }
                    Section("Qué debe hacer Lithium") {
                        TextField("Ej. Resume los correos de clientes y eventos de hoy...", text: $prompt, axis: .vertical)
                            .lineLimit(3...6)
                    }
                }
                .kuolkiList()
                .navigationTitle("Nueva rutina")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showNew = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Guardar") {
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
                            store.addRoutine(
                                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                                source: source,
                                hour: comps.hour ?? 8,
                                minute: comps.minute ?? 0,
                                prompt: prompt.trimmingCharacters(in: .whitespacesAndNewlines)
                            )
                            title = ""
                            prompt = ""
                            showNew = false
                        }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                  prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
