import Foundation
import Testing
@testable import SyncplayMac

@MainActor
@Test func bridgeComputesRoomsAndCurrentRoomUsers() {
    let bridge = SyncplayBridge()
    bridge.roomName = "MovieNight"
    bridge.users = [
        SyncplayUserItem(username: "Alice", room: "MovieNight", ready: true, isController: true, file: "film.mkv", duration: 120.0),
        SyncplayUserItem(username: "Bob", room: "Lobby", ready: false, isController: false, file: nil, duration: nil),
    ]

    #expect(bridge.rooms == ["Lobby", "MovieNight"])
    #expect(bridge.usersInCurrentRoom().map(\.username) == ["Alice"])
}

@Test func sessionSheetValidation() {
    #expect(SessionSheet.stream.accepts("https://example.org/movie"))
    #expect(SessionSheet.stream.accepts("rtsp://example.org/live"))
    #expect(!SessionSheet.stream.accepts("not a URL"))
    #expect(!SessionSheet.stream.accepts("file:///tmp/movie"))
    #expect(!SessionSheet.room.accepts(""))
    #expect(SessionSheet.room.accepts("Movie Night"))
}

@Test func chatSeparatesSenderFromActivity() {
    let message = SyncplayMessageItem(text: "<Sam Lee> One > two", isMotd: false)
    #expect(message.chat?.author == "Sam Lee")
    #expect(message.chat?.body == "One > two")
    #expect(SyncplayMessageItem(text: "Joined room", isMotd: false).chat == nil)
    #expect(SyncplayMessageItem(text: "<Server> Welcome", isMotd: true).chat == nil)
}

@MainActor
@Test func playbackButtonFollowsPlayer() {
    let bridge = SyncplayBridge()
    bridge.isConnected = true
    #expect(bridge.playbackTitle == "Play")
    bridge.handleEventLine(#"{"type":"playback_state","payload":{"paused":false}}"#)
    #expect(bridge.playbackTitle == "Pause")
    bridge.handleEventLine(#"{"type":"playback_state","payload":{"paused":true}}"#)
    #expect(bridge.playbackSymbol == "play.fill")
}
