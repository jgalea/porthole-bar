#if DEBUG
import AppKit
import SwiftUI

@MainActor
enum StateRenderer {
    static func run(into dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let states: [(String, AppModel)] = [
            ("all-online", fixture(.allOnline)),
            ("one-offline", fixture(.oneOffline)),
            ("loading", fixture(.loading)),
            ("no-cameras", fixture(.noCameras)),
            ("tool-missing", fixture(.toolMissing)),
        ]
        for (name, model) in states {
            for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                render(PopoverView(model: model), appearance: appearance, to: dir.appendingPathComponent("\(name)-\(mode).png"))
            }
        }
        let settingsModel = fixture(.allOnline)
        for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            render(SettingsView(model: settingsModel, close: {}).padding(16).frame(width: 348),
                   appearance: appearance, to: dir.appendingPathComponent("settings-\(mode).png"))
        }
        exit(0)
    }

    private static func render<V: View>(_ view: V, appearance: NSAppearance.Name, to url: URL) {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
        host.appearance = NSAppearance(named: appearance)
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = host.appearance
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        host.displayIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    enum Scenario { case allOnline, oneOffline, loading, noCameras, toolMissing }

    static func fixture(_ scenario: Scenario) -> AppModel {
        let model = AppModel()
        model.isPreview = true
        let checked = Calendar.current.date(bySettingHour: 20, minute: 14, second: 0, of: Date())
        let snapped = Calendar.current.date(bySettingHour: 20, minute: 12, second: 0, of: Date())
        switch scenario {
        case .allOnline, .oneOffline:
            model.loaded = true
            model.lastChecked = checked
            var door = Camera(name: "front-door", status: status("front-door", online: true))
            door.thumbnail = scene(hue: 0.58, seed: 1)
            door.snapshotDate = snapped
            var living = Camera(name: "living-room", status: status("living-room", online: true))
            living.thumbnail = scene(hue: 0.08, seed: 2)
            living.snapshotDate = snapped
            model.cameras = [door, living]
            if scenario == .oneOffline {
                var garden = Camera(name: "garden", status: status("garden", online: false, error: "Remote connection timed out"))
                garden.thumbnail = scene(hue: 0.33, seed: 3)
                garden.snapshotDate = Calendar.current.date(bySettingHour: 18, minute: 41, second: 0, of: Date())
                model.cameras = [door, garden]
            }
        case .loading:
            model.loaded = false
            model.isRefreshing = true
        case .noCameras:
            model.loaded = true
            model.lastChecked = checked
        case .toolMissing:
            model.loaded = true
            model.lastChecked = checked
            model.checkError = CLIError.notFound.localizedDescription
        }
        return model
    }

    private static func status(_ name: String, online: Bool, error: String? = nil) -> CameraStatus {
        CameraStatus(name: name, model: nil, hardware: nil, firmware: nil, ip: "192.0.2.10", time: nil,
                     ntpEnabled: nil, via: online ? "local" : "relay", online: online, error: error)
    }

    private static func scene(hue: Double, seed: Int) -> NSImage {
        let size = NSSize(width: 640, height: 360)
        return NSImage(size: size, flipped: false) { rect in
            let top = NSColor(hue: hue, saturation: 0.35, brightness: 0.55, alpha: 1)
            let bottom = NSColor(hue: hue, saturation: 0.45, brightness: 0.25, alpha: 1)
            NSGradient(starting: top, ending: bottom)?.draw(in: rect, angle: -90)
            NSColor(white: 1, alpha: 0.12).setFill()
            NSBezierPath(roundedRect: NSRect(x: 60 + CGFloat(seed) * 40, y: 120, width: 180, height: 140), xRadius: 8, yRadius: 8).fill()
            NSColor(white: 0, alpha: 0.25).setFill()
            NSBezierPath(rect: NSRect(x: 0, y: 0, width: rect.width, height: 90)).fill()
            return true
        }
    }
}
#endif
