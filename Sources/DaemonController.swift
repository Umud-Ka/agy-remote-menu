import Foundation

enum DaemonState: Equatable {
    case running
    case stopped
}

enum DaemonAction {
    case starting
    case stopping
}

final class DaemonController {
    private let queue = DispatchQueue(label: "com.umud.agy-remote-menu.daemon", qos: .utility)
    private let environment: [String: String]
    private let candidatePaths: [String]

    // Strictly confined to `queue`
    private var state: DaemonState = .stopped
    private var activeAction: DaemonAction?
    private var hasPublishedInitial = false

    var onStateChange: ((DaemonState, DaemonAction?) -> Void)?

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        self.candidatePaths = [
            "\(home)/.local/bin/agy",
            "/usr/local/bin/agy",
            "/opt/homebrew/bin/agy"
        ]

        var env = ProcessInfo.processInfo.environment
        env["HOME"] = env["HOME"] ?? home
        let extraPaths = [
            "\(home)/.local/bin",
            "/usr/local/bin",
            "/opt/homebrew/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin"
        ]
        let existing = (env["PATH"] ?? "").split(separator: ":").map(String.init)
        var seen = Set<String>()
        env["PATH"] = (extraPaths + existing)
            .filter { !$0.isEmpty && seen.insert($0).inserted }
            .joined(separator: ":")
        self.environment = env
    }

    func refreshStatus() {
        queue.async { [weak self] in
            guard let self = self, self.activeAction == nil else { return }
            self.publish(state: self.fetchStatusSync(), action: nil)
        }
    }

    func toggle() {
        queue.async { [weak self] in
            guard let self = self, self.activeAction == nil else { return }
            self.performActionSync(self.state == .running ? .stopping : .starting)
        }
    }

    func setRunning(_ shouldRun: Bool) {
        queue.async { [weak self] in
            guard let self = self, self.activeAction == nil else { return }
            self.performActionSync(shouldRun ? .starting : .stopping)
        }
    }

    private func performActionSync(_ action: DaemonAction) {
        activeAction = action
        publish(state: state, action: action)

        let subcommand = (action == .starting) ? "start" : "stop"
        _ = runAgy(arguments: ["remote-control", subcommand], timeout: 30.0)

        let actualState = fetchStatusSync()
        activeAction = nil
        publish(state: actualState, action: nil)
    }

    private func fetchStatusSync() -> DaemonState {
        let output = runAgy(arguments: ["remote-control", "status"], timeout: 10.0)
        return Self.parseStatusOutput(output)
    }

    static func parseStatusOutput(_ output: String) -> DaemonState {
        let lower = output.lowercased()
        let statusLine = lower
            .components(separatedBy: .newlines)
            .first { $0.contains("daemon status:") } ?? lower

        if statusLine.contains("not running") || statusLine.contains("stopped") || statusLine.contains("inactive") {
            return .stopped
        }
        if statusLine.contains("running") || statusLine.contains("active") {
            return .running
        }
        return .stopped
    }

    private func runAgy(arguments: [String], timeout: TimeInterval) -> String {
        autoreleasepool {
            guard let executable = candidatePaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
                return ""
            }

            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            process.environment = environment

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            process.standardInput = FileHandle.nullDevice

            let timeoutWork = DispatchWorkItem {
                if process.isRunning {
                    process.terminate()
                }
            }

            do {
                try process.run()
            } catch {
                return ""
            }

            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: timeoutWork)

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            timeoutWork.cancel()

            return String(data: data, encoding: .utf8) ?? ""
        }
    }

    private func publish(state: DaemonState, action: DaemonAction?) {
        let changed = !hasPublishedInitial || (self.state != state) || (self.activeAction != action)
        hasPublishedInitial = true
        self.state = state
        self.activeAction = action
        guard changed else { return }
        DispatchQueue.main.async { [weak self] in
            self?.onStateChange?(state, action)
        }
    }
}
