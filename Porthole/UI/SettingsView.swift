import AppKit
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    let close: () -> Void

    var body: some View {
        @Bindable var settings = model.settings
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button(action: close) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.borderless)
                Spacer()
                Text("Settings").font(.system(size: 13, weight: .semibold))
                Spacer()
                Color.clear.frame(width: 44, height: 1)
            }
            Picker("Check cameras every", selection: $settings.refreshMinutes) {
                ForEach(Settings.intervals, id: \.self) { Text("\($0) minutes").tag($0) }
            }
            .onChange(of: settings.refreshMinutes) { model.settingsChanged() }
            Toggle("Launch at login", isOn: Binding(
                get: { settings.launchAtLogin },
                set: { settings.setLaunchAtLogin($0) }))
            if let error = settings.launchError { AlertStrip(text: error) }
            VStack(alignment: .leading, spacing: 6) {
                Text("porthole tool").font(.system(size: 12)).foregroundStyle(.secondary)
                HStack {
                    TextField("Found automatically", text: $settings.cliPath)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { model.settingsChanged() }
                    Button("Choose…") { choose() }
                }
            }
            Button("Quit Porthole") { NSApplication.shared.terminate(nil) }
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            model.settings.cliPath = url.path
            model.settingsChanged()
        }
    }
}
