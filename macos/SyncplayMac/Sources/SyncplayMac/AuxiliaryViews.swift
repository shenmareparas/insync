import SwiftUI

enum SessionSheet: String, Identifiable {
    case room = "Join Room"
    case stream = "Open Stream URL"

    var id: Self { self }
    var prompt: String {
        switch self {
        case .room: "Room name"
        case .stream: "https://…"
        }
    }
    var action: String {
        switch self {
        case .room: "Join"
        case .stream: "Open"
        }
    }

    func accepts(_ text: String) -> Bool {
        switch self {
        case .room: return !text.isEmpty
        case .stream:
            guard let url = URL(string: text), url.scheme != nil else { return false }
            return url.host != nil && !url.isFileURL
        }
    }
}

struct SessionSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @State private var input = ""
    let kind: SessionSheet
    let bridge: SyncplayBridge
    private var value: String { input.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(kind.rawValue).font(.headline)
            TextField(kind.prompt, text: $input)
                .focused($focused).onSubmit(submit)
            if !value.isEmpty && !kind.accepts(value) {
                Text("Enter a full stream URL.")
                    .foregroundStyle(.secondary).font(.callout)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(kind.action, action: submit)
                    .keyboardShortcut(.defaultAction).disabled(!kind.accepts(value))
            }
        }
        .padding(22).frame(width: 390)
        .onAppear { focused = true }
    }

    private func submit() {
        guard kind.accepts(value) else { return }
        switch kind {
        case .room: bridge.setRoom(value)
        case .stream: bridge.openURL(value)
        }
        dismiss()
    }
}
