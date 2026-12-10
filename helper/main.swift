import AVFoundation
import AppKit

// MARK: - Device discovery

func videoDevices() -> [AVCaptureDevice] {
    var types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera, .external]
    if #available(macOS 14.0, *) { types.append(.continuityCamera); types.append(.deskViewCamera) }
    return AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: .unspecified).devices
}

let args = CommandLine.arguments
func argValue(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    return args[i + 1]
}

if args.contains("--list") {
    let list = videoDevices().map { d -> [String: Any] in
        ["id": d.uniqueID, "name": d.localizedName, "model": d.modelID,
         "isDefault": d.uniqueID == AVCaptureDevice.default(for: .video)?.uniqueID]
    }
    let data = (try? JSONSerialization.data(withJSONObject: list, options: [.prettyPrinted])) ?? Data("[]".utf8)
    FileHandle.standardOutput.write(data)
    exit(0)
}

// Photos may only be saved inside the home folder (no hidden folders), so other
// programs can't use this app to drop camera pictures somewhere arbitrary.
func photoDirectory() -> URL {
    let home = URL(fileURLWithPath: NSHomeDirectory()).standardizedFileURL.resolvingSymlinksInPath()
    let fallback = home.appendingPathComponent("Pictures/Vicinae Camera")
    guard let raw = argValue("--photo-dir") else { return fallback }
    let url = URL(fileURLWithPath: raw).standardizedFileURL.resolvingSymlinksInPath()
    let rel = url.path.hasPrefix(home.path + "/") ? String(url.path.dropFirst(home.path.count + 1)) : nil
    guard let rel, !rel.split(separator: "/").contains(where: { $0.hasPrefix(".") }) else { return fallback }
    return url
}

// MARK: - Preview window

final class PreviewView: NSView {
    let previewLayer: AVCaptureVideoPreviewLayer
    init(session: AVCaptureSession) {
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        wantsLayer = true
        layer = CALayer()
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.cornerRadius = 14
        layer?.masksToBounds = true
        previewLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(previewLayer)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() { super.layout(); previewLayer.frame = bounds }
    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }

    var onHover: ((Bool) -> Void)?
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
}

