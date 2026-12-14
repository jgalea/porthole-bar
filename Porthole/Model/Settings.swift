import Foundation
import Observation
import ServiceManagement

@MainActor @Observable
final class Settings {
    static let intervals = [5, 15, 30, 60]

    var refreshMinutes: Int {
        didSet { defaults.set(refreshMinutes, forKey: "refreshMinutes") }
    }
    var cliPath: String {
        didSet { defaults.set(cliPath, forKey: "cliPath") }
    }
    private(set) var launchAtLogin: Bool
    private(set) var launchError: String?

    private let defaults = UserDefaults.standard

    init() {
        let stored = UserDefaults.standard.integer(forKey: "refreshMinutes")
        refreshMinutes = Self.intervals.contains(stored) ? stored : 15
        cliPath = UserDefaults.standard.string(forKey: "cliPath") ?? ""
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchError = nil
        } catch {
            launchError = "Couldn't change the login item"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}
