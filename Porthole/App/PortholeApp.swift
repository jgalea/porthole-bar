import SwiftUI

@main
struct PortholeApp: App {
    @State private var model = Self.makeModel()

    private static func makeModel() -> AppModel {
        let model = AppModel()
        #if DEBUG
        model.isPreview = argument(after: "-render-states") != nil
        #endif
        return model
    }

    init() {
        #if DEBUG
        if let dir = Self.argument(after: "-render-states") {
            DispatchQueue.main.async { StateRenderer.run(into: URL(fileURLWithPath: dir)) }
        }
        #endif
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(model: model)
        } label: {
            Image(systemName: model.glyph)
                .accessibilityLabel("Porthole")
                .task { model.start() }
        }
        .menuBarExtraStyle(.window)
    }

    private static func argument(after flag: String) -> String? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: flag), index + 1 < args.count else { return nil }
        return args[index + 1]
    }
}
