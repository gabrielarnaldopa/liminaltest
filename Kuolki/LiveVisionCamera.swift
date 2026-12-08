import SwiftUI
import AVFoundation
import UIKit
import Observation

/// Manages the live camera preview and single-frame capture for Live Vision inside LiveVoiceView.
/// Captures one compressed JPEG frame per voice turn (or freezes a frame on tap) to keep mobile data
/// and DeepSeek V4.1 Flash vision token usage minimal.
@MainActor
@Observable
final class LiveVisionController: NSObject {
    var isActive = false
    var isFrozen = false
    var usingFrontCamera = false
    var frozenImage: UIImage? = nil
    var error: String? = nil

    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let photoOutput = AVCapturePhotoOutput()
    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "app.kuolki.livevision")
    @ObservationIgnored private var configured = false
    @ObservationIgnored private var pendingCapture: CheckedContinuation<UIImage?, Never>? = nil

    func toggle() async {
        if isActive {
            stop()
            return
        }
        error = nil
        let granted = await requestPermission()
        guard granted else {
            error = "Activa el permiso de cámara en Ajustes del iPhone para usar Live Vision."
            return
        }
        isActive = true
        isFrozen = false
        frozenImage = nil
        configureAndStart()
    }

    func stop() {
        isActive = false
        isFrozen = false
        frozenImage = nil
        let captureSession = session
        sessionQueue.async {
            if captureSession.isRunning {
                captureSession.stopRunning()
            }
        }
    }

    func switchCamera() {
        guard isActive else { return }
        usingFrontCamera.toggle()
        isFrozen = false
        frozenImage = nil
        let front = usingFrontCamera
        let captureSession = session
        sessionQueue.async {
            captureSession.beginConfiguration()
            for input in captureSession.inputs { captureSession.removeInput(input) }
            let position: AVCaptureDevice.Position = front ? .front : .back
            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
               let input = try? AVCaptureDeviceInput(device: device),
               captureSession.canAddInput(input) {
                captureSession.addInput(input)
            }
            captureSession.commitConfiguration()
        }
    }

    /// Freezes the current frame so the user can set the phone down while asking about it, or resumes live preview.
    func toggleFreeze() async {
        guard isActive else { return }
        if isFrozen {
            isFrozen = false
            frozenImage = nil
            return
        }
        if let image = await capturePhoto() {
            frozenImage = image
            isFrozen = true
        }
    }

    /// Returns a compressed JPEG data URL (max 1600px) ready for LithiumClient.Request.Image.
    func captureDataURL() async -> String? {
        guard isActive else { return nil }
        let image: UIImage?
        if let frozen = frozenImage {
            image = frozen
        } else {
            image = await capturePhoto()
        }
        guard let image else { return nil }
        return Self.encodeJPEGDataURL(image)
    }

    private func requestPermission() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
        default: return false
        }
    }

    private func configureAndStart() {
        let captureSession = session
        let output = photoOutput
        let front = usingFrontCamera
        let alreadyConfigured = configured
        configured = true
        sessionQueue.async {
            if !alreadyConfigured {
                captureSession.beginConfiguration()
                captureSession.sessionPreset = .photo
                let position: AVCaptureDevice.Position = front ? .front : .back
                if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
                   let input = try? AVCaptureDeviceInput(device: device),
                   captureSession.canAddInput(input) {
                    captureSession.addInput(input)
                }
                if captureSession.canAddOutput(output) {
                    captureSession.addOutput(output)
                }
                captureSession.commitConfiguration()
            }
            if !captureSession.isRunning {
                captureSession.startRunning()
            }
        }
    }

    private func capturePhoto() async -> UIImage? {
        guard pendingCapture == nil else { return nil }
        return await withCheckedContinuation { continuation in
            self.pendingCapture = continuation
            let settings = AVCapturePhotoSettings()
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    nonisolated static func encodeJPEGDataURL(_ image: UIImage) -> String? {
        let longest = max(image.size.width, image.size.height)
        let ratio = longest > 1600 ? 1600 / longest : 1
        let size = CGSize(width: max(1, image.size.width * ratio), height: max(1, image.size.height * ratio))
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard let data = resized.jpegData(compressionQuality: 0.78) else { return nil }
        return "data:image/jpeg;base64," + data.base64EncodedString()
    }
}

extension LiveVisionController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        Task { @MainActor in
            let cont = self.pendingCapture
            self.pendingCapture = nil
            cont?.resume(returning: image)
        }
    }
}

/// UIKit preview layer bridged to SwiftUI for Live Vision.
struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        if uiView.videoPreviewLayer.session !== session {
            uiView.videoPreviewLayer.session = session
        }
    }

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
