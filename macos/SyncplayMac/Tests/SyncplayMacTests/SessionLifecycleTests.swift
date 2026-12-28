import Foundation
import Testing
@testable import SyncplayMac

// Exercise the actual Process and pipe lifecycle without starting a player or joining a room.
@MainActor
private func withSession(_ test: (SyncplayBridge, URL) async throws -> Void) async throws {
    let files = FileManager.default
    let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let bin = root.appendingPathComponent(".venv/bin")
    try files.createDirectory(at: bin, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: root) }
    try files.createSymbolicLink(atPath: bin.appendingPathComponent("python").path,
                                 withDestinationPath: "/bin/sh")
    let script = """
    echo start >> events
    echo '{"type":"connection_state","payload":{"connected":true}}'
    while read -r command; do
        echo "$command" >> commands
    done
    sleep 0.1
    echo stopped >> events
    """
    try script.write(to: root.appendingPathComponent("syncplayClient.py"), atomically: true, encoding: .utf8)
    let bridge = SyncplayBridge(repoRoot: root.path)
    do {
        try await test(bridge, root)
    } catch {
        await bridge.stop()?.value
        throw error
    }
    await bridge.stop()?.value
}

@MainActor
private func waitForConnection(_ bridge: SyncplayBridge) async throws {
    for _ in 0..<150 {
        if bridge.isConnected { return }
        try await Task.sleep(for: .milliseconds(20))
    }
    try #require(bridge.isConnected)
}

private func events(_ root: URL) throws -> [String] {
    try String(contentsOf: root.appendingPathComponent("events"), encoding: .utf8)
        .components(separatedBy: .newlines).filter { !$0.isEmpty }
}

@MainActor
@Test func onlyLastWindowDisconnectsAndWaitsForCleanup() async throws {
    try await withSession { bridge, root in
        let first = UUID(), second = UUID()
        bridge.openWindow(first)
        bridge.openWindow(first)
        bridge.openWindow(second)
        try await waitForConnection(bridge)
        bridge.closeWindow(first)
        bridge.closeWindow(first)
        bridge.closeWindow(UUID())
        #expect(bridge.isConnected)
        bridge.closeWindow(second)
        #expect(!bridge.isConnected)
        await bridge.stop()?.value
        #expect(try events(root) == ["start", "stopped"])
    }
}

@MainActor
@Test func overlappingQuitAndCloseShareOneDisconnect() async throws {
    try await withSession { bridge, root in
        let id = UUID()
        bridge.openWindow(id)
        try await waitForConnection(bridge)
        bridge.isReady = true
        bridge.handleEventLine(#"{"type":"playback_state","payload":{"paused":false}}"#)
        let quit = try #require(bridge.stop())
        bridge.closeWindow(id)
        #expect(bridge.stop() == quit)
        await quit.value
        #expect(!bridge.isReady && !bridge.isConnected && bridge.isPaused)
        #expect(bridge.stop() == nil)
        let commands = try String(contentsOf: root.appendingPathComponent("commands"), encoding: .utf8)
        let lines = commands.split(separator: "\n")
        #expect(lines.count == 1)
        let command = try JSONSerialization.jsonObject(with: Data(commands.utf8)) as? [String: Any]
        #expect(command?["action"] as? String == "disconnect")
    }
}

@MainActor
@Test func reopeningWaitsForOldSessionToExit() async throws {
    try await withSession { bridge, root in
        let first = UUID(), next = UUID()
        bridge.openWindow(first)
        try await waitForConnection(bridge)
        bridge.closeWindow(first)
        bridge.openWindow(next)
        try await waitForConnection(bridge)
        #expect(try events(root) == ["start", "stopped", "start"])
        bridge.closeWindow(next)
        await bridge.stop()?.value
        #expect(try events(root) == ["start", "stopped", "start", "stopped"])
    }
}

@MainActor
@Test func closingBeforeStartupDoesNotLaunchCore() async throws {
    try await withSession { bridge, root in
        let id = UUID()
        bridge.openWindow(id)
        bridge.closeWindow(id)
        try await Task.sleep(for: .milliseconds(100))
        #expect(bridge.stop() == nil)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("events").path))
    }
}
