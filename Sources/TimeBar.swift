import SwiftUI

@MainActor
final class Tracker: ObservableObject {
    @Published private(set) var now = Date()
    @Published var interval: Interval?
    @Published var ready = false
    @Published var busy = false
    @Published var error: String?
    private let cli = Timewarrior()
    private var refreshing = false
    private var generation = 0

    init() {
        Task {
            while !Task.isCancelled {
                if interval != nil { now = Date() }
                try? await Task.sleep(for: .seconds(1))
            }
        }
        Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    func refresh() async {
        guard !busy, !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        let version = generation
        do {
            let value = try await cli.current()
            guard version == generation else { return }
            now = Date()
            interval = value
            if !ready { error = nil }
            ready = true
        } catch {
            guard version == generation else { return }
            ready = false
            self.error = error.localizedDescription
        }
    }

    func perform(_ action: Timewarrior.Action, name: String = "") {
        guard ready, !busy else { return }
        generation += 1
        busy = true
        error = nil
        Task {
            do { try await cli.perform(action, name: name) }
            catch { self.error = error.localizedDescription }
            busy = false
            refreshing = false
            await refresh()
        }
    }
}

@main
struct TimeBar: App {
    @AppStorage("timerName") private var name = ""
    @StateObject private var tracker = Tracker()

    var body: some Scene {
        MenuBarExtra {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Timewarrior", systemImage: "timer").font(.headline)
                    Spacer()
                    Button { NSApplication.shared.terminate(nil) } label: {
                        Image(systemName: "power")
                    }.buttonStyle(.plain).help("Quit TimeBar without stopping tracking")
                }
                Divider()
                if tracker.ready {
                    if let interval = tracker.interval {
                        Text(interval.tags?.joined(separator: " · ").nonEmpty ?? "Tracking")
                            .foregroundStyle(.secondary)
                        Text(interval.elapsed(at: tracker.now))
                            .font(.system(size: 32, weight: .medium)).monospacedDigit()
                        Button { tracker.perform(.stop) } label: {
                            Label("Stop tracking", systemImage: "stop.fill").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent).tint(.red).disabled(tracker.busy)
                    } else {
                        Text("No timer running").foregroundStyle(.secondary)
                        TextField("Timer name (optional)", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { tracker.perform(.start, name: name) }
                            .disabled(tracker.busy)
                        Button { tracker.perform(.start, name: name) } label: {
                            Label("Start tracking", systemImage: "play.fill").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent).disabled(tracker.busy)
                        Button { tracker.perform(.continue) } label: {
                            Label("Continue last interval", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity)
                        }.disabled(tracker.busy)
                    }
                } else if tracker.error == nil {
                    Text("Checking timer…")
                }
                if let error = tracker.error {
                    Text(error).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Retry status") { tracker.error = nil; Task { await tracker.refresh() } }
                }
            }
            .padding(16).frame(width: 266).controlSize(.large)
            .task { await tracker.refresh() }
        } label: {
            if tracker.ready, let interval = tracker.interval {
                Text(interval.elapsed(at: tracker.now)).monospacedDigit()
            } else {
                Image(systemName: tracker.error == nil ? "timer" : "exclamationmark.triangle")
                    .accessibilityLabel("TimeBar")
            }
        }.menuBarExtraStyle(.window)
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
