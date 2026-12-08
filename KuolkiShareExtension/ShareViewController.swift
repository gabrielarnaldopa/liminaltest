import UIKit
import UniformTypeIdentifiers

/// Receives audio notes, screenshots, PDFs, or text shared from WhatsApp, Instagram, or Safari,
/// copies the payload into the shared App Group inbox, and hands off to Kuolki via kuolki://share.
final class ShareViewController: UIViewController {
    private let appGroupID = "group.app.kuolki.Kuolki"
    private var handled = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !handled else { return }
        handled = true
        Task { await processSharedItems() }
    }

    private func processSharedItems() async {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            finish()
            return
        }
        for item in items {
            for provider in item.attachments ?? [] {
                if let url = await handleFile(provider, type: UTType.audio)
                    ?? await handleFile(provider, type: UTType.image)
                    ?? await handleFile(provider, type: UTType.pdf)
                    ?? await handleFile(provider, type: UTType.fileURL) {
                    openHostApp(url)
                    finish()
                    return
                }
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let text = await loadText(provider) {
                    if let handoff = makeTextHandoffURL(text) {
                        openHostApp(handoff)
                    }
                    finish()
                    return
                }
            }
        }
        finish()
    }

    private func handleFile(_ provider: NSItemProvider, type: UTType) async -> URL? {
        guard provider.hasItemConformingToTypeIdentifier(type.identifier) else { return nil }
        return await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { [weak self] item, _ in
                guard let self else { continuation.resume(returning: nil); return }
                if let fileURL = item as? URL {
                    continuation.resume(returning: self.copyToSharedInbox(from: fileURL))
                } else if let image = item as? UIImage, let data = image.jpegData(compressionQuality: 0.85) {
                    continuation.resume(returning: self.writeToSharedInbox(data: data, ext: "jpg"))
                } else if let data = item as? Data {
                    let ext = type.preferredFilenameExtension ?? "bin"
                    continuation.resume(returning: self.writeToSharedInbox(data: data, ext: ext))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private func loadText(_ provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
                continuation.resume(returning: item as? String)
            }
        }
    }

    private func copyToSharedInbox(from source: URL) -> URL? {
        guard let inbox = sharedInboxURL() else { return nil }
        let ext = source.pathExtension.isEmpty ? "dat" : source.pathExtension
        let name = "\(UUID().uuidString.prefix(8).lowercased())-\(source.deletingPathExtension().lastPathComponent).\(ext)"
        let dest = inbox.appendingPathComponent(name)
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: source, to: dest)
            return makeFileHandoffURL(name)
        } catch {
            return nil
        }
    }

    private func writeToSharedInbox(data: Data, ext: String) -> URL? {
        guard let inbox = sharedInboxURL() else { return nil }
        let name = "shared-\(UUID().uuidString.prefix(8).lowercased()).\(ext)"
        let dest = inbox.appendingPathComponent(name)
        do {
            try data.write(to: dest, options: .atomic)
            return makeFileHandoffURL(name)
        } catch {
            return nil
        }
    }

    private func sharedInboxURL() -> URL? {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return nil
        }
        let inbox = container.appendingPathComponent("SharedInbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        return inbox
    }

    private func makeFileHandoffURL(_ fileName: String) -> URL? {
        var comps = URLComponents(string: "kuolki://share")
        comps?.queryItems = [URLQueryItem(name: "file", value: fileName)]
        return comps?.url
    }

    private func makeTextHandoffURL(_ text: String) -> URL? {
        if let data = text.data(using: .utf8), let url = writeToSharedInbox(data: data, ext: "txt") {
            return url
        }
        var comps = URLComponents(string: "kuolki://share")
        comps?.queryItems = [URLQueryItem(name: "text", value: String(text.prefix(1000)))]
        return comps?.url
    }

    private func openHostApp(_ url: URL) {
        var responder: UIResponder? = self
        while let current = responder {
            if let app = current as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = current.next
        }
    }

    private func finish() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}
