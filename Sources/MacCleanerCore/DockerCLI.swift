import Foundation

public enum DockerCLIError: Error, LocalizedError, Sendable {
    case dockerNotFound(hint: String)
    case commandFailed(exitCode: Int32, stderr: String, command: String)

    public var errorDescription: String? {
        switch self {
        case let .dockerNotFound(hint):
            return hint
        case let .commandFailed(code, stderr, cmd):
            let err = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            return "Docker (\(cmd)) zakończył się kodem \(code). \(err)"
        }
    }
}

public enum DockerCLI: Sendable {
    /// Uruchamia `docker` z rozszerzonym PATH (GUI aplikacje często nie mają Homebrew w PATH).
    public static func run(arguments: [String]) throws -> String {
        guard !arguments.isEmpty else { return "" }

        var env = ProcessInfo.processInfo.environment
        let extra = "/usr/local/bin:/opt/homebrew/bin:/Applications/Docker.app/Contents/Resources/bin"
        if let p = env["PATH"], !p.isEmpty {
            env["PATH"] = p + ":" + extra
        } else {
            env["PATH"] = extra
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        proc.arguments = ["docker"] + arguments
        proc.environment = env

        let out = Pipe()
        let err = Pipe()
        proc.standardOutput = out
        proc.standardError = err

        try proc.run()
        proc.waitUntilExit()

        let outData = out.fileHandleForReading.readDataToEndOfFile()
        let errData = err.fileHandleForReading.readDataToEndOfFile()
        let stdout = String(data: outData, encoding: .utf8) ?? ""
        let stderr = String(data: errData, encoding: .utf8) ?? ""

        if proc.terminationStatus != 0 {
            if stderr.contains("Cannot connect to the Docker daemon")
                || stderr.contains("Is the docker daemon running")
                || stdout.contains("Cannot connect to the Docker daemon") {
                throw DockerCLIError.dockerNotFound(
                    hint: "Nie można połączyć się z Docker Desktop. Uruchom Docker Desktop i poczekaj, aż silnik będzie gotowy."
                )
            }
            if stderr.contains("executable file not found") || stderr.contains("No such file or directory") {
                throw DockerCLIError.dockerNotFound(
                    hint: "Nie znaleziono polecenia `docker`. Zainstaluj Docker Desktop lub dodaj CLI do PATH."
                )
            }
            throw DockerCLIError.commandFailed(
                exitCode: proc.terminationStatus,
                stderr: stderr.isEmpty ? stdout : stderr,
                command: "docker \(arguments.joined(separator: " "))"
            )
        }

        return stdout
    }

    public static func checkServer() throws {
        _ = try run(arguments: ["version"])
    }
}
