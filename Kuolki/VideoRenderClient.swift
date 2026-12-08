import Foundation

/// Local file store for rendered MP4 videos (parallel to ImageFiles).
enum VideoFiles {
    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Videos", isDirectory: true)
    }

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    static func save(_ data: Data, id: UUID) -> String? {
        let name = "kuolki-\(id.uuidString.prefix(8).lowercased()).mp4"
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url(name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    static func exists(_ name: String?) -> Bool {
        guard let name else { return false }
        return FileManager.default.fileExists(atPath: url(name).path)
    }
}

/// Cloud video rendering client powering video editing with Lithium 1.1 Pro.
struct VideoRenderClient: Sendable {
    let apiKey: String
    let sandbox: Bool

    init?(admin: AdminConfig) {
        let key = (admin.videoAPIKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return nil }
        self.apiKey = key
        self.sandbox = admin.videoSandbox ?? true
    }

    private var baseURL: URL {
        URL(string: sandbox ? "https://api.shotstack.io/edit/stage" : "https://api.shotstack.io/edit/v1")!
    }

    private struct RenderSubmitResponse: Decodable {
        struct Body: Decodable { let id: String }
        let success: Bool?
        let message: String?
        let response: Body?
    }

    private struct RenderStatusResponse: Decodable {
        struct Body: Decodable {
            let id: String
            let status: String
            let url: String?
            let error: String?
        }
        let response: Body?
    }

    /// Builds a clean 9:16 vertical reel timeline from a text prompt, submits it to Shotstack,
    /// polls until ready, and returns the MP4 URL.
    func renderFromPrompt(_ prompt: String, aspectRatio: String = "9:16") async throws -> URL {
        let editJSON = try Self.makeTimelineJSON(prompt: prompt, aspectRatio: aspectRatio)
        return try await render(editJSON: editJSON)
    }

    /// Submits a raw timeline JSON payload and polls until the MP4 render completes.
    func render(editJSON: Data) async throws -> URL {
        var submitReq = URLRequest(url: baseURL.appendingPathComponent("render"))
        submitReq.httpMethod = "POST"
        submitReq.timeoutInterval = 30
        submitReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        submitReq.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        submitReq.httpBody = editJSON

        let (submitData, submitResp) = try await URLSession.shared.data(for: submitReq)
        let submitStatus = (submitResp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...202).contains(submitStatus),
              let submitted = try? JSONDecoder().decode(RenderSubmitResponse.self, from: submitData),
              let renderID = submitted.response?.id else {
            throw LithiumClient.Failure(message: "El motor de video de Lithium 1.1 Pro rechazó el render (HTTP \(submitStatus)). Revisa tu API Key en Administración.")
        }

        // Poll GET /render/{id} up to ~90 seconds
        for _ in 0..<45 {
            try await Task.sleep(for: .seconds(2))
            var statusReq = URLRequest(url: baseURL.appendingPathComponent("render").appendingPathComponent(renderID))
            statusReq.timeoutInterval = 20
            statusReq.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            let (statusData, _) = try await URLSession.shared.data(for: statusReq)
            guard let statusObj = try? JSONDecoder().decode(RenderStatusResponse.self, from: statusData),
                  let body = statusObj.response else { continue }
            switch body.status.lowercased() {
            case "done":
                if let raw = body.url, let url = URL(string: raw) { return url }
                throw LithiumClient.Failure(message: "La edición de video terminó pero no devolvió un enlace válido.")
            case "failed":
                throw LithiumClient.Failure(message: body.error ?? "Lithium 1.1 Pro no pudo completar la edición de este video.")
            default:
                continue
            }
        }
        throw LithiumClient.Failure(message: "La edición de video tardó demasiado. Inténtalo de nuevo.")
    }

    /// Generates a modern 2-scene timeline JSON (HTML asset cards with Kuolki styling) for instant reels/promos.
    static func makeTimelineJSON(prompt: String, aspectRatio: String = "9:16") throws -> Data {
        let clean = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let headline = Self.escapeHTML(String(clean.prefix(90)))
        let subtitle = Self.escapeHTML(clean.count > 90 ? String(clean.dropFirst(90).prefix(140)) : "Creado con Lithium 1.1 · Kuolki")

        let scene1HTML = """
        <div style="width:100%;height:100%;display:flex;flex-direction:column;justify-content:center;padding:80px;background:radial-gradient(circle at 30% 30%,#FF2D55,#111113 70%);color:#F5F5F7;font-family:Helvetica,Arial,sans-serif;">
          <div style="font-size:28px;letter-spacing:4px;text-transform:uppercase;color:#FF8A5C;font-weight:700;margin-bottom:24px;">KUOLKI</div>
          <div style="font-size:64px;line-height:1.1;font-weight:800;">\(headline)</div>
        </div>
        """

        let scene2HTML = """
        <div style="width:100%;height:100%;display:flex;flex-direction:column;justify-content:center;padding:80px;background:#111113;color:#F5F5F7;font-family:Helvetica,Arial,sans-serif;">
          <div style="font-size:44px;line-height:1.35;color:#E5E5EA;font-weight:600;margin-bottom:40px;">\(subtitle)</div>
          <div style="display:inline-block;padding:18px 34px;border-radius:999px;background:linear-gradient(135deg,#FF8A5C,#FF2D55,#D9268F);font-size:30px;font-weight:700;color:#FFFFFF;">Hecho con Kuolki</div>
        </div>
        """

        let width = aspectRatio == "16:9" ? 1280 : 720
        let height = aspectRatio == "16:9" ? 720 : 1280

        let payload: [String: Any] = [
            "timeline": [
                "background": "#111113",
                "tracks": [
                    [
                        "clips": [
                            [
                                "asset": [
                                    "type": "html",
                                    "html": scene1HTML,
                                    "width": width,
                                    "height": height
                                ],
                                "start": 0,
                                "length": 3.5,
                                "transition": ["in": "fade", "out": "fade"]
                            ],
                            [
                                "asset": [
                                    "type": "html",
                                    "html": scene2HTML,
                                    "width": width,
                                    "height": height
                                ],
                                "start": 3.5,
                                "length": 3.5,
                                "transition": ["in": "fade", "out": "fade"]
                            ]
                        ]
                    ]
                ]
            ],
            "output": [
                "format": "mp4",
                "resolution": "hd",
                "aspectRatio": aspectRatio,
                "fps": 30
            ]
        ]
        return try JSONSerialization.data(withJSONObject: payload)
    }

    private static func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
