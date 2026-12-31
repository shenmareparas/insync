import Foundation
import Observation

struct SyncplayUserItem: Identifiable, Codable, Hashable {
    var id: String { username }
    let username: String
    let room: String
    let ready: Bool
    let isController: Bool?
    let file: String?
    let duration: Double?
}

struct SyncplayMessageItem: Identifiable {
    let id = UUID()
    let text: String
    let isMotd: Bool

    // The core formats chat as "<username> message". Leave activity lines intact.
    var chat: (author: String, body: String)? {
        guard !isMotd, text.hasPrefix("<"), let end = text.range(of: "> "),
              end.lowerBound > text.index(after: text.startIndex) else { return nil }
        return (String(text[..<end.lowerBound].dropFirst()), String(text[end.upperBound...]))
    }
}

struct DiscoveredPlayer: Identifiable, Codable, Hashable {
    var id: String { path }
    let name: String
    let path: String
}

@MainActor
@Observable
final class SyncplayBridge {
    var roomName: String = "Lobby"
    var isReady: Bool = false
    var users: [SyncplayUserItem] = []
    var playlist: [String] = []
    var currentPlaylistItem: String?
    var messages: [SyncplayMessageItem] = []
    var isConnected = false {
        didSet { if !isConnected { isPaused = true } }
    }
    private(set) var isPaused = true
    var playbackTitle: String { isPaused ? "Play" : "Pause" }
    var playbackSymbol: String { isPaused ? "play.fill" : "pause.fill" }
    var discoveredPlayers: [DiscoveredPlayer] = []
    var publicServers: [String] = [
        "syncplay.pl:8995",
        "syncplay.pl:8996",
        "syncplay.pl:8997",
        "syncplay.pl:8998",
        "syncplay.pl:8999",
    ]

    private var process: Process?
    private var stdinPipe: Pipe?

    var rooms: [String] {
        let set = Set(users.map(\.room).filter { !$0.isEmpty } + [roomName])
        return set.sorted()
    }

    func usersInCurrentRoom() -> [SyncplayUserItem] {
        users.filter { $0.room == roomName || $0.room.isEmpty }
    }

    static var repositoryRoot: String {
        // The development bundle uses the Python environment from the checkout that built it.
        var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        while directory.path != "/" && !directory.path.isEmpty {
            if FileManager.default.fileExists(atPath: directory.appendingPathComponent("syncplayClient.py").path) {
                return directory.path
            }
            directory.deleteLastPathComponent()
        }
        return URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
    }

    private let repoRoot: String

    init(repoRoot: String = SyncplayBridge.repositoryRoot) {
        self.repoRoot = repoRoot
    }

    private var windows: Set<UUID> = []
    private var shutdown: Task<Void, Never>?

    func openWindow(_ id: UUID) {
        guard windows.insert(id).inserted else { return }
        Task {
            await shutdown?.value
            guard windows.contains(id) else { return }
            start()
        }
    }

    func closeWindow(_ id: UUID) {
        guard windows.remove(id) != nil, windows.isEmpty else { return }
        stop()
    }

    private func start() {
        guard process == nil else { return }
        let proc = Process()
        if let core = Bundle.main.resourceURL?.appendingPathComponent("core/insync-core"),
           FileManager.default.isExecutableFile(atPath: core.path) {
            proc.executableURL = core
            proc.arguments = ["--no-gui"]
            proc.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        } else {
            proc.executableURL = URL(fileURLWithPath: "\(repoRoot)/.venv/bin/python")
            proc.arguments = ["syncplayClient.py", "--no-gui"]
            proc.currentDirectoryURL = URL(fileURLWithPath: repoRoot)
        }
        var env = ProcessInfo.processInfo.environment
        env["SYNCPLAY_JSON_BRIDGE"] = "1"
        proc.environment = env

        let inPipe = Pipe()
        let outPipe = Pipe()
        proc.standardInput = inPipe
        proc.standardOutput = outPipe

        proc.terminationHandler = { [weak self] finished in
            Task { @MainActor in
                guard let self, self.process === finished else { return }
                self.process = nil
                self.stdinPipe = nil
                self.isConnected = false
                self.isReady = false
                if self.shutdown == nil && finished.terminationStatus != 0 {
                    self.messages.append(.init(text: "InSync stopped (exit code \(finished.terminationStatus)).", isMotd: false))
                }
            }
        }
        do {
            try proc.run()
            self.process = proc
            self.stdinPipe = inPipe
            // A pipe read can split a JSON event, including in the middle of a UTF-8 character.
            Task { @MainActor [weak self] in
                do {
                    for try await line in outPipe.fileHandleForReading.bytes.lines {
                        guard let self, self.process === proc else { return }
                        if self.shutdown == nil { self.handleEventLine(line) }
                    }
                } catch {
                    guard let self, self.process === proc else { return }
                    self.messages.append(.init(text: error.localizedDescription, isMotd: false))
                }
            }
        } catch {
            self.messages.append(SyncplayMessageItem(text: "Failed to start InSync core: \(error.localizedDescription)", isMotd: false))
        }
    }

