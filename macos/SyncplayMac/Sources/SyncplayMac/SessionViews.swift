import SwiftUI

struct ChatView: View {
    let bridge: SyncplayBridge
    @Binding var draft: String

    @FocusState private var composing: Bool
    private var canSend: Bool { bridge.isConnected && !message.isEmpty }
    private var message: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(bridge.messages) { item in
                        ChatRow(item: item)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .defaultScrollAnchor(.bottom)
            .overlay {
                if bridge.messages.isEmpty {
                    ContentUnavailableView("No Messages Yet", systemImage: "bubble.left.and.bubble.right",
                        description: Text("Messages and room activity will appear here."))
                }
            }
            HStack(spacing: 10) {
                TextField("Message " + bridge.roomName, text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .font(.system(size: 14))
                    .textFieldStyle(.plain)
                    .focused($composing)
                    .onSubmit(send)
                    .onKeyPress(.return, phases: .down) { press in
                        guard press.modifiers.isEmpty else { return .ignored }
                        send()
                        return .handled
                    }
                    .padding(.leading, 12)
                    .padding(.vertical, 6)
                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .disabled(!canSend)
                .accessibilityLabel("Send message")
                .help("Send message (Return)")
            }
            .padding(6)
            .glassEffect(.regular, in: .rect(cornerRadius: 23))
            .overlay {
                RoundedRectangle(cornerRadius: 23)
                    .strokeBorder(Color.accentColor.opacity(composing ? 0.5 : 0), lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 14)
        }
    }

    private func send() {
        guard bridge.isConnected, !message.isEmpty else { return }
        bridge.sendChat(message)
        draft = ""
        composing = true
    }
}

private struct ChatRow: View {
    @AppStorage("showChatAvatars") private var showAvatars = true
    @AppStorage("chatFontSize") private var fontSize = 14.0
    let item: SyncplayMessageItem

    var body: some View {
        if let chat = item.chat {
            HStack(alignment: .top, spacing: 10) {
                if showAvatars {
                    Text(String(chat.author.prefix(1)).uppercased())
                        .font(.headline)
                        .foregroundStyle(.tint)
                        .frame(width: 32, height: 32)
                        .background(.tint.opacity(0.14), in: Circle())
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(chat.author).font(.subheadline.weight(.semibold))
                    Text(chat.body)
                        .font(.system(size: fontSize))
                        .textSelection(.enabled)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.quaternary, in: .rect(cornerRadius: 15))
                }
            }
        } else {
            Text(item.text)
                .font(.callout).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity)
        }
    }
}

struct PlaylistView: View {
    let bridge: SyncplayBridge

    var body: some View {
        List {
            ForEach(Array(bridge.playlist.enumerated()), id: \.offset) { index, item in
                let current = item == bridge.currentPlaylistItem
                HStack(spacing: 10) {
                    Image(systemName: current ? "play.circle.fill" : "film")
                        .foregroundStyle(current ? Color.accentColor : .secondary)
                        .accessibilityLabel(current ? "Current item" : "Media")
                    Text(item).lineLimit(1).truncationMode(.middle).help(item)
                    Spacer()
                    Button("Play") { bridge.selectPlaylistItem(at: index) }
                    Menu("Actions", systemImage: "ellipsis.circle") {
                        actions(index)
                    }
                    .labelStyle(.iconOnly).menuIndicator(.hidden).fixedSize()
                }
                .buttonStyle(.borderless)
                .padding(.vertical, 5)
                .contextMenu { actions(index) }
            }
        }
        .listStyle(.inset)
        .overlay {
            if bridge.playlist.isEmpty {
                ContentUnavailableView {
                    Label("Playlist Is Empty", systemImage: "music.note.list")
                } description: {
                    Text("Add media to share with everyone in the room.")
                } actions: {
                    Button("Add Media…", action: add)
                }
            }
        }
        .toolbar {
            Button("Add to Playlist", systemImage: "plus", action: add).help("Add to playlist")
        }
    }

    private func add() { pickMediaFile(bridge.addToPlaylist) }

    @ViewBuilder private func actions(_ index: Int) -> some View {
        Button("Play") { bridge.selectPlaylistItem(at: index) }
        Divider()
        Button("Shuffle Remaining") { bridge.shufflePlaylist(entire: false) }
        Button("Shuffle Entire Playlist") { bridge.shufflePlaylist(entire: true) }
        Button("Undo Last Change", action: bridge.undoPlaylist)
        Divider()
        Button("Remove", role: .destructive) { bridge.removeFromPlaylist(at: index) }
    }
}

struct RoomsView: View {
    let bridge: SyncplayBridge
    @Binding var search: String
    let join: () -> Void

    var body: some View {
        let rooms = bridge.rooms.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }
        List(rooms, id: \.self) { room in
            HStack {
                Label(room, systemImage: "person.2").lineLimit(1)
                Spacer()
                if room == bridge.roomName {
                    Label("Current", systemImage: "checkmark").foregroundStyle(.secondary)
                } else {
                    Button("Join") { bridge.setRoom(room) }.buttonStyle(.borderless)
                }
            }
            .padding(.vertical, 5)
        }
        .listStyle(.inset)
        .overlay {
            if rooms.isEmpty {
                ContentUnavailableView {
                    Label("No Matching Rooms", systemImage: "magnifyingglass")
                } actions: {
                    Button("Join Room…", action: join)
                }
            }
        }
        .searchable(text: $search, prompt: "Filter rooms")
    }
}
