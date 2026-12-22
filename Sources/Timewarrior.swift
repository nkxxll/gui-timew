import Foundation

struct Interval: Decodable {
    let start: Date
    let end: Date?
    let tags: [String]?

    func elapsed(at now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
}

struct CLIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

actor Timewarrior {
    enum Action: String { case start, stop, `continue` }

    func current() throws -> Interval? {
        let active = try run("get", "dom.active")
        if active == "0" { return nil }
        guard active == "1" else { throw CLIError(message: "Unexpected tracking status: \(active)") }
        let json = try run("export", "@1")
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = TimeZone(secondsFromGMT: 0)
        format.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(format)
        return try decoder.decode([Interval].self, from: Data(json.utf8)).first { $0.end == nil }
    }

    func perform(_ action: Action, name: String = "") throws {
        guard (try current() != nil) == (action == .stop) else {
            throw CLIError(message: "Tracking changed in another app. Check the current timer.")
        }
        let tag = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if action == .start && !tag.isEmpty {
            guard !tag.hasPrefix(":"), !tag.hasPrefix("@"), !tag.hasPrefix("rc.") else {
                throw CLIError(message: "Choose a name that doesn't start with :, @ or rc.")
            }
            _ = try run("start", tag, ":quiet")
        } else {
            _ = try run(action.rawValue, ":quiet")
        }
    }

    private func run(_ arguments: String...) throws -> String {
        guard let path = ["/opt/homebrew/bin/timew", "/usr/local/bin/timew"]
            .first(where: FileManager.default.isExecutableFile(atPath:)) else {
            throw CLIError(message: "Timewarrior is missing. Install it with brew install timewarrior.")
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments + [":nocolor"]
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw CLIError(message: output.isEmpty ? "timew failed (\(process.terminationStatus))" : output)
        }
        return output
    }
}
