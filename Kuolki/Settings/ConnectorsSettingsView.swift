import SwiftUI
import AuthenticationServices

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
                let callback = try await webAuth.authenticate(using: url, callbackURLScheme: "kuolki")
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
