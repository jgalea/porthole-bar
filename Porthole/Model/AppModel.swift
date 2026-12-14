import AppKit
import ImageIO
import Observation

struct Camera: Identifiable {
    let name: String
    var status: CameraStatus?
    var thumbnail: NSImage?
    var snapshotURL: URL?
    var snapshotDate: Date?
    var isSnapping = false
    var snapError: String?

    var id: String { name }
    var isOnline: Bool { status?.online ?? false }
    var problem: String? {
        if let snapError { return snapError }
        guard let status, !status.online else { return nil }
        return status.error ?? "Not responding"
    }
}

enum Tone { case good, bad, neutral }

@MainActor @Observable
final class AppModel {
    var cameras: [Camera] = []
    var lastChecked: Date?
    var isRefreshing = false
    var loaded = false
    var checkError: String?
    var isPreview = false
    let settings: Settings

    private var backend: any CameraBackend
    private var loop: Task<Void, Never>?
    private let cacheDir: URL

    init(settings: Settings = Settings(), backend: (any CameraBackend)? = nil, cacheDir: URL? = nil) {
        self.settings = settings
        self.backend = backend ?? CLIBackend(customPath: settings.cliPath)
        self.cacheDir = cacheDir ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Porthole", isDirectory: true)
        try? FileManager.default.createDirectory(at: self.cacheDir, withIntermediateDirectories: true)
    }

    var offlineCount: Int { cameras.filter { !$0.isOnline }.count }

    var tone: Tone {
        if checkError != nil { return .bad }
        guard loaded, !cameras.isEmpty else { return .neutral }
        return offlineCount == 0 ? .good : .bad
    }

    var glyph: String {
        if checkError != nil { return "exclamationmark.triangle" }
        guard loaded, !cameras.isEmpty else { return "video" }
        return offlineCount == 0 ? "video" : "video.slash"
    }

    var verdictTitle: String {
        if checkError != nil { return "Couldn't check cameras" }
        if !loaded { return "Checking cameras…" }
        if cameras.isEmpty { return "No cameras set up" }
        if offlineCount == 0 { return cameras.count == 1 ? "Camera online" : "All cameras online" }
        if offlineCount == cameras.count { return cameras.count == 1 ? "Camera offline" : "No cameras reachable" }
        return "\(offlineCount) of \(cameras.count) cameras offline"
    }

    var verdictDetail: String? {
        guard let lastChecked else { return nil }
        let prefix = checkError == nil ? "checked" : "last checked"
        return "\(prefix) \(lastChecked.formatted(date: .omitted, time: .shortened))"
    }

    func start() {
        guard loop == nil, !isPreview else { return }
        loadCachedSnapshots()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.refresh()
                let minutes = self.settings.refreshMinutes
                try? await Task.sleep(for: .seconds(minutes * 60))
            }
        }
    }

    func settingsChanged() {
        backend = CLIBackend(customPath: settings.cliPath)
        loop?.cancel()
        loop = nil
        start()
    }

    func popoverOpened() async {
        guard !isPreview else { return }
        if lastChecked.map({ Date().timeIntervalSince($0) > 60 }) ?? true { await refresh() }
        for camera in cameras where camera.isOnline && isStale(camera) {
            await takeSnapshot(camera.name)
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let infos = try await backend.list()
            let statuses = infos.isEmpty ? [] : try await backend.status()
            merge(infos: infos, statuses: statuses)
            checkError = nil
        } catch {
            checkError = error.localizedDescription
        }
        loaded = true
        lastChecked = Date()
    }

    func takeSnapshot(_ name: String) async {
        guard let index = cameras.firstIndex(where: { $0.name == name }), !cameras[index].isSnapping else { return }
        cameras[index].isSnapping = true
        cameras[index].snapError = nil
        let final = snapshotURL(for: name)
        let temp = final.deletingPathExtension().appendingPathExtension("new.jpg")
        defer { setCamera(name) { $0.isSnapping = false } }
        do {
            _ = try await backend.snap(name: name, to: temp.path)
            _ = try FileManager.default.replaceItemAt(final, withItemAt: temp)
            let image = await Self.thumbnail(at: final)
            setCamera(name) {
                $0.thumbnail = image
                $0.snapshotURL = final
                $0.snapshotDate = Date()
            }
        } catch {
            try? FileManager.default.removeItem(at: temp)
            setCamera(name) { $0.snapError = error.localizedDescription }
        }
    }

    func openSnapshot(_ camera: Camera) {
        guard let url = camera.snapshotURL else { return }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        if let preview = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Preview") {
            NSWorkspace.shared.open([url], withApplicationAt: preview, configuration: config)
        } else {
            NSWorkspace.shared.open(url, configuration: config)
        }
    }

    private func isStale(_ camera: Camera) -> Bool {
        camera.snapshotDate.map { Date().timeIntervalSince($0) > 300 } ?? true
    }

    private func setCamera(_ name: String, _ change: (inout Camera) -> Void) {
        guard let index = cameras.firstIndex(where: { $0.name == name }) else { return }
        change(&cameras[index])
    }

    private func merge(infos: [CameraInfo], statuses: [CameraStatus]) {
        let old = Dictionary(cameras.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        cameras = infos.map { info in
            var camera = old[info.name] ?? Camera(name: info.name)
            camera.status = statuses.first { $0.name == info.name }
                ?? CameraStatus(name: info.name, model: nil, hardware: nil, firmware: nil, ip: info.ip, time: nil,
                                ntpEnabled: nil, via: nil, online: false, error: "No status reported")
            return camera
        }
        loadCachedSnapshots()
    }

    private func snapshotURL(for name: String) -> URL {
        let safe = name.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? String($0) : "_" }.joined()
        return cacheDir.appendingPathComponent("\(safe).jpg")
    }

    private func loadCachedSnapshots() {
        for index in cameras.indices where cameras[index].thumbnail == nil {
            let url = snapshotURL(for: cameras[index].name)
            guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
                  let date = attrs[.modificationDate] as? Date else { continue }
            cameras[index].snapshotURL = url
            cameras[index].snapshotDate = date
            let name = cameras[index].name
            Task {
                let image = await Self.thumbnail(at: url)
                setCamera(name) { $0.thumbnail = image }
            }
        }
    }

    nonisolated static func thumbnail(at url: URL) async -> NSImage? {
        await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 960,
            ]
            guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
            return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        }.value
    }
}
