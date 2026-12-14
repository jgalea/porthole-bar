import Foundation

struct CLIOutput: Sendable {
    let stdout: Data
    let stderr: String
    let exitCode: Int32
}

enum CLIError: LocalizedError, Sendable {
    case notFound
    case timedOut
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notFound: "The porthole command-line tool wasn't found"
        case .timedOut: "The camera took too long to respond"
        case .failed(let message): message
        }
    }
}

protocol CameraBackend: Sendable {
    func list() async throws -> [CameraInfo]
    func status() async throws -> [CameraStatus]
    func snap(name: String, to path: String) async throws -> SnapResult
}

struct CLIBackend: CameraBackend {
    let customPath: String
    var timeout: TimeInterval = 60

    static func locate(customPath: String) -> URL? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        var candidates: [String] = []
        if !customPath.isEmpty { candidates.append((customPath as NSString).expandingTildeInPath) }
        let pathDirs = (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
        for dir in pathDirs + ["/opt/homebrew/bin", "/usr/local/bin", "\(home)/.cargo/bin"] {
            candidates.append("\(dir)/porthole")
        }
        return candidates.first { fm.isExecutableFile(atPath: $0) }.map { URL(fileURLWithPath: $0) }
    }

    func list() async throws -> [CameraInfo] {
        let out = try await run(["list", "--json"])
        return try decode(out) { try Contract.cameras(from: $0) }
    }

    func status() async throws -> [CameraStatus] {
        let out = try await run(["status", "--json"])
        return try decode(out) { try Contract.statuses(from: $0) }
    }

    func snap(name: String, to path: String) async throws -> SnapResult {
        let out = try await run(["snap", "-o", path, "--json", "--", name])
        if let result = try? Contract.snap(from: out.stdout) {
            if let error = result.error { throw CLIError.failed(error) }
            if out.exitCode == 0 { return result }
        }
        throw CLIError.failed(Self.firstLine(out.stderr) ?? "Snapshot failed")
    }

    private func decode<T>(_ out: CLIOutput, _ parse: (Data) throws -> T) throws -> T {
        guard out.exitCode == 0 else {
            if out.stderr.contains("unrecognized subcommand") || out.stderr.contains("--json") {
                throw CLIError.failed("The porthole tool needs updating to report JSON")
            }
            throw CLIError.failed(Self.firstLine(out.stderr) ?? "The check failed")
        }
        do { return try parse(out.stdout) } catch {
            throw CLIError.failed("The porthole tool needs updating to report JSON")
        }
    }

    private static func firstLine(_ text: String) -> String? {
        guard let line = text.split(whereSeparator: \.isNewline).first.map({ String($0).trimmingCharacters(in: .whitespaces) }),
              !line.isEmpty else { return nil }
        return String(line.prefix(160))
    }

    private func run(_ arguments: [String]) async throws -> CLIOutput {
        guard let exe = Self.locate(customPath: customPath) else { throw CLIError.notFound }
        let timeout = self.timeout
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = exe
                process.arguments = arguments
                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe
                process.standardInput = FileHandle.nullDevice
                do { try process.run() } catch {
                    continuation.resume(throwing: CLIError.failed("Couldn't start the porthole tool"))
                    return
                }
                let timedOut = LockedFlag()
                let killer = DispatchWorkItem {
                    timedOut.set()
                    process.terminate()
                }
                DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
                let group = DispatchGroup()
                let errBox = DataBox()
                group.enter()
                DispatchQueue.global().async {
                    errBox.data = errPipe.fileHandleForReading.readDataToEndOfFile()
                    group.leave()
                }
                let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                group.wait()
                process.waitUntilExit()
                killer.cancel()
                if timedOut.value {
                    continuation.resume(throwing: CLIError.timedOut)
                } else {
                    continuation.resume(returning: CLIOutput(
                        stdout: outData,
                        stderr: String(decoding: errBox.data, as: UTF8.self),
                        exitCode: process.terminationStatus))
                }
            }
        }
    }
}

private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var flag = false
    func set() { lock.lock(); flag = true; lock.unlock() }
    var value: Bool { lock.lock(); defer { lock.unlock() }; return flag }
}

private final class DataBox: @unchecked Sendable {
    var data = Data()
}
