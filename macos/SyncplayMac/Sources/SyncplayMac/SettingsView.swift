import AppKit
import UniformTypeIdentifiers
import SwiftUI

struct SettingsView: View {
    @AppStorage("serverAddress") private var serverAddress = "syncplay.pl:8995"
    @AppStorage("username") private var username = ""
    @AppStorage("defaultRoom") private var defaultRoom = ""
    @AppStorage("playerPath") private var playerPath = "/Applications/IINA.app/Contents/MacOS/iina-cli"
    @AppStorage("enableSharedPlaylists") private var enableSharedPlaylists = true
    @AppStorage("pauseOnLeave") private var pauseOnLeave = false
    @AppStorage("unpauseIfAlreadyReady") private var unpauseIfAlreadyReady = false
    @AppStorage("slowOnDesync") private var slowOnDesync = true
    @AppStorage("rewindOnDesync") private var rewindOnDesync = true
    @AppStorage("chatInputEnabled") private var chatInputEnabled = true
    @AppStorage("showOSD") private var showOSD = true
    @AppStorage("filenamePrivacyMode") private var filenamePrivacyMode = "SendRaw"

    @AppStorage("showChatAvatars") private var showAvatars = true
    @AppStorage("chatFontSize") private var fontSize = 14.0
    @State private var selection: Category? = .connection
    @State private var choosingPlayer = false

    private enum Category: String, CaseIterable, Identifiable {
        case connection = "Connection", player = "Media Player", sync = "Playback & Sync"
        case chat = "Chat", privacy = "Privacy"

        var id: Self { self }
        var icon: (name: String, tint: Color) {
            switch self {
            case .connection: ("network", .blue)
            case .player: ("play.rectangle.fill", .pink)
            case .sync: ("arrow.triangle.2.circlepath", .indigo)
            case .chat: ("bubble.left.and.bubble.right.fill", .green)
            case .privacy: ("hand.raised.fill", .orange)
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(Category.allCases, selection: $selection) { category in
                Label {
                    Text(category.rawValue)
                } icon: {
                    Image(systemName: category.icon.name)
                        .resizable().scaledToFit()
                        .frame(width: 16, height: 16)
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(category.icon.tint.gradient, in: .rect(cornerRadius: 6))
                }
                .padding(.vertical, 3)
                .tag(category)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 195, max: 220)
        } detail: {
            Form {
                switch selection ?? .connection {
                case .connection: connection
                case .player: player
                case .sync: playback
                case .chat: chat
                case .privacy: privacy
                }
            }
            .formStyle(.grouped)
            .navigationTitle((selection ?? .connection).rawValue)
        }
        .frame(minWidth: 650, idealWidth: 710, minHeight: 400, idealHeight: 440)
    }

    private var connection: some View {
        Group {
            Section("Profile") {
                TextField("Display name", text: $username, prompt: Text("Your name"))
                TextField("Default room", text: $defaultRoom, prompt: Text("Room name"))
            }
            Section {
                TextField("Server address", text: $serverAddress, prompt: Text("Host:port"))
                LabeledContent("Public servers") {
                    Menu("Choose Server") {
                        ForEach(8995...8999, id: \.self) { port in
                            let address = "syncplay.pl:\(port)"
                            Button(address) { serverAddress = address }
                        }
                    }
                    .fixedSize()
                }
            } header: {
                Text("Server")
            } footer: {
                Text("Choose a public server or enter a custom address with its port.")
            }
        }
    }

    private var player: some View {
        Group {
            Section {
                TextField("Executable path", text: $playerPath)
                LabeledContent("Player") {
                    Text(URL(fileURLWithPath: playerPath).lastPathComponent).lineLimit(1)
                    Button("Browse…") { choosingPlayer = true }
                        .fileImporter(isPresented: $choosingPlayer, allowedContentTypes: [.item]) { result in
                            if let url = try? result.get() { playerPath = url.path }
                        }
                }
            } header: {
                Text("Media Player")
            } footer: {
                Text("Select the player executable, such as iina-cli or mpv.")
            }
            Section("Playlist") {
                Toggle("Enable shared playlists", isOn: $enableSharedPlaylists)
            }
        }
    }

    private var playback: some View {
        Group {
            Section("Playback") {
                Toggle("Pause when someone leaves", isOn: $pauseOnLeave)
                Toggle("Resume if already ready", isOn: $unpauseIfAlreadyReady)
            }
            Section("Synchronization") {
                Toggle("Slow down when ahead", isOn: $slowOnDesync)
                Toggle("Rewind when far ahead", isOn: $rewindOnDesync)
            }
        }
    }

    private var chat: some View {
        Group {
            Section("Conversation") {
                Toggle("Show participant initials", isOn: $showAvatars)
                Picker("Message size", selection: $fontSize) {
                    Text("Small").tag(12.0)
                    Text("Default").tag(14.0)
                    Text("Large").tag(17.0)
                }
                .pickerStyle(.segmented)
            }
            Section("Media Player") {
                Toggle("Enable chat input", isOn: $chatInputEnabled)
                Toggle("Show messages over video", isOn: $showOSD)
            }
        }
    }

    private var privacy: some View {
        Section {
            Picker("Filename sharing", selection: $filenamePrivacyMode) {
                Text("Share filename").tag("SendRaw")
                Text("Share hash only").tag("SendHashed")
                Text("Do not share").tag("DoNotSend")
            }
            .pickerStyle(.radioGroup)
        } header: {
            Text("Media Information")
        } footer: {
            Text("This preference concerns filenames only. File size and duration are separate.")
        }
    }
}
