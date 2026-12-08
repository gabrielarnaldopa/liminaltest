import Foundation
import Network
import SwiftUI

/// A message queued while the iPhone has no internet connection, sent automatically upon reconnect.
struct OfflineQueuedMessage: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var chatID: UUID?
    var text: String
    var mode: ChatMode
    var createdAt: Date = Date()
}

/// Persists an indexed offline mirror of chat history and a pending send queue in Application Support,
/// allowing instant offline reading & search plus automatic sync when connectivity returns.
enum OfflineArchive {
    private static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("KuolkiOffline", isDirectory: true)
    }

    private static var historyFile: URL { folder.appendingPathComponent("history-snapshot.json") }
    private static var queueFile: URL { folder.appendingPathComponent("pending-queue.json") }

    static func saveChats(_ chats: [Chat]) {
        let saved = chats.filter { !$0.isTemporary }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(saved)
            try data.write(to: historyFile, options: .atomic)
        } catch {}
    }

    static func loadChats() -> [Chat] {
        guard let data = try? Data(contentsOf: historyFile),
              let chats = try? JSONDecoder().decode([Chat].self, from: data) else { return [] }
        return chats
    }

    static func loadQueue() -> [OfflineQueuedMessage] {
        guard let data = try? Data(contentsOf: queueFile),
              let items = try? JSONDecoder().decode([OfflineQueuedMessage].self, from: data) else { return [] }
        return items
    }

    static func saveQueue(_ items: [OfflineQueuedMessage]) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(items)
            try data.write(to: queueFile, options: .atomic)
        } catch {}
    }
}

/// Real-time connectivity watcher using Apple's Network framework.
final class NetworkMonitor: @unchecked Sendable {
    static let shared = NetworkMonitor()
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "app.kuolki.network")
    private var started = false

    func start(onChange: @escaping @Sendable (Bool) -> Void) {
        guard !started else { return }
        started = true
        monitor.pathUpdateHandler = { path in
            let offline = path.status != .satisfied
            onChange(offline)
        }
        monitor.start(queue: queue)
    }
}

/// Compact top banner shown only while offline, reassuring the user that full chat history stays available.
struct OfflineBannerView: View {
    let queuedCount: Int

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 13, weight: .semibold))
            Text(queuedCount > 0
                 ? "Sin conexión · Historial disponible · \(queuedCount) en cola para sincronizar"
                 : "Sin conexión · Puedes leer y buscar todo tu historial")
                .font(.k(.caption).weight(.medium))
                .lineLimit(1)
        }
        .foregroundStyle(Palette.yellowText)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Palette.yellowTint, in: Capsule())
        .overlay(Capsule().stroke(Palette.yellow.opacity(0.45), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
        .padding(.top, 6)
        .padding(.horizontal, 16)
    }
}
