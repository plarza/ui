import SwiftUI

/// `-app stream -design sleeve -screen home`
@MainActor func round2(_ design: String, _ screen: String) -> AnyView? {
    switch "\(design).\(screen)" {
    case "sleeve.home": AnyView(SleeveHome()); case "sleeve.album": AnyView(SleeveAlbum()); case "sleeve.player": AnyView(SleevePlayer()); case "sleeve.lyrics": AnyView(SleeveLyrics()); case "sleeve.queue": AnyView(SleeveQueue()); case "sleeve.mac": AnyView(SleeveMac())
    case "crate.home": AnyView(CrateHome()); case "crate.album": AnyView(CrateAlbum()); case "crate.player": AnyView(CratePlayer()); case "crate.lyrics": AnyView(CrateLyrics()); case "crate.queue": AnyView(CrateQueue()); case "crate.mac": AnyView(CrateMac())
    case "live.home": AnyView(LiveHome()); case "live.album": AnyView(LiveAlbum()); case "live.player": AnyView(LivePlayer()); case "live.lyrics": AnyView(LiveLyrics()); case "live.queue": AnyView(LiveQueue()); case "live.mac": AnyView(LiveMac())
    case "chat.home": AnyView(ChatList()); case "chat.room": AnyView(ChatRoom()); case "mail.home": AnyView(MailInbox()); case "mail.message": AnyView(MailRead()); case "aza.home": AnyView(AzaHome()); case "aza.app": AnyView(AzaApp2())
    case "anzi.learn": AnyView(AnziLearn()); case "anzi.stories": AnyView(AnziStories()); case "read.library": AnyView(ReadLibrary()); case "browser.mac": AnyView(BrowserStart()); case "browser.page": AnyView(BrowserPage()); case "spotlight.mac": AnyView(SpotlightCards())
    #if os(iOS)
    case "read.controls": AnyView(ReadPage()); case "timeline.day": AnyView(TimelineDay()); case "timeline.trip": AnyView(TimelineTrip())
    case "floor.home": AnyView(FloorToday()); case "floor.set": AnyView(FloorSet()); case "floor.rest": AnyView(FloorRest()); case "floor.lift": AnyView(FloorLift()); case "floor.run": AnyView(FloorRun())
    case "rack.home": AnyView(RackToday()); case "rack.set": AnyView(RackSet()); case "rack.rest": AnyView(RackRest()); case "rack.lift": AnyView(RackLift()); case "rack.run": AnyView(RackRun())
    case "ghost.home": AnyView(GhostToday()); case "ghost.set": AnyView(GhostSet()); case "ghost.rest": AnyView(GhostRest()); case "ghost.lift": AnyView(GhostLift()); case "ghost.run": AnyView(GhostRun())
    #endif
    default: nil
    }
}
/// Dark ground under the status bar, whatever the appearance.
let lightBar: Set<String> = ["sleeve.home", "sleeve.album", "sleeve.player", "sleeve.lyrics", "sleeve.queue"], darkBar: Set<String> = ["floor.rest"]
