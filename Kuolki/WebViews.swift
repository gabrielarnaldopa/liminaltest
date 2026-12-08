import SwiftUI
import UIKit
import WebKit
import Observation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - Browsing steps, permission and sources in a message

/// «Buscó …», «Leyó …»: what Lithium did on the web for this answer.
struct ToolStepsView: View {
    let steps: [ToolStep]
    let onOpen: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(steps) { step in
                HStack(spacing: 8) {
                    if step.isBusy {
                        TypingDots(size: 4.5)
                    } else {
                        Image(systemName: step.symbol)
                            .foregroundStyle(Palette.ink3)
                            .frame(width: 18)
                    }
                    if step.name == "abrir_pagina", step.status != "denied", let url = URL(string: step.url) {
                        Button {
                            onOpen(url)
                        } label: {
                            Text(step.label).lineLimit(1).shimmering(step.isBusy)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(step.label).lineLimit(1).shimmering(step.isBusy)
                    }
                }
                .font(.k(.footnote))
                .foregroundStyle(step.status == "denied" || step.status == "error" ? Palette.ink3 : Palette.ink2)
            }
        }
    }
}

/// «Lithium quiere entrar a …» with Permitir, Permitir siempre and No.
struct AskCardView: View {
    let ask: AskRequest
    let onAnswer: (_ approved: Bool, _ always: Bool) -> Void
    let onAuto: () -> Void
    @State private var hapticCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ask.title)
                .font(.k(.subheadline).weight(.semibold))
                .foregroundStyle(Palette.ink)
            ForEach(ask.items) { item in
                if item.isWrite {
                    Label(item.line ?? item.name, systemImage: item.symbol)
                        .font(.k(.footnote))
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Label(item.isSearch ? "«\(item.query)»" : item.url, systemImage: item.isSearch ? "magnifyingglass" : "globe")
                        .font(.k(.caption))
                        .foregroundStyle(Palette.ink3)
                        .lineLimit(2)
                }
            }
            if !ask.writes.isEmpty {
                Text("Nada se envía ni se borra: los correos quedan como borrador y puedes quitar el evento cuando quieras.")
                    .font(.k(.caption))
                    .foregroundStyle(Palette.ink3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FlowLayout(spacing: 8) {
                answerButton("Permitir", primary: true) { onAnswer(true, false) }
                answerButton(ask.alwaysLabel, primary: false) { onAnswer(true, true) }
                answerButton("No", primary: false) { onAnswer(false, false) }
            }
            .padding(.top, 4)
            if ask.writes.isEmpty {
                Button("Navegar siempre sin preguntar", action: onAuto)
                    .font(.k(.caption).weight(.medium))
                    .foregroundStyle(Palette.ink2)
                    .buttonStyle(.borderless)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.line2, lineWidth: 1))
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: hapticCount)
    }

    private func answerButton(_ title: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button {
            hapticCount += 1
            action()
        } label: {
            Text(title)
                .font(.k(.footnote).weight(.semibold))
                .foregroundStyle(primary ? Palette.bg : Palette.ink)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(primary ? Palette.ink : Palette.raised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(primary ? Color.clear : Palette.line2, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// The pages an answer cites, opened in the built-in browser.
struct LinkSourcesView: View {
    let links: [SourceLink]
    let onOpen: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Fuentes")
                .font(.k(.caption))
                .foregroundStyle(Palette.ink3)
            FlowLayout(spacing: 6) {
                ForEach(links, id: \.url) { link in
                    if let url = URL(string: link.url) {
                        Button {
                            onOpen(url)
                        } label: {
                            Label(link.host, systemImage: "globe")
                                .font(.k(.caption))
                                .foregroundStyle(Palette.ink2)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Palette.sunk, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Abrir \(link.title)")
                    }
                }
            }
        }
    }
}

// MARK: - Live pages and presentations

/// A page or presentation in an answer: tap to see it live.
struct ArtifactCard: View {
    let doc: ArtifactDoc
    let writing: Bool
    let onOpen: () -> Void
    @State private var making = false
    @State private var shared: SharedFile? = nil

    private var isPDF: Bool { doc.kind == .pdf && !writing }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: Liquid.control, style: .continuous)
                            .fill(Palette.sunk)
                        if writing {
                            TypingDots(size: 5)
                        } else {
                            Image(systemName: doc.icon)
                                .foregroundStyle(Palette.ink2)
                        }
                    }
                    .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(doc.title)
                            .font(.k(.subheadline).weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        Text(subtitle)
                            .font(.k(.caption))
                            .foregroundStyle(Palette.ink3)
                    }
                    Spacer(minLength: 8)
                    if !isPDF {
                        Text(writing ? "Ver código" : "Abrir")
                            .font(.k(.footnote).weight(.semibold))
                            .foregroundStyle(writing ? Palette.ink2 : Palette.bg)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(writing ? Palette.sunk : Palette.ink, in: Capsule())
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(doc.kindName): \(doc.title). Abrir")
            if isPDF {
                Button(action: makePDF) {
                    HStack(spacing: 6) {
                        if making {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.down.doc")
                        }
                        Text("PDF")
                    }
                    .font(.k(.footnote).weight(.semibold))
                    .foregroundStyle(Palette.bg)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(Palette.ink, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(making)
                .accessibilityLabel("Descargar PDF")
            }
        }
        .padding(12)
        .liquidSurface()
        .sheet(item: $shared) { file in
            ShareSheet(url: file.url)
        }
    }

    private var subtitle: String {
        if writing { return "\(doc.kindName) · escribiendo… \(doc.lines) líneas" }
        return isPDF ? "PDF · listo para descargar" : "\(doc.kindName) · \(doc.lines) líneas"
    }

    private func makePDF() {
        making = true
        Task { @MainActor in
            if let url = await PagePDF.make(html: doc.code, title: doc.title) {
                shared = SharedFile(url: url)
            }
            making = false
        }
    }
}

/// Full screen: the page running, or its code, with share and close.
struct ArtifactView: View {
    let doc: ArtifactDoc
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showCode = false
    @State private var shared: SharedFile? = nil
    @State private var publishing = false
    @State private var publishedURL: URL? = nil

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: doc.icon)
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 34, height: 34)
                    .background(Palette.sunk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(doc.title)
                        .font(.k(.subheadline).weight(.semibold))
                        .lineLimit(1)
                    Text("\(doc.kindName) · \(doc.lines) líneas")
                        .font(.k(.caption))
                        .foregroundStyle(Palette.ink3)
                }
                Spacer(minLength: 8)
                Button {
                    publish()
                } label: {
                    HStack(spacing: 5) {
                        if publishing {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: publishedURL == nil ? "globe" : "checkmark")
                        }
                        Text(publishedURL == nil ? "Publicar" : "Publicado")
                    }
                    .font(.k(.caption).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .frame(height: 30)
                    .background(Palette.accentGradient, in: Capsule())
                }
                .buttonStyle(PressScale())
                .disabled(publishing)
                .accessibilityLabel("Publicar enlace en un toque")

                Button {
                    share()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Compartir o guardar el archivo")
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.k(.body).weight(.semibold))
                }
                .accessibilityLabel("Cerrar")
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if let url = publishedURL {
                HStack(spacing: 8) {
                    Image(systemName: "link")
                        .foregroundStyle(Palette.green)
                    Text(url.absoluteString)
                        .font(.k(.caption))
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 4)
                    Button("Copiar") {
                        UIPasteboard.general.string = url.absoluteString
                        store.show("Enlace copiado")
                    }
                    .font(.k(.caption).weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    Button {
                        openURL(url)
                    } label: {
                        Image(systemName: "arrow.up.right.square")
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Palette.sunk, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }

            Picker("Ver", selection: $showCode) {
                Text("Vista previa").tag(false)
                Text("Código").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            if showCode {
                ScrollView([.vertical, .horizontal]) {
                    Text(verbatim: doc.code)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(Palette.codeInk)
                        .textSelection(.enabled)
                        .padding(14)
                }
                .background(Palette.codeBg)
            } else {
                WebView(content: .html(doc.html))
            }
        }
        .background(Palette.bg)
        .sheet(item: $shared) { file in
            ShareSheet(url: file.url)
        }
    }

    private func share() {
        let name = doc.title.folding(options: .diacriticInsensitive, locale: Locale(identifier: "es")).lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent((name.isEmpty ? "pagina" : String(name.prefix(50))) + "." + doc.fileExtension)
        if (try? doc.code.data(using: .utf8)?.write(to: url, options: .atomic)) != nil {
            shared = SharedFile(url: url)
        }
    }

    private func publish() {
        guard !publishing else { return }
        if let existing = publishedURL {
            UIPasteboard.general.string = existing.absoluteString
            shared = SharedFile(url: existing)
            return
        }
        guard let client = LithiumClient(admin: store.admin) else {
            store.show("Conecta el servidor de Lithium para publicar enlaces vivos. Compartiendo archivo local…")
            share()
            return
        }
        publishing = true
        let html = Self.withKuolkiBadge(doc.html)
        Task {
            defer { publishing = false }
            do {
                let url = try await client.publishArtifact(title: doc.title, html: html, kind: doc.kind.rawValue)
                publishedURL = url
                UIPasteboard.general.string = url.absoluteString
                store.show("Enlace publicado y copiado")
                shared = SharedFile(url: url)
            } catch {
                store.show((error as? LithiumClient.Failure)?.message ?? "No se pudo publicar. Verifica el endpoint /publish en el servidor.")
            }
        }
    }

    private static func withKuolkiBadge(_ html: String) -> String {
        guard !html.localizedCaseInsensitiveContains("Hecho con Kuolki") else { return html }
        let badge = "<div style=\"position:fixed;right:12px;bottom:12px;z-index:9999;font:600 11px/1 -apple-system,system-ui,sans-serif;padding:6px 10px;border-radius:999px;background:rgba(29,29,31,0.82);color:#fff;backdrop-filter:blur(8px);\">Hecho con Kuolki</div>"
        if let range = html.range(of: "</body>", options: .caseInsensitive) {
            var copy = html
            copy.insert(contentsOf: badge, at: range.lowerBound)
            return copy
        }
        return html + badge
    }
}

