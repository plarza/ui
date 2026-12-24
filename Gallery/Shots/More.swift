import XCTest

/// Timeline, Read and aza, before and after, used as a person would. $LIST is light or dark.
final class More: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"]! }
    private func wait(_ s: Double) { RunLoop.current.run(until: .now + s) }
    private func shot(_ name: String, after: Double = 1) { wait(after); try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: env["SHOTS"]!).appending(path: "\(name)-\(look).png")) }
    private func say(_ action: String, _ ok: Bool, _ note: String = "") { print("USE | \(action) | \(ok ? "works" : "FAILED") | \(note)"); XCTAssertTrue(ok, action) }
    private func size(_ e: XCUIElement) -> String { "\(Int(e.frame.width))×\(Int(e.frame.height)) pt at y \(Int(e.frame.midY))" }
    private func start(_ bundle: String, _ environment: [String: String], _ arguments: [String] = ["-signInAnswered", "YES"]) -> XCUIApplication {
        continueAfterFailure = true
        XCUIDevice.shared.appearance = look == "dark" ? .dark : .light
        XCUIDevice.shared.press(.home); wait(1.5)
        let app = XCUIApplication(bundleIdentifier: bundle)
        app.launchEnvironment = environment; app.launchArguments = arguments + ["-appearance", look]
        app.launch(); return app
    }

    func testTimeline() {
        for before in [true, false] {
            let app = start("network.aza.timeline", before ? ["TIMELINE_MOCK": "1", "BEFORE": "1"] : ["TIMELINE_MOCK": "1"]), name = before ? "timeline-today" : "timelinenext"
            XCTAssertTrue(app.buttons["Calendar"].firstMatch.waitForExistence(timeout: 32)); wait(4)
            // Yesterday, a whole day: swipe the card.
            let card = app.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.8)); card.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.8)))
            shot(name + "-day", after: 6)
            let trip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Drive'")).firstMatch
            for _ in 0..<3 where !trip.isHittable { app.swipeUp(velocity: .slow); wait(0.6) }
            if trip.exists { trip.tap(); shot(name + "-trip", after: 5); if !before { say("Open a trip, 1 tap", true) } } else if !before { say("Open a trip, 1 tap", false) }
            app.terminate()
        }
    }

    func testRead() {
        let books = env["LIBRARY"]! + "/books"
        for before in [true, false] {
            var e = ["READ_LIBRARY": env["LIBRARY"]! + "/readlib", "READ_ADD": books]; if before { e["BEFORE"] = "1" }
            let app = start("network.aza.read", e), name = before ? "read-today" : "readnext"
            XCTAssertTrue(app.buttons["profile"].waitForExistence(timeout: 32)); wait(before ? 14 : 4)
            shot(name + "-library")
            app.buttons.matching(NSPredicate(format: "label CONTAINS 'Lantern'")).firstMatch.tap(); wait(4)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap(); wait(1)
            shot(name + "-page")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); shot(name + "-controls", after: 1.5)
            if !before {
                for b in ["reader.close", "reader.contents", "reader.search", "reader.appearance", "reader.bookmark"] { let x = app.buttons[b]; say(b, x.isHittable && x.frame.height >= 43.5, size(x)) }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); wait(1)
                say("Tap again: the controls go", !app.buttons["reader.close"].exists); shot(name + "-after", after: 0.5)
            }
            app.terminate()
        }
    }

    func testAza() {
        let app = start("network.aza.id", ["AZA_DEMO": "1", "AZA_NODE": "http://127.0.0.1:18101", "AZA_DETAILS": env["LIBRARY"]! + "/details"], [])
        XCTAssertTrue(app.buttons["card"].waitForExistence(timeout: 32)); shot("azanext-home", after: 4)
        let row = app.buttons["app.coach.aza.network"]; say("Open an app, 1 tap", row.exists, size(row))
        say("Scan a code, 1 tap", app.buttons["scan"].isHittable, size(app.buttons["scan"]))
        row.tap(); shot("azanext-app", after: 1.5)
        let out = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sign out'")).firstMatch; say("Sign out a device", out.isHittable, size(out))
        out.tap(); wait(1); say("It asks first", app.alerts.firstMatch.exists); app.alerts.buttons["Cancel"].tap()
        app.navigationBars.buttons.firstMatch.tap(); wait(1); app.buttons["card"].tap(); shot("azanext-profile", after: 1.5)
    }
}
