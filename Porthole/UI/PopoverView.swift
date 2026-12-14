import SwiftUI

struct PopoverView: View {
    let model: AppModel
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if showSettings {
                SettingsView(model: model, close: { showSettings = false })
            } else {
                VerdictHeader(model: model)
                if let error = model.checkError {
                    AlertStrip(text: error)
                }
                content
                FooterBar(model: model, openSettings: { showSettings = true })
            }
        }
        .padding(16)
        .frame(width: 348)
        .task { await model.popoverOpened() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            Task { await model.popoverOpened() }
        }
    }

    @ViewBuilder private var content: some View {
        if !model.loaded && model.cameras.isEmpty && model.checkError == nil {
            SkeletonCard()
        } else if model.loaded && model.cameras.isEmpty && model.checkError == nil {
            Text("Add a camera with “porthole add” in Terminal.")
                .font(.callout)
                .foregroundStyle(.secondary)
        } else if model.cameras.count > 3 {
            ScrollView { cameraList }.frame(maxHeight: 520)
        } else {
            cameraList
        }
    }

    private var cameraList: some View {
        VStack(spacing: 12) {
            ForEach(model.cameras) { camera in
                CameraCard(camera: camera,
                           open: { model.openSnapshot(camera) },
                           snap: { Task { await model.takeSnapshot(camera.name) } })
            }
        }
    }
}

struct VerdictHeader: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Palette.color(for: model.tone))
                if !model.loaded && model.checkError == nil {
                    ProgressView().controlSize(.small).colorScheme(.dark)
                } else {
                    Image(systemName: symbol).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                }
            }
            .frame(width: 30, height: 30)
            (Text(model.verdictTitle).fontWeight(.semibold)
                + Text(model.verdictDetail.map { " · \($0)" } ?? "").foregroundStyle(.secondary))
                .font(.system(size: 14))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch model.tone {
        case .good: "checkmark"
        case .bad: "exclamationmark.triangle.fill"
        case .neutral: "video"
        }
    }
}

struct StatusPill: View {
    let online: Bool

    var body: some View {
        Label(online ? "Online" : "Offline",
              systemImage: online ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(online ? Palette.good : Palette.bad, in: Capsule())
    }
}

struct AlertStrip: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.system(size: 12))
            .foregroundStyle(Palette.alertText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Palette.alertFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct CameraCard: View {
    let camera: Camera
    let open: () -> Void
    let snap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(camera.name).font(.system(size: 13, weight: .semibold))
                Spacer()
                StatusPill(online: camera.isOnline)
            }
            thumbnail
            HStack {
                Text(snapshotLabel).font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                Button(action: snap) {
                    HStack(spacing: 5) {
                        if camera.isSnapping { ProgressView().controlSize(.mini) }
                        else { Image(systemName: "camera") }
                        Text(camera.isSnapping ? "Taking snapshot" : "Take snapshot")
                    }
                }
                .controlSize(.small)
                .disabled(camera.isSnapping || !camera.isOnline)
            }
            if let problem = camera.problem {
                AlertStrip(text: problem)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var snapshotLabel: String {
        guard let date = camera.snapshotDate else { return "No snapshot yet" }
        return "Snapshot \(date.formatted(date: .omitted, time: .shortened))"
    }

    @ViewBuilder private var thumbnail: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        if let image = camera.thumbnail {
            Button(action: open) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(16.0 / 9.0, contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .clipShape(shape)
                    .opacity(camera.isOnline ? 1 : 0.55)
            }
            .buttonStyle(.plain)
            .help("Open in Preview")
        } else {
            shape.fill(.quaternary)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .overlay {
                    VStack(spacing: 6) {
                        Image(systemName: "video.slash").font(.system(size: 20))
                        Text("No snapshot yet").font(.system(size: 12))
                    }
                    .foregroundStyle(.secondary)
                }
        }
    }
}

struct SkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 4).fill(.quaternary).frame(width: 110, height: 14)
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.quaternary).aspectRatio(16.0 / 9.0, contentMode: .fit)
            RoundedRectangle(cornerRadius: 4).fill(.quaternary).frame(width: 140, height: 12)
        }
        .padding(10)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct FooterBar: View {
    let model: AppModel
    let openSettings: () -> Void

    var body: some View {
        HStack {
            Button {
                Task { await model.refresh() }
            } label: {
                HStack(spacing: 5) {
                    if model.isRefreshing { ProgressView().controlSize(.mini) }
                    else { Image(systemName: "arrow.clockwise") }
                    Text(model.isRefreshing ? "Checking" : "Refresh")
                }
            }
            .disabled(model.isRefreshing)
            Spacer()
            Button(action: openSettings) { Image(systemName: "gearshape") }
                .buttonStyle(.borderless)
                .accessibilityLabel("Settings")
        }
    }
}
