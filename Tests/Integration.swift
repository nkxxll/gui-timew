import Foundation

@main
struct Integration {
    static func main() async throws {
        let db = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for directory in ["data", "extensions"] {
            try FileManager.default.createDirectory(at: db.appendingPathComponent(directory), withIntermediateDirectories: true)
        }
        defer { try? FileManager.default.removeItem(at: db) }
        try Data().write(to: db.appendingPathComponent("timewarrior.cfg"))
        precondition(setenv("TIMEWARRIORDB", db.path, 1) == 0)
        let cli = Timewarrior()
        let initial = try await cli.current()
        precondition(initial == nil)
        try await cli.perform(.start, name: "Design review")
        let active = try await cli.current()!
        precondition(abs(active.start.timeIntervalSinceNow) < 5)
        precondition(active.elapsed(at: active.start.addingTimeInterval(3661)) == "01:01:01")
        do {
            try await cli.perform(.start)
            fatalError("Duplicate start allowed")
        } catch is CLIError {}
        try await Task.sleep(for: .seconds(1))
        try await cli.perform(.stop)
        let stopped = try await cli.current()
        precondition(stopped == nil)
        try await cli.perform(.continue)
        let resumed = try await cli.current()
        precondition(resumed?.tags == ["Design review"])
        try await Task.sleep(for: .seconds(1))
        try await cli.perform(.stop)
        try await cli.perform(.start)
        let unnamed = try await cli.current()
        precondition(unnamed != nil && (unnamed?.tags ?? []).isEmpty)
        print("Timewarrior integration passed")
    }
}