// MARK: - Web view

/// What a web view shows and what it can do, for the browser's buttons.
@MainActor
@Observable
final class BrowserModel {
    var url: URL?
    var title = ""
    var canGoBack = false
    var canGoForward = false
    var isLoading = false
    @ObservationIgnored weak var webView: WKWebView?

    func load(_ url: URL) {
        self.url = url
        webView?.load(URLRequest(url: url))
    }
    func back() { webView?.goBack() }
    func forward() { webView?.goForward() }
    func reload() { webView?.reload() }

    func sync() {
        guard let webView else { return }
        url = webView.url ?? url
        title = webView.title ?? ""
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        isLoading = webView.isLoading
    }
}

struct WebView: UIViewRepresentable {
    enum Content: Equatable {
        case html(String)
        case url(URL)
    }

    let content: Content
    var model: BrowserModel? = nil
    var cleanupHash: Bool = false

    func makeCoordinator() -> Coordinator { Coordinator(model: model, cleanupHash: cleanupHash) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.allowsBackForwardNavigationGestures = true
        model?.webView = view
        switch content {
        case .html(let html):
            // A web address as origin, so pages that save data (localStorage) work.
            view.loadHTMLString(html, baseURL: URL(string: "https://preview.kuolki.app/"))
        case .url(let url):
            view.load(URLRequest(url: url))
        }
        context.coordinator.loaded = content
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        guard context.coordinator.loaded != content else { return }
        context.coordinator.loaded = content
        switch content {
        case .html(let html): view.loadHTMLString(html, baseURL: URL(string: "https://preview.kuolki.app/"))
        case .url(let url): view.load(URLRequest(url: url))
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        let model: BrowserModel?
        let cleanupHash: Bool
        var loaded: Content?

        init(model: BrowserModel?, cleanupHash: Bool = false) {
            self.model = model
            self.cleanupHash = cleanupHash
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { model?.sync() }
        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { model?.sync() }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            model?.sync()
            if cleanupHash {
                webView.evaluateJavaScript("if (window.location.hash) { window.history.replaceState(null, '', window.location.pathname + window.location.search); }", completionHandler: nil)
            }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { model?.sync() }
    }
}

/// The built-in browser: links from answers open here, and /navegador opens it empty.
struct BrowserView: View {
    let start: URL?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var model = BrowserModel()
    @State private var address = ""
    @State private var opened: URL? = nil
    @FocusState private var editing: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    model.back()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .disabled(!model.canGoBack)
                .accessibilityLabel("Atrás")
                Button {
                    model.forward()
                } label: {
                    Image(systemName: "chevron.forward")
                }
                .disabled(!model.canGoForward)
                .accessibilityLabel("Adelante")

                TextField("Dirección o búsqueda", text: $address)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .submitLabel(.go)
                    .focused($editing)
                    .onSubmit(go)
                    .font(.k(.subheadline))
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(Palette.sunk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button {
                    model.reload()
                } label: {
                    Image(systemName: model.isLoading ? "xmark" : "arrow.clockwise")
                }
                .disabled(opened == nil)
                .accessibilityLabel("Recargar")
                Menu {
                    if let url = model.url ?? opened {
                        Button {
                            openURL(url)
                        } label: {
                            Label("Abrir en Safari", systemImage: "safari")
                        }
                        Button {
                            UIPasteboard.general.string = url.absoluteString
                        } label: {
                            Label("Copiar enlace", systemImage: "link")
                        }
                    }
                    Button {
                        dismiss()
                    } label: {
                        Label("Cerrar", systemImage: "xmark")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Más opciones")
            }
            .font(.k(.body).weight(.medium))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            if let opened {
                WebView(content: .url(opened), model: model)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "safari")
                        .font(.k(.largeTitle))
                        .foregroundStyle(Palette.ink3)
                    Text("Navegador de Kuolki")
                        .font(.k(.headline))
                    Text("Escribe una dirección arriba o toca un enlace en cualquier respuesta.")
                        .font(.k(.subheadline))
                        .foregroundStyle(Palette.ink3)
                        .multilineTextAlignment(.center)
                    Button("Cerrar") { dismiss() }
                        .padding(.top, 6)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Palette.bg)
        .onAppear {
            if let start {
                opened = start
                address = start.absoluteString
            } else {
                editing = true
            }
        }
        .onChange(of: model.url) { _, url in
            if let url, !editing { address = url.absoluteString }
        }
    }

    private func go() {
        guard let url = Browsing.url(from: address) else { return }
        editing = false
        if opened == nil {
            opened = url
        } else {
            model.load(url)
        }
        address = url.absoluteString
    }
}

// MARK: - Slash commands

/// The list that appears over the composer after typing "/".
struct SlashSuggestions: View {
    let commands: [SlashCommand]
    let onPick: (SlashCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Comandos")
                .font(.k(.caption))
                .foregroundStyle(Palette.ink3)
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 4)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(commands) { command in
                        Button {
                            onPick(command)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: command.icon)
                                    .frame(width: 22)
                                    .foregroundStyle(Palette.ink2)
                                Text("/\(command.key)")
                                    .font(.system(.subheadline, design: .monospaced).weight(.medium))
                                    .foregroundStyle(Palette.ink)
                                Text(command.title)
                                    .font(.k(.subheadline))
                                    .foregroundStyle(Palette.ink3)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(command.title): \(command.detail)")
                    }
                }
            }
            .frame(maxHeight: 260)
        }
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }
}

