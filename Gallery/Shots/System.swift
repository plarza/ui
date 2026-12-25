import XCTest

/// The settings page, photographed and used. $LIST light or dark, $TEXT a text size, $OWN an accent.
final class SystemPage: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"] ?? "light" }
    private var app: XCUIApplication!
    private func wait(_ s: Double) { RunLoop.current.run(until: .now + s) }
    private func shot(_ name: String, after: Double = 0.8) {
        wait(after)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: env["SHOTS"]!).appending(path: "sys-\(name)-\(look)\(env["TEXT"] == nil ? "" : "-large").png"))
    }
    private func start(_ screen: String, account: String? = "Mira Osei|mira.example|9557a8a81f0c44d2b7e19a3c5d6e7f80", more: [String] = []) {
        continueAfterFailure = true
        XCUIDevice.shared.appearance = look == "dark" ? .dark : .light
        app = XCUIApplication(bundleIdentifier: "network.aza.ui.gallery")
        app.launchArguments = (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []) + ["-signInAnswered", "YES", "-screen", screen, "-appearance", "system"] + (env["OWN"].map { ["-own", $0, "-accent", $0] } ?? ["-accent", "FF375F", "-own", "FF375F"])
        if !more.isEmpty { app.launchArguments = app.launchArguments.dropLast(4) + more }
        if let account { app.launchEnvironment["SAMPLE_ACCOUNT"] = account }
        app.launch(); wait(1.5)
    }
    private func text(_ t: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", t)).firstMatch }

    func testPictures() {
        start("front"); shot("front")
        app.buttons["profile"].firstMatch.tap(); shot("first", after: 1.2)
        app.swipeUp(); shot("first-end", after: 1.2)
        app.scrollViews.firstMatch.swipeDown(velocity: .fast); wait(1)
        text("Playback").tap(); shot("playback", after: 1)
        app.buttons["BackButton"].firstMatch.tap(); wait(0.8)
        text("You").tap(); shot("you", after: 1); text("Voice").tap(); shot("voice", after: 1)
        app.buttons["BackButton"].firstMatch.tap(); wait(0.6); app.buttons["BackButton"].firstMatch.tap(); wait(0.6)
        text("Services").tap(); wait(0.8); text("Spotify").tap(); shot("steps", after: 1)
        app.buttons["BackButton"].firstMatch.tap(); wait(0.6); app.buttons["BackButton"].firstMatch.tap(); wait(0.6)
        text("Browsing").tap(); shot("browsing", after: 1); text("Keep cookies from").tap(); shot("list", after: 1)
        app.buttons["BackButton"].firstMatch.tap(); wait(0.6); app.buttons["BackButton"].firstMatch.tap(); wait(0.6)
        let search = app.searchFields.firstMatch; search.tap(); search.typeText("so"); shot("search", after: 1)
    }
    func testSignedOut() { start("front", account: nil); app.buttons["profile"].firstMatch.tap(); shot("signed-out", after: 1.2) }

    func testStates() {
        start("states"); shot("states"); app.swipeUp(); wait(0.5); shot("states-2")
        app.scrollViews.firstMatch.swipeDown(velocity: .fast); wait(0.5); app.swipeUp(velocity: .slow); wait(0.4)
        app.switches["Mentions of me"].firstMatch.tap(); text("Rebuild the index").tap(); shot("refused", after: 1.6)
        app.swipeUp(); wait(0.5); text("Not now").tap(); shot("passing", after: 0.9); app.swipeUp(); wait(0.6)
        let row = app.staticTexts["Song 3"].firstMatch, from = row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: 90, dy: 0)), withVelocity: 300, thenHoldForDuration: 0.6)
        from.press(forDuration: 0.02, thenDragTo: from.withOffset(CGVector(dx: -200, dy: 0)), withVelocity: 600, thenHoldForDuration: 0.1); shot("removed", after: 0.7)
        XCTAssertFalse(app.staticTexts["Song 3"].exists, "pulled away")
        start("front"); app.buttons["profile"].firstMatch.tap(); wait(1.2); app.swipeUp(); wait(0.8); app.buttons["signOut"].firstMatch.tap(); shot("sign-out", after: 1)
    }
    func testEmpty() { start("empty"); shot("empty") }

    func testThree() {
        for (who, own) in [("browser", "0A84FF"), ("chat", "5865F2"), ("coach", "A5F23C")] {
            start("front", more: ["-whose", who, "-own", own, "-accent", own]); app.buttons["profile"].firstMatch.tap(); shot(who, after: 1.2); app.swipeUp(); shot(who + "-end", after: 1)
        }
    }

    /// The iPad's page, upright and on its side: content beside the index, a page of the app, the search, the question.
    func testPad() {
        for (side, name) in [(UIDeviceOrientation.portrait, "up"), (.landscapeLeft, "side")] {
            XCUIDevice.shared.orientation = side
            start("front"); shot("pad-front-\(name)"); app.buttons["profile"].firstMatch.tap(); shot("pad-first-\(name)", after: 1.4)
            for page in ["Playback", "Services", "Appearance", "Browsing"] where text(page).exists && text(page).isHittable { text(page).tap(); shot("pad-\(page.lowercased())-\(name)", after: 1); if app.buttons["BackButton"].firstMatch.exists { app.buttons["BackButton"].firstMatch.tap(); wait(0.8) } }
            if app.searchFields.firstMatch.exists { app.searchFields.firstMatch.tap(); app.searchFields.firstMatch.typeText("so"); shot("pad-search-\(name)", after: 1) }
            start("front"); app.buttons["profile"].firstMatch.tap(); wait(1.2); app.swipeUp(); wait(0.8)
            if app.buttons["signOut"].firstMatch.exists { app.buttons["signOut"].firstMatch.tap(); shot("pad-sign-out-\(name)", after: 1) }
        }
        start("states"); shot("pad-states"); XCUIDevice.shared.orientation = .portrait
    }

    /// Closing at a sixteenth of its speed, to be looked at on its way; then opened again and dragged halfway.
    func testSlowly() {
        start("front", more: ["-accent", "FF375F", "-own", "FF375F", "-slow", "YES"]); app.buttons["profile"].firstMatch.tap(); wait(10)
        let x = app.buttons["settings.close"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)); shot("slow-0", after: 0)
        x.tap(); for i in 1...8 { shot("slow-\(i)", after: 0.6) }
    }

    // Films, each one thing: `film.sh` records them with the Mac held quiet.
    private func opened() { start("front"); app.buttons["profile"].firstMatch.tap(); wait(1) }
    /// $OTHER: another app's bundle ID and its launch arguments, to see the same in it.
    func testFilmOpen() {
        if let other = env["OTHER"]?.split(separator: " ").map(String.init), let id = other.first {
            continueAfterFailure = true
            app = XCUIApplication(bundleIdentifier: id); app.launchArguments = Array(other.dropFirst()); app.launch(); wait(3)
        } else { start("front") }
        let door = app.buttons["profile"].firstMatch
        door.tap(); wait(1); app.buttons["settings.close"].firstMatch.tap(); wait(1); door.tap(); wait(1)
        // Down halfway and caught, then swept away.
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.12)), mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.22))
        top.press(forDuration: 0.02, thenDragTo: mid, withVelocity: 160, thenHoldForDuration: 0.4); wait(1)
        // Swept away; opened again and closed, and turned round by a tap on the way.
        top.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.8)), withVelocity: 1600, thenHoldForDuration: 0); wait(1.2)
        XCTAssertFalse(app.buttons["settings.close"].firstMatch.exists, "swept away")
        door.tap(); wait(1)
        // By its place: the button itself can't be found while the page is on its way.
        let at = app.buttons["settings.close"].firstMatch.frame, x = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: at.midX, dy: at.midY)); x.tap(); x.tap(); wait(1.5)
        // A list that isn't at its top scrolls, and the card stays.
        if !app.buttons["settings.close"].firstMatch.exists { door.tap(); wait(1) }
        app.swipeUp(); app.swipeDown(); wait(1)
        XCTAssertTrue(app.buttons["settings.close"].firstMatch.exists, "scrolling back up doesn't close it")
    }
    func testFilmList() {
        opened(); let list = app.scrollViews.firstMatch
        for _ in 0..<2 { list.swipeUp(velocity: .fast); wait(0.8); list.swipeDown(velocity: 2000); wait(0.8) }
        let search = app.searchFields.firstMatch; search.tap(); wait(0.6); search.typeText("so"); wait(0.8); app.buttons["close"].firstMatch.tap(); wait(0.8)
    }
    func testFilmPage() {
        opened(); text("Playback").tap(); wait(0.8)
        let autoplay = app.switches["Autoplay similar songs"].firstMatch; autoplay.tap(); autoplay.tap(); wait(0.6)
        app.sliders.firstMatch.adjust(toNormalizedSliderPosition: 0.8); wait(0.4)
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)), half = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        edge.press(forDuration: 0.02, thenDragTo: half, withVelocity: 200, thenHoldForDuration: 0.3); wait(0.8)
        if app.switches["Normalise loudness"].exists { app.buttons["BackButton"].firstMatch.tap() }; wait(0.8)
    }
    func testFilmLooks() {
        opened(); app.scrollViews.firstMatch.swipeUp(velocity: .slow); wait(0.8)
        for c in ["0A84FF", "12B8B4", "FF375F"] { app.buttons["accent.\(c)"].firstMatch.tap(); wait(0.6) }
        // All six ways between the three, then twice quickly while the circle still opens.
        for t in ["Dark", "Light", "System", "Light", "Dark", "System"] { app.buttons[t].firstMatch.tap(); wait(1) }
        let dark = app.buttons["Dark"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), light = app.buttons["Light"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        dark.tap(); wait(0.35); light.tap(); wait(0.2); dark.tap(); wait(1.2); light.tap(); wait(1)
    }
}
