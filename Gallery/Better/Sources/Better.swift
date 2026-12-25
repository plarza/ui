import SwiftUI

@main struct Better: App {
    var body: some Scene { WindowGroup { Sketch(name: UserDefaults.standard.string(forKey: "screen") ?? "stream-home") } }
}

struct Sketch: View {
    let name: String
    var body: some View {
        switch name {
        case "stream-home": StreamHome()
        case "stream-album": StreamAlbum()
        case "stream-swiping": StreamAlbum(swipe: 136)
        case "stream-swipe": StreamSwipe()
        case "stream-player": StreamPlayer(mode: .cover)
        case "stream-lyrics": StreamPlayer(mode: .lyrics)
        case "stream-queue": StreamPlayer(mode: .queue)
        case "timeline-day": TimelineSketch(page: .day)
        case "timeline-calendar": TimelineSketch(page: .calendar)
        case "timeline-week": TimelineSketch(page: .week)
        case "timeline-replay": TimelineSketch(page: .replay)
        case "mail-inbox": MailInbox()
        case "mail-message": MailMessage()
        case "mail-reply": MailMessage(writing: true)
        case "chat-list": ChatList()
        case "chat-room": ChatRoom()
        case "chat-held": ChatRoom(menu: true)
        default: Text(name)
        }
    }
}

/// A picture from the scratch folder on this Mac.
func art(_ path: String) -> Image { UIImage(contentsOfFile: (ProcessInfo.processInfo.environment["ART"] ?? "") + "/covers/" + path + ".jpg").map(Image.init(uiImage:)) ?? Image(systemName: "photo") }

extension View {
    func cell() -> some View { frame(width: 44, height: 44).contentShape(.rect) }
}
