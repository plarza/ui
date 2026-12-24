import XCTest

/// Today's apps on the same invented content, for the left of every sheet. Installed beforehand; $SHOTS is where they go.
final class Today: XCTestCase {
    private var folder: URL { URL(filePath: ProcessInfo.processInfo.environment["SHOTS"]!) }
    override func setUp() { continueAfterFailure = true }

    /// One picture in light and one in dark, of whatever is on the screen.
    private func both(_ name: String, settle: Double = 2.5) {
        for look in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.appearance = look
            RunLoop.current.run(until: .now + settle)
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: "\(name)-\(look == .dark ? "dark" : "light").png"))
        }
    }

    func testStream() throws {
        let env = ProcessInfo.processInfo.environment
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let id = { ids[$0]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)! }
        let pins = ["Violet Hour", "Kestrel", "Glass Hours", "Still Life", "Undergrowth", "Vesna", "Field Notes", "Kilometre Zero"].map { "pin?id=" + id($0) }
        let recents = ["Open Mic", "Barre", "Cradle", "Blue Bay", "Small Hours"].map { "play?id=" + id($0) }
        let play = "play?id=\(id("Night Ferry"))&track=Low%20Tide"
        let screens = ["home": pins + recents + [play], "album": [play, "open?id=" + id("Night Ferry")], "player": [play, "nowplaying", "seek?ms=108000"],
                       "lyrics": [play, "nowplaying?mode=lyrics", "seek?ms=92000"], "queue": [play, "nowplaying?mode=queue", "seek?ms=108000"]]
        for name in ["home", "album", "player", "lyrics", "queue"] { for look in ["light", "dark"] {
            let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
            app.launchEnvironment["SAMPLE_ACCOUNT"] = "1"
            app.launchArguments = ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look] + screens[name]!.flatMap { ["-url", "network-aza-stream://" + $0] }
            app.launch()
            RunLoop.current.run(until: .now + (name == "home" ? 8 : 4))
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: "stream-today-\(name)-\(look).png"))
            app.terminate()
        } }
    }

    /// In the appearance the simulator is set to; $LIST names it.
    func testCoach() throws {
        let look = ProcessInfo.processInfo.environment["LIST"]!
        func shot(_ name: String, after: Double) { RunLoop.current.run(until: .now + after); try? XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: "coach-today-\(name)-\(look).png")) }
        let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
        app.launchEnvironment["COACH_SAMPLE"] = "advanced"
        app.launchArguments = ["-signInAnswered", "YES", "-appearance", look]
        app.launch()
        XCTAssertTrue(app.buttons["profile"].waitForExistence(timeout: 32))
        shot("home", after: 2)
        app.buttons["Activities"].tap(); RunLoop.current.run(until: .now + 2)
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'activity.Easy'")).firstMatch.tap()
        shot("run", after: 6)
        app.terminate(); app.launch()
        _ = app.buttons["profile"].waitForExistence(timeout: 32)
        app.buttons["profile"].tap(); RunLoop.current.run(until: .now + 1.5)
        let lift = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'record.'")).firstMatch
        for _ in 0..<6 where !lift.isHittable { app.swipeUp(velocity: .slow) }
        lift.tap(); shot("lift", after: 2)
        app.terminate(); app.launch()
        _ = app.buttons["Start"].waitForExistence(timeout: 32)
        app.buttons["Start"].tap()
        for _ in 0..<8 {
            guard app.buttons["log"].waitForExistence(timeout: 512) else { break }
            RunLoop.current.run(until: .now + 1)
            let work = app.staticTexts["Set 1 of 5"].exists
            if work { shot("set", after: 0.5) }
            app.buttons["log"].tap()
            if work { shot("rest", after: 3); return }
        }
    }
}
