import Foundation

/// Thin wrapper around the `dpkg` / `apt-get` binaries that a jailbreak
/// environment (e.g. Dopamine, checkra1n + Procursus, unc0ver) already
/// provides under its own prefix. This class does not install or elevate
/// anything itself — it assumes it is already running with root, which is
/// the normal situation for a package-manager app on a jailbroken device.
final class AptWrapper {
    static let shared = AptWrapper()

    /// Adjust to match the jailbreak's filesystem layout:
    /// - rootful (classic):      "/usr/bin/dpkg", "/usr/bin/apt-get"
    /// - rootless (Procursus):   "/var/jb/usr/bin/dpkg", "/var/jb/usr/bin/apt-get"
    var dpkgPath = "/usr/bin/dpkg"
    var aptGetPath = "/usr/bin/apt-get"

    struct CommandResult {
        let exitCode: Int32
        let output: String
    }

    /// Runs a binary with arguments via posix_spawn and captures stdout+stderr.
    @discardableResult
    func run(_ path: String, _ arguments: [String]) -> CommandResult {
        var pid: pid_t = 0
        var argv: [UnsafeMutablePointer<CChar>?] = [strdup(path)]
        argv.append(contentsOf: arguments.map { strdup($0) })
        argv.append(nil)

        var pipeFDs: [Int32] = [0, 0]
        pipe(&pipeFDs)

        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)
        posix_spawn_file_actions_adddup2(&fileActions, pipeFDs[1], 1) // stdout
        posix_spawn_file_actions_adddup2(&fileActions, pipeFDs[1], 2) // stderr
        posix_spawn_file_actions_addclose(&fileActions, pipeFDs[0])

        let status = posix_spawn(&pid, path, &fileActions, nil, &argv, environ)
        posix_spawn_file_actions_destroy(&fileActions)
        close(pipeFDs[1])

        argv.forEach { if let p = $0 { free(p) } }

        guard status == 0 else {
            close(pipeFDs[0])
            return CommandResult(exitCode: -1, output: "spawn failed (errno \(status))")
        }

        var outputData = Data()
        let bufferSize = 4096
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while true {
            let n = read(pipeFDs[0], &buffer, bufferSize)
            if n <= 0 { break }
            outputData.append(contentsOf: buffer[0..<n])
        }
        close(pipeFDs[0])

        var exitStatus: Int32 = 0
        waitpid(pid, &exitStatus, 0)

        return CommandResult(
            exitCode: WEXITSTATUS(exitStatus),
            output: String(data: outputData, encoding: .utf8) ?? ""
        )
    }

    // MARK: - Queries

    func installedPackages() -> [String: String] {
        let result = run(dpkgPath, ["-l"])
        var map: [String: String] = [:]
        for line in result.output.components(separatedBy: "\n") {
            // dpkg -l rows look like: "ii  com.example.tweak   1.2.0   arm64   Description..."
            let parts = line.split(separator: " ", maxSplits: 10, omittingEmptySubsequences: true)
            guard parts.count >= 3, parts[0].hasPrefix("ii") else { continue }
            map[String(parts[1])] = String(parts[2])
        }
        return map
    }

    // MARK: - Mutations (install / remove / upgrade)
    // Each returns a CommandResult the UI can show in a console-style log.

    func update() -> CommandResult {
        run(aptGetPath, ["update"])
    }

    func install(identifiers: [String]) -> CommandResult {
        run(aptGetPath, ["install", "-y"] + identifiers)
    }

    func remove(identifiers: [String]) -> CommandResult {
        run(aptGetPath, ["remove", "-y"] + identifiers)
    }

    func upgradeAll() -> CommandResult {
        run(aptGetPath, ["upgrade", "-y"])
    }
}
