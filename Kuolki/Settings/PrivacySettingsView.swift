import SwiftUI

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