    // Window close and application termination may request the same shutdown.
    @discardableResult
    func stop() -> Task<Void, Never>? {
        if let shutdown { return shutdown }
        guard let core = process else { return nil }
        sendCommand(action: "disconnect", payload: [:])
        try? stdinPipe?.fileHandleForWriting.close()
        stdinPipe = nil
        isConnected = false
        isReady = false
        let task = Task { @MainActor in
            // Let client.stop() close its own player and flush pending updates.
            let deadline = ContinuousClock.now + .seconds(5)
            while core.isRunning && ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(50))
            }
            if core.isRunning { core.terminate() }
            if process === core { process = nil }
            shutdown = nil
        }
        shutdown = task
        return task
    }

    func sendChat(_ text: String) {
        sendCommand(action: "send_chat", payload: ["text": text])
    }

    func toggleReady() {
        isReady.toggle()
        sendCommand(action: "set_ready", payload: ["ready": isReady])
    }

    func setRoom(_ room: String) {
        sendCommand(action: "set_room", payload: ["room": room])
    }

    func openFile(_ path: String) {
        sendCommand(action: "open_file", payload: ["path": path])
    }

    func openURL(_ url: String) {
        sendCommand(action: "open_url", payload: ["url": url])
    }

    func togglePlayback() {
        guard isConnected else { return }
        sendCommand(action: isPaused ? "play" : "pause", payload: [:])
    }

    func addToPlaylist(_ path: String) {
        sendCommand(action: "playlist_add", payload: ["path": path])
    }

    func removeFromPlaylist(at index: Int) {
        sendCommand(action: "playlist_remove", payload: ["index": index])
    }

    func selectPlaylistItem(at index: Int) {
        sendCommand(action: "playlist_select", payload: ["index": index])
    }

    func shufflePlaylist(entire: Bool) {
        sendCommand(action: "playlist_shuffle", payload: ["entire": entire])
    }

    func undoPlaylist() {
        sendCommand(action: "playlist_undo", payload: [:])
    }

    private func sendCommand(action: String, payload: [String: Any]) {
        guard let stdinPipe, process?.isRunning == true else { return }
        let obj: [String: Any] = ["action": action, "payload": payload]
        guard let data = try? JSONSerialization.data(withJSONObject: obj),
              var line = String(data: data, encoding: .utf8) else { return }
        line.append("\n")
        if let bytes = line.data(using: .utf8) {
            try? stdinPipe.fileHandleForWriting.write(contentsOf: bytes)
        }
    }

    func handleEventLine(_ line: String) {
        guard let data = line.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String,
              let payload = json["payload"] as? [String: Any] else { return }

        switch type {
        case "playback_state":
            if isConnected, let paused = payload["paused"] as? Bool { isPaused = paused }
        case "connection_state":
            isConnected = payload["connected"] as? Bool ?? false
            if !isConnected { isReady = false }
        case "message", "error":
            let text = payload["text"] as? String ?? ""
            let isMotd = payload["isMotd"] as? Bool ?? false
            messages.append(SyncplayMessageItem(text: text, isMotd: isMotd))
        case "room_updated":
            roomName = payload["room"] as? String ?? roomName
        case "userlist_updated":
            if let rawUsers = payload["users"] as? [[String: Any]],
               let usersData = try? JSONSerialization.data(withJSONObject: rawUsers),
               let decoded = try? JSONDecoder().decode([SyncplayUserItem].self, from: usersData) {
                users = decoded
            }
        case "playlist_updated":
            playlist = payload["items"] as? [String] ?? []
            currentPlaylistItem = payload["current"] as? String
        case "players_listed":
            if let rawPlayers = payload["players"] as? [[String: Any]],
               let playersData = try? JSONSerialization.data(withJSONObject: rawPlayers),
               let decoded = try? JSONDecoder().decode([DiscoveredPlayer].self, from: playersData) {
                discoveredPlayers = decoded
            }
        case "public_servers_listed":
            if let servers = payload["servers"] as? [String], !servers.isEmpty {
                publicServers = servers
            }
        default:
            break
        }
    }
}
