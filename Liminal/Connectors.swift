import Foundation

/// What the server said about the connectors the last time it was asked.
struct ConnectorStatus: Equatable {
    /// Services this server has turned on (gdrive, gmail, gcal, notion).
    var available: [String: Bool] = [:]
    /// Why it could not say (no connectors on this server, no internet…).
    var problem: String? = nil
    /// The server has no connectors at all (CONNECT_KEY missing).
    var off = false
    var checked = Date()
}

// MARK: - Connectors and what the server's tools leave behind

extension AppStore {
    /// The connected services Lithium may use in this answer (paused ones stay out).
    func connectorsForModel() -> LithiumClient.Request.Conn? {
        guard serverReady else { return nil }
        let paused = Set(self.prefs.pausedConnectors ?? [])
        let on = ConnectorKind.allCases.compactMap(\.serverID).filter { self.prefs.connected?[$0] != nil && !paused.contains($0) }
        return on.isEmpty ? nil : .init(key: Keychain.connectorKey(), on: on)
    }

    /// The person's own MCP servers that are on, each with its key when it has one.
    func mcpForModel() -> [LithiumClient.Request.MCP] {
        self.customConnectors
            .filter { $0.off != true && $0.url.lowercased().hasPrefix("https://") }
            .prefix(5)
            .map { connector in
                .init(name: connector.name, url: connector.url,
                      token: connector.hasToken == true ? Keychain.loadSecret(account: "mcp-" + connector.id.uuidString) : nil)
            }
    }

    func isConnected(_ kind: ConnectorKind) -> Bool {
        guard let id = kind.serverID else { return false }
        return self.prefs.connected?[id] != nil
    }

    func isPaused(_ kind: ConnectorKind) -> Bool {
        guard let id = kind.serverID else { return false }
        return (self.prefs.pausedConnectors ?? []).contains(id)
    }

    /// Asks the server which services are connected with this iPhone's key.
    func refreshConnectors() async {
        guard let client = LithiumClient(admin: self.admin) else { return }
        do {
            let reply = try await client.connect("status", body: ["key": Keychain.connectorKey()])
            var connected: [String: ConnectedAccount] = [:]
            for (id, info) in reply.connected ?? [:] where ConnectorKind.from(serverID: id) != nil {
                connected[id] = ConnectedAccount(account: String((info.account ?? "").prefix(120)),
                                                 since: info.at.map { Date(timeIntervalSince1970: $0 / 1000) } ?? Date())
            }
            self.prefs.connected = connected
            self.connectorStatus = ConnectorStatus(available: reply.available ?? [:])
        } catch let failure as LithiumClient.Failure {
            self.connectorStatus = ConnectorStatus(problem: failure.message, off: failure.status == 404)
        } catch {
            self.connectorStatus = ConnectorStatus(problem: "No pude revisar tus conexiones. Revisa tu internet.")
        }
    }

    /// Google's or Notion's page to say yes. It comes back to liminal://conectado.
    func connectURL(_ kind: ConnectorKind) async throws -> URL {
        guard let id = kind.serverID, let client = LithiumClient(admin: self.admin) else {
            throw LithiumClient.Failure(message: "Conecta el servidor de \(Brand.modelName) en Administración.")
        }
        let reply = try await client.connect("start", body: ["key": Keychain.connectorKey(), "provider": id, "back": "liminal://conectado"])
        guard let text = reply.url, let url = URL(string: text) else {
            throw LithiumClient.Failure(message: "El servidor no devolvió la dirección para conectar.")
        }
        return url
    }

    /// Back from Google or Notion: liminal://conectado?proveedor=gdrive&ok=1 (or &error=…).
    func finishConnect(_ callback: URL) async {
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let id = items.first { $0.name == "proveedor" }?.value ?? ""
        let ok = items.first { $0.name == "ok" }?.value == "1"
        let name = ConnectorKind.from(serverID: id)?.name ?? "El servicio"
        if ok {
            var paused = self.prefs.pausedConnectors ?? []
            paused.removeAll { $0 == id }
            self.prefs.pausedConnectors = paused
        }
        await refreshConnectors()
        show(ok ? "Listo: conectaste \(name). Pídele a \(Brand.modelName) lo que necesites de ahí." : "No se conectó \(name). Puedes intentarlo otra vez.")
    }

    /// Removes the access saved on the server (and at Google).
    func disconnect(_ kind: ConnectorKind) async {
        guard let id = kind.serverID, let client = LithiumClient(admin: self.admin) else { return }
        do {
            _ = try await client.connect("disconnect", body: ["key": Keychain.connectorKey(), "provider": id])
            var connected = self.prefs.connected ?? [:]
            connected[id] = nil
            self.prefs.connected = connected
            show("Desconectaste \(kind.name)")
        } catch {
            show((error as? LithiumClient.Failure)?.message ?? "No se pudo desconectar. Revisa tu internet.")
        }
    }

    /// Pauses a connected service (Lithium does not use it) or turns it back on.
    func togglePause(_ kind: ConnectorKind) {
        guard let id = kind.serverID else { return }
        var paused = self.prefs.pausedConnectors ?? []
        if paused.contains(id) {
            paused.removeAll { $0 == id }
            show("\(Brand.modelName) vuelve a usar \(kind.name)")
        } else {
            paused.append(id)
            show("\(kind.name) en pausa: \(Brand.modelName) no lo usará")
        }
        self.prefs.pausedConnectors = paused
    }