final class PreviewWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    let photoOutput = AVCapturePhotoOutput()
    var window: PreviewWindow!
    var view: PreviewView!
    var mirrored = !args.contains("--no-mirror")
    var hint: NSTextField!
    var deviceName = ""
    var quitAfterPhoto = false
    var mouseInside = false
    var keysHint: String { "\(deviceName)  ·  Leertaste Foto · M Spiegeln · Esc Schließen" }

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.accessory)
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: start()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { ok ? self.start() : self.fail("Kamerazugriff verweigert.", openSettings: true) }
            }
        default:
            fail("Kein Kamerazugriff. Bitte unter Systemeinstellungen > Datenschutz > Kamera erlauben.", openSettings: true)
        }
    }

    func fail(_ msg: String, openSettings: Bool = false) {
        let a = NSAlert(); a.messageText = "Vicinae Camera"; a.informativeText = msg
        NSApp.activate(ignoringOtherApps: true); a.runModal()
        if openSettings, let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
            NSWorkspace.shared.open(url)
        }
        NSApp.terminate(nil)
    }

    func start() {
        let wanted = argValue("--camera")
        let devices = videoDevices()
        guard let device = devices.first(where: { $0.uniqueID == wanted || $0.localizedName == wanted })
                ?? AVCaptureDevice.default(for: .video) ?? devices.first else { return fail("Keine Kamera gefunden.") }
        deviceName = device.localizedName
        do {
            session.beginConfiguration()
            session.sessionPreset = .high
            session.addInput(try AVCaptureDeviceInput(device: device))
            if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
            session.commitConfiguration()
        } catch { return fail("Kamera konnte nicht geöffnet werden: \(error.localizedDescription)") }

        let width = CGFloat(Double(argValue("--width") ?? "") ?? 480)
        let dims = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        let ratio = dims.width > 0 ? CGFloat(dims.height) / CGFloat(dims.width) : 9.0 / 16.0
        let size = NSSize(width: width, height: (width * ratio).rounded())
        let screen = NSScreen.main?.visibleFrame ?? .zero
        let origin = NSPoint(x: screen.maxX - size.width - 24, y: screen.maxY - size.height - 24)

        window = PreviewWindow(contentRect: NSRect(origin: origin, size: size),
                               styleMask: [.borderless, .resizable], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = args.contains("--no-float") ? .normal : .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentAspectRatio = size
        window.title = device.localizedName
        view = PreviewView(session: session)
        window.contentView = view

        hint = NSTextField(labelWithString: "")
        hint.font = .systemFont(ofSize: 11, weight: .medium)
        hint.textColor = .white
        hint.backgroundColor = NSColor.black.withAlphaComponent(0.45)
        hint.drawsBackground = true
        hint.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hint)
        NSLayoutConstraint.activate([
            hint.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hint.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
        ])

        applyMirror()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps: true)

        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            switch e.charactersIgnoringModifiers?.lowercased() {
            case "\u{1b}", "q": NSApp.terminate(nil); return nil
            case "m": self.mirrored.toggle(); self.applyMirror(); return nil
            case " ", "p": self.takePhoto(); return nil
            default:
                if e.modifierFlags.contains(.command), e.charactersIgnoringModifiers == "w" { NSApp.terminate(nil); return nil }
                return e
            }
        }
        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }

        if args.contains("--photo") {
            // short delay so the camera can adjust exposure
            quitAfterPhoto = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.takePhoto() }
            // never leave the camera on if the capture hangs
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { NSApp.terminate(nil) }
        } else {
            showHint(keysHint)
        }

        // show the keys again while the cursor is over the window
        view.onHover = { inside in
            self.mouseInside = inside
            if inside { self.showHint(self.keysHint, fade: false) } else { self.fadeHint() }
        }
    }

    func showHint(_ text: String, fade: Bool = true) {
        hint.stringValue = "  \(text)  "
        NSAnimationContext.runAnimationGroup { $0.duration = 0.15; hint.animator().alphaValue = 1 }
        guard fade else { return }
        let current = hint.stringValue
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            guard self.hint.stringValue == current else { return }
            if self.mouseInside, current != "  \(self.keysHint)  " { self.showHint(self.keysHint, fade: false) }
            else if !self.mouseInside { self.fadeHint() }
        }
    }

    func fadeHint() {
        NSAnimationContext.runAnimationGroup { $0.duration = 0.4; hint.animator().alphaValue = 0 }
    }

    func applyMirror() {
        guard let c = view.previewLayer.connection, c.isVideoMirroringSupported else { return }
        c.automaticallyAdjustsVideoMirroring = false
        c.isVideoMirrored = mirrored
    }

    func takePhoto() {
        guard session.isRunning, photoOutput.connection(with: .video) != nil else {
            return photoFailed("Kamera ist noch nicht bereit.")
        }
        photoOutput.capturePhoto(with: AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg]), delegate: self)
        let flash = CALayer(); flash.frame = view.bounds; flash.backgroundColor = NSColor.white.cgColor
        view.layer?.addSublayer(flash)
        let anim = CABasicAnimation(keyPath: "opacity"); anim.fromValue = 0.9; anim.toValue = 0; anim.duration = 0.35
        flash.opacity = 0; flash.add(anim, forKey: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { flash.removeFromSuperlayer() }
    }

    func photoFailed(_ msg: String) {
        if quitAfterPhoto { fail("Foto fehlgeschlagen: \(msg)") } else { showHint("Foto fehlgeschlagen: \(msg)") }
    }

    func uniquePhotoURL(in dir: URL) -> URL {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let base = "Photo \(f.string(from: Date()))"
        var url = dir.appendingPathComponent("\(base).jpg")
        var i = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = dir.appendingPathComponent("\(base) (\(i)).jpg"); i += 1
        }
        return url
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        DispatchQueue.main.async {
            if let error { return self.photoFailed(error.localizedDescription) }
            guard let data = photo.fileDataRepresentation() else { return self.photoFailed("keine Bilddaten") }
            do {
                let dir = photoDirectory()
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let url = self.uniquePhotoURL(in: dir)
                try data.write(to: url, options: .withoutOverwriting)
                if self.quitAfterPhoto {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                    NSApp.terminate(nil)
                } else {
                    self.showHint("Gespeichert: \(url.lastPathComponent)")
                }
            } catch {
                self.photoFailed("konnte nicht gespeichert werden (\(error.localizedDescription))")
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
