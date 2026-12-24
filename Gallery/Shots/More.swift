import XCTest

/// The other apps, today's and the improved one, used the same way. $LIST is light or dark, $NAME is today or next.
/// Prints `USE | action | works | note`; a today's app is only photographed.
final class More: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"]! }
    private var new: Bool { env["NAME"] != "today" }
    private var app: XCUIApplication!
    private func wait(_ s: Double) { RunLoop.current.run(until: .now + s) }
    private func shot(_ name: String, after: Double = 1) {
        wait(after)
        let file = name.replacingOccurrences(of: "-", with: new ? "next-" : "-today-") + "-\(look)" + (env["TEXT"] == nil ? "" : "-large") + ".png"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: env["SHOTS"]!).appending(path: file))
    }
    private func say(_ action: String, _ ok: Bool, _ note: String = "") { guard new else { return }; print("USE | \(action) | \(ok ? "works" : "FAILED") | \(note)"); XCTAssertTrue(ok, action) }
    private func size(_ e: XCUIElement) -> String { "\(Int(e.frame.width))×\(Int(e.frame.height)) pt at y \(Int(e.frame.midY))" }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    /// Tappable, and big enough to hit. A system bar's button reports its symbol; the bar gives it the full 44 points.
    private func reach(_ action: String, _ e: XCUIElement, bar: Bool = false) { say(action, e.exists && e.isHittable && (bar || e.frame.height >= 43.5), size(e) + (bar ? ", in a system bar" : "")) }
    private func start(_ bundle: String, _ environment: [String: String] = [:], _ arguments: [String] = []) {
        continueAfterFailure = true
        XCUIDevice.shared.appearance = look == "dark" ? .dark : .light
        XCUIDevice.shared.press(.home); wait(1.5)
        app = XCUIApplication(bundleIdentifier: bundle)
        app.launchEnvironment = environment
        app.launchArguments = (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []) + ["-signInAnswered", "YES", "-appearance", look] + arguments
        app.launch()
    }

    // MARK: Mail, against its own sample mailbox

    func testMail() {
        start("network.aza.mail", [:], ["-MAIL_SERVER", "http://127.0.0.1:18787", "-MAIL_TOKEN", "showcase", "-MAIL_DB", "shots-\(UUID().uuidString.prefix(6)).db"])
        let row = { (t: String) in self.app.cells.containing(NSPredicate(format: "label CONTAINS %@", t)).firstMatch }
        XCTAssertTrue(row("Brand refresh: round two").waitForExistence(timeout: 64)); shot("mail-inbox", after: 4)
        // At the very top of its 44 points, above what's drawn.
        let chip = app.buttons["filter.unread"].firstMatch
        chip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 2)).tap(); wait(1)
        say("Filter to unread, 1 tap at the chip's edge", chip.isSelected && chip.frame.height >= 43.5, size(chip))
        if !chip.isSelected { chip.tap(); wait(1) }
        say("Only unread are left", !row("Photos from the weekend").exists && row("Lease for Harbour").exists); shot("mail-unread")
        chip.tap(); wait(1)
        let last = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Any time'")).firstMatch
        say("Every filter is on screen", last.frame.maxX <= app.frame.maxX || env["TEXT"] != nil, "ends at \(Int(last.frame.maxX)) of \(Int(app.frame.maxX))")
        reach("Mailboxes, 1 tap", any("mailboxes"), bar: true); reach("Write, 1 tap", any("compose"), bar: true)
        // Swipe a row: its actions.
        for _ in 0..<6 where !row("Photos from the weekend").exists || row("Photos from the weekend").frame.maxY > 740 { app.swipeUp(velocity: .slow); wait(0.5) }
        row("Photos from the weekend").swipeLeft(velocity: .slow); shot("mail-swipe", after: 0.8)
        let star = app.buttons["Star"].firstMatch; say("Swipe left: trash and star", star.exists); if star.exists { star.tap() }; wait(0.6)
        say("Undo is offered", any("toast").waitForExistence(timeout: 2), any("toast").exists ? size(any("toast")) : ""); shot("mail-undo", after: 0.1)
        any("mailboxes").tap(); shot("mail-mailboxes", after: 1.5); app.buttons["mailbox.Inbox"].firstMatch.tap(); wait(1.5)
        for _ in 0..<6 where !row("Brand refresh: round two").exists { app.swipeDown(velocity: .fast); wait(0.5) }
        row("Brand refresh: round two").tap(); shot("mail-message", after: 4)
        reach("Reply, 1 tap", any("reply"), bar: true); reach("Trash, 1 tap", any("trash"), bar: true); reach("Star, 1 tap", any("star"), bar: true)
        app.buttons["More"].firstMatch.tap(); shot("mail-more", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap(); wait(1)
        any("reply").tap(); wait(2); any("compose.body").typeText("The warm one, definitely."); shot("mail-reply", after: 1.5)
        reach("Send, 1 tap", any("compose.send"), bar: true); any("compose.send").tap(); wait(1.5)
        say("Sent, with undo", any("toast").exists)
        app.navigationBars.buttons.firstMatch.tap(); wait(1.5)
        app.searchFields.firstMatch.tap(); wait(1); app.searchFields.firstMatch.typeText("tokyo"); shot("mail-search", after: 2)
        say("Search finds it", row("Tokyo recommendations").exists)
        app.terminate(); app.launch(); _ = row("Brand refresh").waitForExistence(timeout: 32); wait(2)
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); shot("mail-end", after: 2)
    }

    // MARK: Timeline, on its made-up month

    func testTimeline() {
        start("network.aza.timeline", (new ? ["TIMELINE_MOCK": "1"] : ["TIMELINE_MOCK": "1", "BEFORE": "1"]))
        XCTAssertTrue(app.buttons["Calendar"].firstMatch.waitForExistence(timeout: 64)); shot("timeline-today", after: 6)
        for b in ["Satellite", "Heat map", "Show my location", "Calendar", "Replay the day"] { reach("\(b), 1 tap", app.buttons[b].firstMatch) }
        let trip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drive' OR label BEGINSWITH 'Walk' OR label BEGINSWITH 'Train'")).firstMatch
        trip.tap(); shot("timeline-trip", after: 4); say("Open a trip, 1 tap", any("backToDay").exists)
        reach("Change how you travelled, 1 tap", any("fixMode")); any("fixMode").tap(); shot("timeline-fix", after: 2)
        // The way it already is: closes and changes nothing.
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'mode.' AND selected == true")).firstMatch.tap(); wait(1.5)
        if any("backToDay").exists { reach("Back to the day, 1 tap", any("backToDay")); any("backToDay").tap(); wait(1.5) }
        app.buttons["Calendar"].firstMatch.tap(); shot("timeline-calendar", after: 2)
        let week = app.buttons["Week"].firstMatch; reach("A whole week, 2 taps", week); week.tap(); wait(3)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap(); shot("timeline-week", after: 3)
        say("Week opens", app.staticTexts["This week"].exists)
        app.terminate(); app.launchEnvironment["TIMELINE_DETENT"] = "expanded"; app.launch(); _ = app.buttons["Calendar"].firstMatch.waitForExistence(timeout: 64)
        shot("timeline-day", after: 6); app.swipeUp(velocity: .fast); shot("timeline-end", after: 2)
        app.terminate(); app.launchEnvironment["TIMELINE_DETENT"] = nil; app.launchEnvironment["TIMELINE_REPLAY"] = "0.45"; app.launch(); shot("timeline-replay", after: 12)
        if new { let p = app.buttons["Pause"].exists ? app.buttons["Pause"] : app.buttons["Play"]; reach("Pause the replay, 1 tap", p); reach("Speed, 1 tap", app.buttons["Speed"]) }
        app.terminate(); app.launchEnvironment["TIMELINE_REPLAY"] = nil; app.launchEnvironment["TIMELINE_SHEET"] = "profile"; app.launch(); shot("timeline-profile", after: 8)
    }

    // MARK: AzaUI's own screens

    func testGallery() {
        let me = ["SAMPLE_ACCOUNT": "Mira Osei|mira.example|9557a8a81f0c44d2b7e19a3c5d6e7f80"]
        start("network.aza.ui.gallery", [:], ["-signInAnswered", "NO"]); shot("gallery-signin", after: 3)
        reach("Sign in", any("signIn")); reach("Not now", any("skip")); any("skip").tap(); wait(1.5)
        say("Not now goes on to the app", app.staticTexts["Settings"].exists); shot("gallery-signedout")
        app.terminate(); start("network.aza.ui.gallery", me); shot("gallery-form", after: 3)
        reach("Your account, 1 tap", any("account")); any("account").tap(); shot("gallery-account", after: 1.5)
        any("signOut").tap(); wait(1); say("Signing out asks first", app.buttons["Sign out"].exists); shot("gallery-signout", after: 0.5)
        app.terminate(); start("network.aza.ui.gallery", me, ["-screen", "parts"]); shot("gallery-parts", after: 3)
    }
}