// MARK: - Settings: browsing and devices

struct NavigationSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let mode = store.prefs.browse ?? .ask
        let hosts = store.prefs.allowedHosts ?? []
        SettingsPage(title: "Navegación") {
            SettingsGroup(header: "Antes de entrar a un sitio", footer: mode.detail) {
                PillSegments(options: BrowseMode.allCases, name: \.name,
                             selection: Binding(get: { mode }, set: { store.prefs.browse = $0 }), label: "Antes de entrar a un sitio")
                if mode == .ask {
                    SheetDivider(inset: 18)
                    ToggleRow(icon: "magnifyingglass", title: "Buscar sin preguntar",
                              isOn: Binding(get: { store.prefs.allowSearch ?? false }, set: { store.prefs.allowSearch = $0 }))
                }
            }

            if let server = store.server, !server.search {
                NoticeView(level: .warn, text: "La búsqueda no está activada en tu servidor. Agrega la clave gratis de Tavily (LEEME del servidor). Abrir enlaces funciona igual.")
                    .padding(.top, 16)
            }

            SettingsGroup(header: "Sitios que puede abrir sin preguntar") {
                if hosts.isEmpty {
                    NoteRow(text: "Ninguno todavía. Toca «Permitir siempre» cuando \(Brand.modelName) pida entrar a un sitio.")
                }
                ForEach(Array(hosts.enumerated()), id: \.element) { index, host in
                    if index > 0 { SheetDivider() }
                    HStack(spacing: 10) {
                        RowLabel(icon: "globe", title: host)
                        Spacer(minLength: 8)
                        Button {
                            withAnimation { store.prefs.allowedHosts = hosts.filter { $0 != host } }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(Palette.ink3)
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Quitar \(host)")
                    }
                    .padding(.leading, 18)
                    .padding(.trailing, 8)
                    .padding(.vertical, 6)
                }
            }

            SettingsGroup(footer: "Los enlaces de las respuestas se abren dentro de Kuolki, en modo lectura o como la página original.") {
                ActionRow(icon: "safari", title: "Abrir el navegador", chevron: true) {
                    store.browser = BrowserTarget(url: nil)
                }
            }
        }
        .task { await store.refreshServer() }
    }
}

