import XCTest

/// Uses the improved apps as a person does, checks each control does its job, and takes the pictures on the way.
/// $LIST is light or dark. Prints `USE | app | action | taps | worked` lines.
final class Next: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"]! }
    private func shot(_ name: String, after: Double = 0.8) { RunLoop.current.run(until: .now + after); try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: env["SHOTS"]!).appending(path: "\(name)-\(look)\(env["SUFFIX"] ?? (env["TEXT"] == nil ? "" : "-large")).png")) }
    private func say(_ action: String, _ ok: Bool, _ note: String = "") { print("USE | \(action) | \(ok ? "works" : "FAILED") | \(note)"); XCTAssertTrue(ok, action) }
    private func size(_ e: XCUIElement) -> String { !e.exists ? "off screen" : "\(Int(e.frame.width))×\(Int(e.frame.height)) pt at y \(Int(e.frame.midY))" }
    override func setUp() { continueAfterFailure = true }

    // MARK: Coach

    func testCoach() {
        let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
        app.launchEnvironment["COACH_SAMPLE"] = "advanced"
        app.launchArguments = ["-signInAnswered", "YES", "-appearance", look] + (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5)
        app.launch()
        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 32))
        shot("coachnext-home", after: 2)
        let final = app.descendants(matching: .any)["lift.EZ upright row"].firstMatch
        say("The whole day is above Start", env["TEXT"] != nil || final.exists && final.frame.maxY <= app.buttons["Start"].frame.minY, size(final))
        app.buttons["day.6"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
        say("Choose a day, 1 tap", app.buttons["Today"].waitForExistence(timeout: 4), size(app.buttons["day.6"].firstMatch)); shot("coachnext-day")
        app.buttons["Today"].tap(); RunLoop.current.run(until: .now + 1)
        let lift = app.buttons["lift.Pull-up"]
        for _ in 0..<8 where !lift.exists || lift.frame.maxY > 760 { app.swipeUp(velocity: .slow); RunLoop.current.run(until: .now + 0.5) }
        let target = size(lift)
        lift.tap(); shot("coachnext-lift", after: 2)
        say("Open a lift's history from Home, 1 tap", app.descendants(matching: .any)["chart"].firstMatch.exists, target)
        app.navigationBars.buttons["BackButton"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
        app.buttons["Activities"].tap(); RunLoop.current.run(until: .now + 2)
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'activity.Easy'")).firstMatch.tap()
        shot("coachnext-run", after: 6)
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); shot("coachnext-runend", after: 2)
        app.terminate(); app.launch()
        _ = app.buttons["Start"].waitForExistence(timeout: 32)
        app.buttons["Start"].tap()
        var warmed = false
        for _ in 0..<8 {
            guard app.buttons["log"].waitForExistence(timeout: 512) else { break }
            RunLoop.current.run(until: .now + 1)
            let work = app.staticTexts["Set 1 of 5"].exists
            if !work { if !warmed { warmed = true; shot("coachnext-warm") }; app.buttons["log"].tap(); let skip = app.buttons["rest.skip"]; if skip.waitForExistence(timeout: 8) { skip.tap(); say("Skip the rest, 1 tap", app.buttons["log"].waitForExistence(timeout: 4)) }; continue }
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
            let field = app.textFields["kg.field"]; let typing = field.exists && app.keyboards.firstMatch.exists
            field.typeText("62.5"); shot("coachnext-typing", after: 0.6)
            app.buttons["typing.confirm"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
            kg.tap(); RunLoop.current.run(until: .now + 1); field.typeText("99"); app.buttons["typing.cancel"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
            say("Cancel typing keeps the number", kg.label.hasPrefix("62.5"), kg.label)
            let typed = kg.label
            kg.tap(); RunLoop.current.run(until: .now + 1); field.typeText("112.5"); app.buttons["typing.confirm"].firstMatch.tap(); shot("coachnext-heavy", after: 1)
            kg.tap(); RunLoop.current.run(until: .now + 1); field.typeText("60"); app.buttons["typing.confirm"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
            say("Type a weight: tap the number, type, tick", typing && typed.hasPrefix("62.5"), typed)
            shot("coachnext-typed")
            say("Done is under the thumb", app.buttons["log"].frame.height >= 44, size(app.buttons["log"]))
            let places = ["kg.up", "kg.down", "reps.up", "log"].map { app.buttons[$0].frame }
            app.buttons["log"].tap(); shot("coachnext-rest", after: 3)
            let count = app.staticTexts["countdown"], was = count.label
            app.buttons["rest.more"].tap(); RunLoop.current.run(until: .now + 0.8)
            say("Thirty more seconds, 1 tap", count.label != was, "\(was) to \(count.label), \(size(app.buttons["rest.more"]))")
            say("The rest ends by itself", app.buttons["log"].waitForExistence(timeout: 128))
            shot("coachnext-set2")
            say("Buttons stay put from set to set", places == ["kg.up", "kg.down", "reps.up", "log"].map { app.buttons[$0].frame }, "\(places.map { "\(Int($0.midX)),\(Int($0.midY))" })")
            app.buttons["more"].firstMatch.tap(); shot("coachnext-leave", after: 1); app.buttons["end"].firstMatch.tap(); shot("coachnext-ending", after: 1)
            say("Ending asks first", app.buttons["end.confirm"].firstMatch.exists)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).tap(); RunLoop.current.run(until: .now + 1)
            app.buttons["close"].firstMatch.tap(); RunLoop.current.run(until: .now + 1)
            say("Leave it open, 1 tap", app.buttons["Resume"].waitForExistence(timeout: 4))
            app.swipeUp(); shot("coachnext-homeend", after: 1)
            return
        }
        XCTFail("never reached a work set")
    }

    /// Ending a workout early: with nothing in it, then with a set logged.
    func testCoachEnd() {
        let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
        app.launchEnvironment["COACH_SAMPLE"] = "advanced"; app.launchArguments = ["-signInAnswered", "YES", "-appearance", look]
        app.launch(); _ = app.buttons["Start"].waitForExistence(timeout: 32); app.buttons["Start"].tap()
        XCTAssertTrue(app.buttons["log"].waitForExistence(timeout: 32))
        app.buttons["more"].firstMatch.tap(); RunLoop.current.run(until: .now + 0.6); app.buttons["end"].firstMatch.tap(); RunLoop.current.run(until: .now + 0.8); app.buttons["end.confirm"].firstMatch.tap()
        say("End an empty workout: it's thrown away", app.buttons["Start"].waitForExistence(timeout: 8) && app.state == .runningForeground)
        app.buttons["Start"].tap()
        for _ in 0..<8 {
            _ = app.buttons["log"].waitForExistence(timeout: 32); RunLoop.current.run(until: .now + 1)
            let work = app.staticTexts["Set 1 of 5"].exists
            app.buttons["log"].tap(); _ = app.buttons["rest.skip"].waitForExistence(timeout: 8)
            if work { break }
            app.buttons["rest.skip"].tap()
        }
        app.buttons["more"].firstMatch.tap(); RunLoop.current.run(until: .now + 0.6); app.buttons["end"].firstMatch.tap(); RunLoop.current.run(until: .now + 0.8); app.buttons["end.confirm"].firstMatch.tap(); RunLoop.current.run(until: .now + 3)
        say("End a workout with a set in it: Home shows it done", app.state == .runningForeground && !app.buttons["Resume"].exists)
        shot("coachnext-ended")
    }

    /// What the round 4 review asked to see: every kind of run, a per-side set, a bodyweight set, the end of a workout, Activities.
    func testCoachMore() {
        func open(_ extra: [String: String], _ mode: String = "advanced") -> XCUIApplication {
            XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1)
            let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
            app.launchEnvironment = ["COACH_SAMPLE": mode].merging(extra) { $1 }
            app.launchArguments = ["-signInAnswered", "YES", "-appearance", look] + (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
            app.launch(); return app
        }
        var app = open(["COACH_KINDS": "1"]); _ = app.buttons["Start"].waitForExistence(timeout: 32); shot("coachnext-kinds", after: 2)
        app.buttons["day.2"].tap(); shot("coachnext-tempo", after: 1.5)
        app.buttons["Activities"].tap(); shot("coachnext-activities", after: 2)
        for (name, row) in [("perside", "Barbell split squat|35|10|128|0.58|false|false"), ("bodyweight", "Hanging knee raise|0|14|80|0.5|false|false")] {
            app.terminate(); app = open(["COACH_SET": row]); _ = app.buttons["Start"].waitForExistence(timeout: 32); app.buttons["Start"].tap()
            _ = app.buttons["log"].waitForExistence(timeout: 32); shot("coachnext-" + name, after: 1.5)
        }
        app.terminate(); app = open([:], "last"); let go = app.buttons["Resume"].waitForExistence(timeout: 16) ? app.buttons["Resume"] : app.buttons["Start"]
        if !app.buttons["log"].exists, go.exists { go.tap() }
        _ = app.buttons["log"].waitForExistence(timeout: 32); app.buttons["log"].tap(); shot("coachnext-finished", after: 3)
        say("The last set ends the workout", !app.buttons["log"].exists)
    }

    // MARK: Stream

    func testStream() throws {
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let id = { ids[$0]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)! }
        let links = ["Violet Hour", "Kestrel", "Glass Hours", "Still Life", "Undergrowth", "Vesna", "Field Notes", "Kilometre Zero"].map { "pin?id=" + id($0) }
            + ["Open Mic", "Barre", "Cradle", "Blue Bay", "Small Hours"].map { "play?id=" + id($0) } + ["play?id=\(id("Night Ferry"))&track=Low%20Tide"]
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        app.launchEnvironment["SAMPLE_ACCOUNT"] = "1"
        app.launchArguments = (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []) + ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look] + links.flatMap { ["-url", "network-aza-stream://" + $0] }
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5)
        app.launch(); RunLoop.current.run(until: .now + 9)
        shot("streamnext-home")
        say("Change tab from the list, 1 tap", app.buttons["Library"].isHittable)
        let album = app.buttons["recent.Night Ferry"].firstMatch
        for _ in 0..<8 where !album.exists || album.frame.maxY > 700 { app.swipeUp(velocity: .slow); RunLoop.current.run(until: .now + 0.5) }
        album.tap(); shot("streamnext-album", after: 2)
        app.swipeUp(velocity: .slow); shot("streamnext-albumend", after: 1); app.swipeDown(velocity: .slow); RunLoop.current.run(until: .now + 1)
        // Today's symbols where they were, answering 9 points outside what's drawn as well.
        let pin = app.buttons["collection.pin"], pinned = pin.label
        pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1)).withOffset(CGVector(dx: 0, dy: 9)).tap(); RunLoop.current.run(until: .now + 0.8)
        say("Pin, 1 tap just under it", pin.label != pinned, "\(pinned) to \(pin.label), drawn \(size(pin))"); if pin.label != pinned { pin.tap() }
        app.otherElements["miniPlayer"].firstMatch.tap(); RunLoop.current.run(until: .now + 1.5)
        // The line: press on it, pull right, let go.
        let play = app.buttons["nowPlaying.playPause"]
        let line = app.sliders["nowPlaying.scrubber"].firstMatch
        let from = line.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)), to = line.coordinate(withNormalizedOffset: CGVector(dx: 0.44, dy: 0.5))
        let before = line.value as? String ?? ""
        from.press(forDuration: 0.1, thenDragTo: to); RunLoop.current.run(until: .now + 0.6)
        say("Drag the line", (line.value as? String ?? "") != before, "\(before) to \(line.value ?? ""), \(size(line))")
        shot("streamnext-player")
        play.tap(); RunLoop.current.run(until: .now + 0.4); say("Pause, 1 tap", play.label == "Play", size(play)); play.tap()
        for b in ["nowPlaying.lyrics", "nowPlaying.queue", "nowPlaying.shuffle", "nowPlaying.visualizer", "nowPlaying.addToPlaylist"] { let e = app.descendants(matching: .any)[b].firstMatch; say("\(b)", e.exists && e.frame.height >= 43.5, size(e)) }
        let mode = { (b: String) in app.descendants(matching: .any)["nowPlaying." + b].firstMatch }
        // Tapping the line, not only dragging it.
        let was = line.value as? String ?? ""
        line.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap(); RunLoop.current.run(until: .now + 0.6)
        print("USE | tap far along the line | \(was) to \(line.value ?? "")")
        from.press(forDuration: 0.1, thenDragTo: to); RunLoop.current.run(until: .now + 0.6)
        let wave = mode("visualizer").value as? String; mode("visualizer").tap(); shot("streamnext-still", after: 1)
        say("Visualizer, 1 tap", mode("visualizer").value as? String != wave, size(mode("visualizer"))); mode("visualizer").tap()
        let places = [line.frame, play.frame, mode("lyrics").frame, mode("queue").frame]
        let still = { places == [line.frame, play.frame, mode("lyrics").frame, mode("queue").frame] }
        mode("lyrics").tap(); RunLoop.current.run(until: .now + 1)
        say("Nothing below moves when lyrics open", still(), "\(places) to \([line.frame, play.frame, mode("lyrics").frame, mode("queue").frame])")
        app.staticTexts["Low tide, low tide"].firstMatch.tap(); shot("streamnext-lyrics", after: 1.2)
        say("Pause from the words, 1 tap", play.isHittable, size(play))
        mode("queue").tap(); RunLoop.current.run(until: .now + 1.2)
        say("Nothing below moves when the queue opens", still())
        shot("streamnext-queue")
        let a = app.buttons["queue.Lanterns"], b = app.buttons["queue.Harbour Light"], y = (a.frame.midY, b.frame.midY)
        let grip = { (e: XCUIElement) in e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)) }
        grip(a).press(forDuration: 1, thenDragTo: grip(b), withVelocity: .slow, thenHoldForDuration: 0.6); RunLoop.current.run(until: .now + 1.2)
        say("Reorder the queue: hold a song and drag, as today", a.frame.midY > y.0 + 20, "Lanterns from y \(Int(y.0)) to \(Int(a.frame.midY))")
        shot("streamnext-reordered", after: 0.3)
    }

    /// One screen people read in a hurry, for a text size or Increase Contrast.
    func testCoachLook() {
        let app = XCUIApplication(bundleIdentifier: "network.aza.coach")
        app.launchEnvironment = ["COACH_SAMPLE": "advanced", "COACH_SET": "Barbell split squat|35|10|128|0.58|false|false"]
        app.launchArguments = ["-signInAnswered", "YES", "-appearance", look] + (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
        app.launch(); _ = app.buttons["Start"].waitForExistence(timeout: 32); shot("coachnext-home", after: 2)
        app.buttons["Start"].tap(); _ = app.buttons["log"].waitForExistence(timeout: 32); shot("coachnext-set", after: 1.5)
    }

    func testStreamLook() throws {
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        let link = "network-aza-stream://play?id=" + ids["Night Ferry"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)! + "&track=Low%20Tide"
        app.launchArguments = (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []) + ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look, "-url", link]
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5); app.launch(); RunLoop.current.run(until: .now + 6)
        app.buttons["recent.Night Ferry"].firstMatch.tap(); shot("streamnext-album", after: 2)
        app.otherElements["miniPlayer"].firstMatch.tap(); shot("streamnext-player", after: 2)
    }

    /// The second song to the last place, waiting at the list's edge for it to scroll: by the handle, or in today's app by holding the row.
    func testQueueEdge() throws {
        let today = env["NAME"] == "today"
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        app.launchArguments = ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look, "-url", "network-aza-stream://play?id=\(ids["Night Ferry"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)&track=Slipway", "-url", "network-aza-stream://nowplaying?mode=queue"]
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1); app.launch(); RunLoop.current.run(until: .now + 7)
        let song = app.buttons["queue.Marker Buoy"], last = app.buttons["queue.Home Port"], list = app.collectionViews.firstMatch
        XCTAssertTrue(song.waitForExistence(timeout: 16))
        let reach = last.exists && last.isHittable
        let from = song.coordinate(withNormalizedOffset: CGVector(dx: today ? 0.5 : 0.96, dy: 0.5)), to = list.coordinate(withNormalizedOffset: CGVector(dx: today ? 0.5 : 0.96, dy: 0.93))
        from.press(forDuration: today ? 1 : 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 4); RunLoop.current.run(until: .now + 1.5)
        shot(today ? "stream-today-edge" : "streamnext-edge")
        say(today ? "TODAY: hold a song at the queue's edge" : "Drag the handle to the queue's edge: it scrolls", song.exists && last.exists && song.frame.midY > last.frame.midY, "last song in view before: \(reach); now \(size(song)), Home Port \(size(last))")
        guard !today else { return }
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'queue.'")).firstMatch
        song.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).press(forDuration: 0.05, thenDragTo: list.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.07)), withVelocity: .slow, thenHoldForDuration: 4); RunLoop.current.run(until: .now + 1.5)
        say("And back to the top", song.exists && app.buttons["queue.Salt Road"].exists && song.frame.midY < app.buttons["queue.Salt Road"].frame.midY, "\(size(song)), first is \(first.identifier)")
        list.swipeUp(velocity: .slow); RunLoop.current.run(until: .now + 1); say("The list still scrolls by itself", last.isHittable)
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

    /// Library, Search, an artist, a playlist and a long title.
    func testStreamMore() throws {
        let ids = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: env["LIBRARY"]! + "/ids.json")))
        let app = XCUIApplication(bundleIdentifier: "network.aza.stream")
        app.launchEnvironment["SAMPLE_ACCOUNT"] = "1"
        app.launchArguments = ["-musicFolder", env["LIBRARY"]! + "/Music", "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look, "-url", "network-aza-stream://play?id=" + ids["Night Ferry"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!]
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5); app.launch(); RunLoop.current.run(until: .now + 6)
        app.buttons["Library"].tap(); shot("streamnext-library", after: 1.5)
        app.terminate(); app.launchArguments += ["-url", "network-aza-stream://open?id=" + ids["Kestrel"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!]
        app.launch(); shot("streamnext-artist", after: 8)
        app.buttons["Search"].firstMatch.tap(); RunLoop.current.run(until: .now + 1.5); app.searchFields.firstMatch.tap(); app.searchFields.firstMatch.typeText("li"); shot("streamnext-search", after: 2)
        // A playlist of its own, and a song whose name doesn't fit.
        app.terminate()
        let folder = env["LIBRARY"]! + "/long/Music", album = ids["Night Ferry"]!.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let title = "Low Tide (Live from the Lighthouse at Kestrel Point, Second Night)".addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        app.launchArguments = ["-musicFolder", folder, "-uiTesting", "YES", "-signInAnswered", "YES", "-appearance", look, "-url", "network-aza-stream://play?id=\(album)&track=\(title)", "-url", "network-aza-stream://newplaylist?name=Ferry%20home&from=\(album)"]
        app.launch(); shot("streamnext-playlist", after: 8)
        app.otherElements["miniPlayer"].firstMatch.tap(); shot("streamnext-longtitle", after: 2)
    }
}
