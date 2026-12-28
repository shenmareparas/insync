import SwiftUI

@main
struct SyncplayMacApp: App {
    @NSApplicationDelegateAdaptor(SessionDelegate.self) private var session

    var body: some Scene {
        WindowGroup("InSync") {
            SessionWindow(bridge: session.bridge)
                .frame(minWidth: 780, minHeight: 500)
        }
        .defaultSize(width: 980, height: 660)
        .windowToolbarStyle(.unified)
        .commands {
            SidebarCommands()
            SessionCommands(bridge: session.bridge)
        }

        Settings {
            SettingsView()
        }
    }
}

@MainActor
final class SessionDelegate: NSObject, NSApplicationDelegate {
    let bridge = SyncplayBridge()

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let shutdown = bridge.stop() else { return .terminateNow }
        Task {
            await shutdown.value
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}

private struct SessionWindow: View {
    let bridge: SyncplayBridge
    @State private var id = UUID()

    var body: some View {
        MainWindowView(bridge: bridge)
            .onAppear { bridge.openWindow(id) }
            .onDisappear { bridge.closeWindow(id) }
    }
}

struct SessionControls {
    let selection: Binding<Destination?>
    let sheet: Binding<SessionSheet?>
}

extension FocusedValues {
    @Entry var sessionControls: SessionControls?
}

struct SessionCommands: Commands {
    let bridge: SyncplayBridge
    @FocusedValue(\.sessionControls) private var controls
    private var unavailable: Bool { controls == nil || !bridge.isConnected }

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Open Media…", systemImage: "folder") { pickMediaFile(bridge.openFile) }
                .keyboardShortcut("o")
                .disabled(unavailable)
            Button("Open Stream URL…", systemImage: "globe") { controls?.sheet.wrappedValue = .stream }
                .keyboardShortcut("u")
                .disabled(unavailable)
        }
        CommandGroup(after: .sidebar) {
            Divider()
            ForEach(Array(Destination.allCases.enumerated()), id: \.offset) { index, item in
                Button(item.rawValue, systemImage: item.symbol) { controls?.selection.wrappedValue = item }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))))
                    .disabled(controls == nil)
            }
        }
        CommandMenu("Session") {
            Button("Join Room…", systemImage: "person.badge.plus") { controls?.sheet.wrappedValue = .room }
                .keyboardShortcut("j")
                .disabled(unavailable)
            Button(bridge.isReady ? "Mark as Not Ready" : "Mark as Ready",
                   systemImage: bridge.isReady ? "circle" : "checkmark.circle", action: bridge.toggleReady)
                .keyboardShortcut("r").disabled(unavailable)
        }
        CommandMenu("Playback") {
            Button(bridge.playbackTitle, systemImage: bridge.playbackSymbol, action: bridge.togglePlayback)
                .keyboardShortcut("p", modifiers: [.command, .option])
                .disabled(unavailable)
        }
        CommandMenu("Playlist") {
            Button("Add Media…", systemImage: "plus") { pickMediaFile(bridge.addToPlaylist) }
                .keyboardShortcut("o", modifiers: [.command, .shift]).disabled(unavailable)
            Divider()
            Group {
                Button("Shuffle Remaining", systemImage: "shuffle") { bridge.shufflePlaylist(entire: false) }
                Button("Shuffle Entire Playlist", systemImage: "shuffle.circle") { bridge.shufflePlaylist(entire: true) }
            }
            .disabled(unavailable || bridge.playlist.count < 2)
            Button("Undo Last Change", systemImage: "arrow.uturn.backward", action: bridge.undoPlaylist)
                .disabled(unavailable)
        }
    }
}
