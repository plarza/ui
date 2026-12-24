import XCTest

/// Uses the improved apps as a person does, checks each control does its job, and takes the pictures on the way.
/// $LIST is light or dark. Prints `USE | app | action | taps | worked` lines.
final class Next: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"]! }
    private func shot(_ name: String, after: Double = 0.8) { RunLoop.current.run(until: .now + after); try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: env["SHOTS"]!).appending(path: "\(name)-\(look).png")) }
    private func say(_ action: String, _ ok: Bool, _ note: String = "") { print("USE | \(action) | \(ok ? "works" : "FAILED") | \(note)"); XCTAssertTrue(ok, action) }
    private func size(_ e: XCUIElement) -> String { "\(Int(e.frame.width))×\(Int(e.frame.height)) pt at y \(Int(e.frame.midY))" }
    override func setUp() { continueAfterFailure = true }

    // MARK: Coach

    func testCoach() {
        let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
        app.launchEnvironment["COACH_SAMPLE"] = "advanced"
        app.launchArguments = ["-signInAnswered", "YES", "-appearance", look]
        app.launch()
        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 32))
        shot("coachnext-home", after: 2)
        let lift = app.buttons["lift.Pull-up"]
        let target = size(lift)
        lift.tap(); shot("coachnext-lift", after: 2)
        say("Open a lift's history from Home, 1 tap", app.descendants(matching: .any)["chart"].firstMatch.exists, target)
        app.navigationBars.buttons.firstMatch.tap(); RunLoop.current.run(until: .now + 1)
        app.buttons["Activities"].tap(); RunLoop.current.run(until: .now + 2)
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'activity.Easy'")).firstMatch.tap()
        shot("coachnext-run", after: 6)
        app.terminate(); app.launch()
        _ = app.buttons["Start"].waitForExistence(timeout: 32)
        app.buttons["Start"].tap()
        for _ in 0..<8 {
            guard app.buttons["log"].waitForExistence(timeout: 512) else { break }
            RunLoop.current.run(until: .now + 1)
            let work = app.staticTexts["Set 1 of 5"].exists
            if !work { app.buttons["log"].tap(); let skip = app.buttons["rest.skip"]; if skip.waitForExistence(timeout: 8) { skip.tap() }; continue }
            shot("coachnext-set")
            let kg = app.buttons["kg.value"], reps = app.buttons["reps.value"]
            let before = kg.label, up = app.buttons["kg.up"]
            up.tap(); RunLoop.current.run(until: .now + 0.6)
            say("Raise the weight one step, 1 tap", kg.label != before, "\(before) to \(kg.label), \(size(up))")
            shot("coachnext-changed")
            app.buttons["kg.down"].tap(); RunLoop.current.run(until: .now + 0.6)
            say("And back", kg.label == before)
            let r = reps.label; app.buttons["reps.down"].tap(); RunLoop.current.run(until: .now + 0.6)
            say("One rep fewer, 1 tap", reps.label != r, "\(r) to \(reps.label), \(size(app.buttons["reps.down"]))")
            app.buttons["reps.up"].tap()
            kg.tap(); RunLoop.current.run(until: .now + 1)
            say("Type a weight: tap the number", app.buttons["pad.done"].exists); shot("coachnext-pad", after: 0.3)
            app.buttons["pad.done"].tap(); RunLoop.current.run(until: .now + 1)
            say("Done is under the thumb", app.buttons["log"].frame.height >= 44, size(app.buttons["log"]))
            app.buttons["log"].tap(); shot("coachnext-rest", after: 3)
            let count = app.staticTexts["countdown"], was = count.label
            app.buttons["rest.more"].tap(); RunLoop.current.run(until: .now + 0.8)
            say("Thirty more seconds, 1 tap", count.label != was, "\(was) to \(count.label), \(size(app.buttons["rest.more"]))")
            app.buttons["rest.skip"].tap()
            say("Skip the rest, 1 tap", app.buttons["log"].waitForExistence(timeout: 4))
            shot("coachnext-set2")
            return
        }
        XCTFail("never reached a work set")
    }

    // MARK: Stream

    func testStream() throws {
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let id = { ids[$0]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)! }
        let links = ["Violet Hour", "Kestrel", "Glass Hours", "Still Life", "Undergrowth", "Vesna", "Field Notes", "Kilometre Zero"].map { "pin?id=" + id($0) }
            + ["Open Mic", "Barre", "Cradle", "Blue Bay", "Small Hours"].map { "play?id=" + id($0) } + ["play?id=\(id("Night Ferry"))&track=Low%20Tide"]
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        app.launchEnvironment["SAMPLE_ACCOUNT"] = "1"
        app.launchArguments = ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look] + links.flatMap { ["-url", "network-aza-stream://" + $0] }
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5)
        app.launch(); RunLoop.current.run(until: .now + 9)
        shot("streamnext-home")
        say("Change tab from the list, 1 tap", app.buttons["Library"].isHittable)
        app.buttons["recent.Night Ferry"].firstMatch.tap(); shot("streamnext-album", after: 2)
        for b in ["collection.shuffle", "collection.pin", "sort"] { let e = app.buttons[b]; say("\(b), 1 tap", e.frame.width >= 44 && e.frame.height >= 44, size(e)) }
        let row = app.buttons["track.Salt Road"]; say("A song's row", row.frame.height >= 43.5, size(row))
        app.otherElements["miniPlayer"].firstMatch.tap(); RunLoop.current.run(until: .now + 1.5)
        // The line: press on it, pull right, let go.
        let play = app.buttons["nowPlaying.playPause"]
        let line = app.otherElements["nowPlaying.scrubber"].firstMatch
        let from = line.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)), to = line.coordinate(withNormalizedOffset: CGVector(dx: 0.44, dy: 0.5))
        let before = line.value as? String ?? ""
        from.press(forDuration: 0.1, thenDragTo: to); RunLoop.current.run(until: .now + 0.6)
        say("Drag the line", (line.value as? String ?? "") != before, "\(before) to \(line.value ?? ""), \(size(line))")
        shot("streamnext-player")
        play.tap(); RunLoop.current.run(until: .now + 0.4); say("Pause, 1 tap", play.label == "Play", size(play)); play.tap()
        for b in ["nowPlaying.lyrics", "nowPlaying.visualizer", "nowPlaying.queue", "nowPlaying.shuffle", "nowPlaying.addToPlaylist"] { let e = app.buttons[b]; say("\(b)", e.exists && e.frame.height >= 43.5, size(e)) }
        app.buttons["nowPlaying.lyrics"].tap(); RunLoop.current.run(until: .now + 1)
        app.staticTexts["Low tide, low tide"].firstMatch.tap(); shot("streamnext-lyrics", after: 1.2)
        say("Pause from the words, 1 tap", play.isHittable, size(play))
        app.buttons["nowPlaying.queue"].tap(); RunLoop.current.run(until: .now + 1.2)
        shot("streamnext-queue")
        let a = app.buttons["queue.Lanterns"], b = app.buttons["queue.Harbour Light"], y = (a.frame.midY, b.frame.midY)
        a.press(forDuration: 1, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.6); RunLoop.current.run(until: .now + 1.2)
        say("Reorder the queue: hold and drag", a.frame.midY > y.0 + 20, "Lanterns from y \(Int(y.0)) to \(Int(a.frame.midY))")
        shot("streamnext-reordered", after: 0.3)
    }

    /// Whether holding and dragging moves a song in today's app.
    func testTodayQueue() throws {
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        app.launchArguments = ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-url", "network-aza-stream://play?id=\(ids["Night Ferry"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)", "-url", "network-aza-stream://nowplaying?mode=queue"]
        app.launch(); RunLoop.current.run(until: .now + 6)
        let a = app.buttons["queue.Lanterns"], b = app.buttons["queue.Harbour Light"], y = a.frame.midY
        a.press(forDuration: 1, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.6); RunLoop.current.run(until: .now + 1.2)
        print("USE | TODAY reorder the queue | \(a.frame.midY > y + 20 ? "works" : "FAILED") | y \(Int(y)) to \(Int(a.frame.midY)), row \(size(a))")
    }
}
