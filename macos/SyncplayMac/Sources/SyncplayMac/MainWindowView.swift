import AppKit
import SwiftUI

enum Destination: String, CaseIterable, Identifiable {
    case chat = "Chat & Activity"
    case playlist = "Shared Playlist"
    case rooms = "Rooms"

    var id: Self { self }
    var symbol: String {
        switch self {
        case .chat: "bubble.left.and.bubble.right"
        case .playlist: "music.note.list"
        case .rooms: "person.2"
        }
    }
}

struct MainWindowView: View {
    let bridge: SyncplayBridge
    @State private var selection: Destination? = .chat
    @State private var draft = ""
    @State private var search = ""
    @State private var sheet: SessionSheet?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Session") {
                    ForEach(Destination.allCases) { destination in
                        Label(destination.rawValue, systemImage: destination.symbol)
                            .symbolVariant(selection == destination ? .fill : .none)
                            .badge(destination == .playlist ? bridge.playlist.count :
                                   destination == .rooms ? bridge.rooms.count : 0)
                            .tag(destination)
                    }
                }
                let members = bridge.usersInCurrentRoom()
                if !members.isEmpty {
                    Section("Participants (\(members.count))") {
                        ForEach(members) { ParticipantRow(user: $0) }
                    }
                }
            }
            .listStyle(.sidebar)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Image(systemName: bridge.isConnected ? "network" : "wifi.slash")
                        .foregroundStyle(bridge.isConnected ? Color.accentColor : .secondary)
                    VStack(alignment: .leading) {
                        Text(bridge.roomName).fontWeight(.medium).lineLimit(1)
                        Text(bridge.isConnected ? "Connected" : "Offline")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    SettingsLink { Label("Settings", systemImage: "gearshape") }
                        .labelStyle(.iconOnly).buttonStyle(.borderless).help("Settings")
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 228, max: 300)
        } detail: {
            Group {
                switch selection ?? .chat {
                case .chat: ChatView(bridge: bridge, draft: $draft)
                case .playlist: PlaylistView(bridge: bridge)
                case .rooms: RoomsView(bridge: bridge, search: $search) { sheet = .room }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle((selection ?? .chat).rawValue)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(bridge.playbackTitle, systemImage: bridge.playbackSymbol, action: bridge.togglePlayback)
                        .help(bridge.playbackTitle)
                        .disabled(!bridge.isConnected)
                }
                ToolbarSpacer(.fixed, placement: .primaryAction)
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Button("Open File…", systemImage: "folder") { pickMediaFile(bridge.openFile) }
                        Button("Open Stream URL…", systemImage: "globe") { sheet = .stream }
                    } label: {
                        Label("Open Media", systemImage: "folder")
                    }
                    .help("Open a file or stream")
                    Button("Join Room", systemImage: "person.badge.plus") { sheet = .room }
                        .help("Join a room")
                }
                ToolbarSpacer(.fixed, placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    Button(action: bridge.toggleReady) {
                        Label(bridge.isReady ? "Ready" : "Not Ready",
                              systemImage: bridge.isReady ? "checkmark.circle.fill" : "circle")
                            .labelStyle(.titleAndIcon)
                    }
                    .tint(bridge.isReady ? .green : nil)
                    .help("Toggle readiness")
                    .disabled(!bridge.isConnected)
                }
            }
        }
        .focusedSceneValue(\.sessionControls, SessionControls(selection: $selection, sheet: $sheet))
        .sheet(item: $sheet) { SessionSheetView(kind: $0, bridge: bridge) }
    }
}

private struct ParticipantRow: View {
    let user: SyncplayUserItem

    var body: some View {
        HStack {
            Image(systemName: user.ready ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(user.ready ? Color.green : .secondary)
                .accessibilityLabel(user.ready ? "Ready" : "Not ready")
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(user.username)
                    if user.isController == true {
                        Image(systemName: "key.fill").font(.caption).accessibilityLabel("Controller")
                    }
                }
                if let file = user.file {
                    Text(file).font(.caption).foregroundStyle(.secondary).truncationMode(.middle)
                }
            }
            .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

@MainActor
func pickMediaFile(_ completion: (String) -> Void) {
    let panel = NSOpenPanel()
    if panel.runModal() == .OK, let url = panel.url { completion(url.path) }
}