/// The phones and computers where the account is open, with sign out for each.
struct DevicesGroup: View {
    @Environment(AppStore.self) private var store
    @State private var target: DeviceInfo? = nil
    @State private var confirmOthers = false

    var body: some View {
        SettingsGroup(header: "Dispositivos conectados") {
            if !store.serverReady {
                NoteRow(icon: "iphone", text: "Conecta el servidor de \(Brand.modelName) para ver en qué teléfonos y computadoras está abierta tu cuenta.")
            } else if store.server?.background != true {
                NoteRow(icon: "iphone", text: "Tu servidor todavía no tiene la pieza para esto. Publícalo desde GitHub (paso «Activar todo lo nuevo» del LEEME del servidor) y aparecerán aquí.")
            } else if let devices = store.devices {
                ForEach(Array(devices.enumerated()), id: \.element.id) { index, device in
                    if index > 0 { SheetDivider() }
                    HStack(spacing: 10) {
                        RowLabel(icon: device.isPhone ? "iphone" : "laptopcomputer",
                                 title: device.current ? "\(device.name) · este dispositivo" : device.name, detail: subtitle(device))
                        Spacer(minLength: 8)
                        if !device.current {
                            RowButton(title: "Cerrar sesión") { target = device }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
                if devices.count > 1 {
                    SheetDivider()
                    ActionRow(icon: "rectangle.portrait.and.arrow.right", title: "Cerrar sesión en todos los demás", destructive: true) { confirmOthers = true }
                }
            } else {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Cargando…").font(.k(.body)).foregroundStyle(Palette.ink3)
                }
                .padding(18)
            }
        }
        .task {
            await store.refreshServer()
            await store.registerDevice()
        }
        .confirmationDialog("¿Cerrar sesión en \(target?.name ?? "ese dispositivo")?", isPresented: Binding(get: { target != nil }, set: { if !$0 { target = nil } }), titleVisibility: .visible) {
            Button("Cerrar sesión", role: .destructive) {
                if let id = target?.id {
                    Task {
                        if let error = await store.revokeDevice(id) { store.show(error) } else { store.show("Sesión cerrada en ese dispositivo") }
                    }
                }
                target = nil
            }
            Button("Cancelar", role: .cancel) { target = nil }
        } message: {
            Text("Ese dispositivo tendrá que volver a iniciar sesión.")
        }
        .confirmationDialog("¿Cerrar sesión en los demás?", isPresented: $confirmOthers, titleVisibility: .visible) {
            Button("Cerrar las demás", role: .destructive) {
                Task {
                    if let error = await store.revokeDevice("others") { store.show(error) } else { store.show("Listo: solo queda abierto este dispositivo") }
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
    }

    private func subtitle(_ device: DeviceInfo) -> String {
        let seen = Date(timeIntervalSince1970: device.lastSeen / 1000)
        var text = device.current ? "Activo ahora" : "Activo \(Fmt.relative(seen))"
        if let country = device.country { text += " · \(Region.name(country))" }
        return text
    }
}