    /// Tries one of the person's MCP servers and keeps the tools it offers (or why it failed).
    func testCustomConnector(_ id: UUID) async {
        guard let client = LithiumClient(admin: self.admin),
              let connector = self.customConnectors.first(where: { $0.id == id }) else { return }
        let token = connector.hasToken == true ? Keychain.loadSecret(account: "mcp-" + id.uuidString) : nil
        do {
            let tools = try await client.testMCP(name: connector.name, url: connector.url, token: token)
            editCustomConnector(id) { $0.tools = Array(tools.prefix(12)); $0.problem = nil }
            show("\(connector.name) responde: \(tools.count) \(tools.count == 1 ? "herramienta" : "herramientas").")
        } catch {
            let message = (error as? LithiumClient.Failure)?.message ?? "No se pudo conectar."
            editCustomConnector(id) { $0.problem = message }
            show(message)
        }
    }

    func toggleCustomConnector(_ id: UUID) {
        editCustomConnector(id) { $0.off = $0.off == true ? nil : true }
        if let connector = self.customConnectors.first(where: { $0.id == id }) {
            show(connector.off == true ? "\(connector.name) en pausa" : "\(connector.name): activo en los chats")
        }
    }

    private func editCustomConnector(_ id: UUID, _ change: (inout CustomConnector) -> Void) {
        guard let i = self.customConnectors.firstIndex(where: { $0.id == id }) else { return }
        change(&self.customConnectors[i])
    }

    // MARK: What the tools left in an answer

    /// «recordar» / «olvidar»: the memory changes, with a chip under the answer.
    func applyServerMemory(_ memory: ServerMemory, chatID: UUID, botID: UUID) {
        guard self.prefs.memory, chat(chatID)?.isTemporary != true else { return }
        let text = String(memory.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
        guard !text.isEmpty else { return }
        let low = text.lowercased()
        if memory.add {
            let fact = text.prefix(1).uppercased() + text.dropFirst() + (text.hasSuffix(".") || text.hasSuffix("!") || text.hasSuffix("?") ? "" : ".")
            if let have = self.memories.first(where: { $0.text.lowercased() == fact.lowercased() }) {
                updateMessage(chatID: chatID, messageID: botID) { message in if message.savedMemory == nil { message.savedMemory = have } }
                return
            }
            let saved = Memory(text: fact, category: Replies.memoryCategory(for: fact))
            self.memories.append(saved)
            if self.memories.count > 120 { self.memories.removeFirst(self.memories.count - 120) }
            updateMessage(chatID: chatID, messageID: botID) { message in message.savedMemory = saved }
        } else {
            self.memories.removeAll { item in
                let t = item.text.lowercased()
                let bare = t.hasSuffix(".") ? String(t.dropLast()) : t
                return t == low || t.contains(low) || low.contains(bare)
            }
            updateMessage(chatID: chatID, messageID: botID) { message in message.forgotMemory = text }
        }
    }

    /// The server summarized the older part of a long chat: from now on that part goes as the summary.
    func applyCompact(_ compact: ServerCompact, chatID: UUID, botID: UUID) {
        guard let c = self.chats.firstIndex(where: { $0.id == chatID }) else { return }
        let ids = sentLineIDs[botID] ?? []
        let from: UUID
        if compact.dropped >= 0 && compact.dropped < ids.count {
            from = ids[compact.dropped]
        } else if let b = self.chats[c].messages.firstIndex(where: { $0.id == botID }), b > 0 {
            from = self.chats[c].messages[b - 1].id
        } else {
            return
        }
        self.chats[c].memo = ChatMemo(text: String(compact.summary.prefix(6000)), from: from, date: Date())
    }

    /// An image Lithium created during the answer: brought from the server and saved as a file.
    func applyServerImage(_ image: ServerImage, chatID: UUID, botID: UUID) {
        guard let current = message(chatID, botID), !(current.images ?? []).contains(where: { $0.id == image.id }) else { return }
        updateMessage(chatID: chatID, messageID: botID) { message in
            message.images = (message.images ?? []) + [ChatImage(id: image.id, prompt: image.prompt, width: image.width, height: image.height)]
        }
        addImageUsage(image.cost)
        Task { [weak self] in
            guard let self else { return }
            var data: Data? = nil
            if let inline = image.data, let comma = inline.firstIndex(of: ",") {
                data = Data(base64Encoded: String(inline[inline.index(after: comma)...]))
            } else if let client = LithiumClient(admin: self.admin) {
                data = try? await client.media(image.path)
            }
            let name = data.flatMap { ImageFiles.save($0, id: UUID()) }
            self.updateMessage(chatID: chatID, messageID: botID) { message in
                guard let i = message.images?.firstIndex(where: { $0.id == image.id }) else { return }
                message.images?[i].file = name
                if name == nil { message.images?[i].failed = true }
            }
            self.scheduleSave()
        }
    }

    /// Services the app thought were connected but are gone: Ajustes shows them disconnected.
    func connectionsLost(_ ids: [String], chatID: UUID, botID: UUID) {
        guard !ids.isEmpty else { return }
        var connected = self.prefs.connected ?? [:]
        ids.forEach { connected[$0] = nil }
        self.prefs.connected = connected
        updateMessage(chatID: chatID, messageID: botID) { message in message.lostConnectors = ids }
    }

    /// Memory, summary and images in a snapshot (an answer picked up from the server).
    func applyExtras(of snapshot: JobSnapshot, chatID: UUID, botID: UUID) {
        snapshot.memory.forEach { applyServerMemory($0, chatID: chatID, botID: botID) }
        if let compact = snapshot.compact { applyCompact(compact, chatID: chatID, botID: botID) }
        snapshot.images.forEach { applyServerImage($0, chatID: chatID, botID: botID) }
    }
}
