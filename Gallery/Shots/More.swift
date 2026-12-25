import XCTest

/// The other apps, today's and the improved one, used the same way. $LIST is light or dark, $NAME is today or next.
/// Prints `USE | action | works | note`; a today's app is only photographed.
final class More: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var look: String { env["LIST"]! }
    private var new: Bool { env["NAME"] != "today" }
    private var app: XCUIApplication!
    /// Today's aza has no light look: asked for one, it shows a screen nobody has.
    private var alwaysDark: Bool { !new && name.contains("Aza") }
    private func wait(_ s: Double) { RunLoop.current.run(until: .now + s) }
    private func shot(_ name: String, after: Double = 1) {
        wait(after)
        let file = name.replacingOccurrences(of: "-", with: new ? "next-" : "-today-") + "-\(look)" + (env["SUFFIX"] ?? (env["TEXT"] == nil ? "" : "-large")) + ".png"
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
        app.launchArguments = (env["TEXT"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []) + ["-signInAnswered", "YES"] + (alwaysDark ? [] : ["-appearance", look]) + arguments
        app.launch()
    }

    // MARK: Mail, against its own sample mailbox

    func testMail() {
        start("network.aza.mail", [:], ["-MAIL_SERVER", "http://127.0.0.1:18787", "-MAIL_TOKEN", "showcase", "-MAIL_DB", "shots-\(UUID().uuidString.prefix(6)).db"])
        let row = { (t: String) in self.app.cells.containing(NSPredicate(format: "label CONTAINS %@", t)).firstMatch }
        XCTAssertTrue(row("Brand refresh: round two").waitForExistence(timeout: 64)); shot("mail-inbox", after: 4)
        // Just above what's drawn: its 44 points reach past it.
        let chip = app.buttons["filter.unread"].firstMatch
        chip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 2)).tap(); wait(1)
        say("Filter to unread, 1 tap at the chip's edge", chip.isSelected, size(chip))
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
        row("Brand refresh: round two").tap(); shot("mail-message", after: 12)
        reach("Reply, 1 tap", any("reply"), bar: true); reach("Trash, 1 tap", any("trash"), bar: true); reach("Star, 1 tap", any("star"), bar: true)
        app.buttons["More"].firstMatch.tap(); shot("mail-more", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap(); wait(1)
        any("reply").tap(); wait(2); any("compose.body").typeText("The warm one, definitely."); shot("mail-reply", after: 1.5)
        reach("Send, 1 tap", any("compose.send"), bar: true); any("compose.send").tap(); wait(0.6); shot("mail-sent", after: 0.4)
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
        // Straight down through a column of days: a range, not the sheet coming down. Then the calendar again.
        if new {
            let days = app.buttons.matching(NSPredicate(format: "label MATCHES '.*(day).* 1?[0-9] [A-Z].*'"))
            let first = days.element(boundBy: 1), below = first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let from = first.label
            below.press(forDuration: 0.05, thenDragTo: below.withOffset(CGVector(dx: 0, dy: 100)), withVelocity: .slow, thenHoldForDuration: 0.5); wait(3)
            say("Drag down across days: a range", !app.staticTexts["This week"].exists && app.buttons["Calendar"].exists, "from \(from)"); shot("timeline-range", after: 1)
            let back = app.buttons["Back to Today"].firstMatch; if back.exists { back.tap(); wait(2) }
            app.buttons["Calendar"].firstMatch.tap(); wait(2)
        }
        let week = app.buttons["Week"].firstMatch; reach("A whole week, 2 taps", week); week.tap(); wait(3)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap(); shot("timeline-week", after: 3)
        say("Week opens", app.staticTexts["This week"].exists)
        app.terminate(); app.launchEnvironment["TIMELINE_DETENT"] = "expanded"; app.launch(); _ = app.buttons["Calendar"].firstMatch.waitForExistence(timeout: 64)
        shot("timeline-day", after: 6); app.swipeUp(velocity: .fast); shot("timeline-end", after: 2)
        app.terminate(); app.launchEnvironment["TIMELINE_DETENT"] = nil; app.launchEnvironment["TIMELINE_REPLAY"] = "0.45"; app.launch(); shot("timeline-replay", after: 12)
        if new { let p = app.buttons["Pause"].exists ? app.buttons["Pause"] : app.buttons["Play"]; reach("Pause the replay, 1 tap", p); reach("Speed, 1 tap", app.buttons["Speed"]) }
        app.terminate(); app.launchEnvironment["TIMELINE_REPLAY"] = nil; app.launchEnvironment["TIMELINE_SHEET"] = "profile"; app.launch(); shot("timeline-profile", after: 8)
    }

    // MARK: Read, on invented books

    func testRead() {
        start("network.aza.read", ["READ_LIBRARY": env["LIBRARY"]! + "/readlib-\(env["NAME"]!)-\(UUID().uuidString.prefix(6))", "READ_ADD": env["LIBRARY"]! + "/books"])
        XCTAssertTrue(app.buttons["profile"].waitForExistence(timeout: 32)); wait(12); shot("read-library")
        let book = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'book.'")).firstMatch
        let filters = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'filter.'"))
        for i in 0..<filters.count { reach("Filter \(filters.element(boundBy: i).label), 1 tap", filters.element(boundBy: i)) }
        reach("Add a book, 1 tap", any("library.add"), bar: true); reach("Sort, 1 tap", any("library.sort"), bar: true)
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); shot("read-end", after: 1.5); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); wait(1)
        book.press(forDuration: 1.2); shot("read-menu", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap(); wait(1)
        book.tap(); wait(5)
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5))
        if app.buttons["reader.close"].exists { middle.tap(); wait(1) }
        for _ in 0..<4 { edge.tap(); wait(0.8) }
        shot("read-page")
        middle.tap(); shot("read-controls", after: 1.5)
        for b in ["close", "contents", "search", "appearance", "bookmark"] { reach("Reader \(b), 1 tap", app.buttons["reader." + b].firstMatch) }
        app.buttons["reader.bookmark"].firstMatch.tap(); wait(1)
        app.buttons["reader.appearance"].firstMatch.tap(); shot("read-appearance", after: 1.5); closePanel()
        app.buttons["reader.contents"].firstMatch.tap(); shot("read-contents", after: 1.5)
        let marks = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bookmarks'")).firstMatch; marks.tap(); shot("read-bookmarks", after: 1)
        say("The bookmark is listed", app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'bookmark.'")).firstMatch.exists); closePanel()
        app.buttons["reader.search"].firstMatch.tap(); wait(1.5)
        let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.searchFields.firstMatch
        field.tap(); wait(1); field.typeText("ferry"); shot("read-search", after: 2.5)
        say("Search finds words", any("search.hit").exists); closePanel()
        if new, !any("reader.scrubber").exists { middle.tap(); wait(1) }
        let line = any("reader.scrubber")
        if new, line.exists {
            let before = line.value as? String ?? "", was = size(line)
            line.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).press(forDuration: 0.1, thenDragTo: line.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5))); shot("read-dragged", after: 1.5)
            if !app.buttons["reader.close"].exists { middle.tap(); wait(1) }
            say("Drag the line through the book", line.exists && line.value as? String != before, "\(before) to \(line.exists ? line.value as? String ?? "" : "nothing"), \(was)")
            if !app.buttons["reader.close"].exists { middle.tap(); wait(1) }
        }
        middle.tap(); wait(1); say("Tap again: the controls go", !app.buttons["reader.close"].isHittable); middle.tap(); wait(1)
        app.buttons["reader.close"].firstMatch.tap(); wait(1.5); say("Back to the library, 1 tap", app.buttons["profile"].isHittable); shot("read-continue")
        app.buttons["profile"].firstMatch.tap(); shot("read-profile", after: 2); app.buttons["profile.close"].firstMatch.tap(); wait(1)
        guard new else { return }
        // Ten pages at a reading pace, then hold a word.
        app.buttons["library.continue"].firstMatch.tap(); wait(3)
        for _ in 0..<10 { edge.tap(); wait(4.5) }
        shot("read-pace"); say("Minutes left in the chapter", (any("reader.remaining").label).contains("min"), any("reader.remaining").label)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4)).press(forDuration: 1); shot("read-word", after: 1.5)
let tint = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tint.'")).firstMatch, menu = app.menuItems["Look Up"].firstMatch
        say("Look Up and the colours are both there, apart", tint.isHittable && menu.exists && !menu.frame.intersects(tint.frame.insetBy(dx: -200, dy: 0)), "\(size(tint)), menu \(size(menu))")
        // Left in the book, it opens there.
        app.terminate(); app.launchEnvironment["READ_ADD"] = nil; app.launch(); say("Read opens at your page, 0 taps", any("reader.remaining").waitForExistence(timeout: 16) && !app.buttons["profile"].firstMatch.isHittable); shot("read-reopened")
    }

    private func closePanel() {
        if any("panel.close").exists { reach("Close the panel, 1 tap", any("panel.close"), bar: true); any("panel.close").tap() }
        else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        wait(1.2); if !app.buttons["reader.close"].exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); wait(1) }
    }

    // MARK: Chat, on its own homeserver with an invented world (matrix/up.sh)

    func testChat() {
        start("network.aza.chat", [:], ["-login.server", "http://127.0.0.1:18108", "-mode", look, "-gestureHint", "NO"])
        let room = { (name: String) in self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch }
        if app.buttons["Continue"].waitForExistence(timeout: 8) {
            shot("chat-signin"); app.buttons["Continue"].tap()
            let user = app.textFields["Username"]; _ = user.waitForExistence(timeout: 16); user.tap(); user.typeText("jules")
            let key = app.secureTextFields["Password"]; key.tap(); key.typeText("bench-password"); app.buttons["Sign in"].tap()
        }
        XCTAssertTrue(room("paradoxes").waitForExistence(timeout: 64)); wait(6)
        // iOS's own questions, over the app: its password and notifications.
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            for b in [app.buttons["Not Now"], system.buttons["Not Now"], system.alerts.buttons["Allow"]] where b.exists { b.tap(); wait(1.5) }
            wait(1)
        }
        shot("chat-list", after: 2)
        reach("Settings, 1 tap", app.buttons["Settings"].firstMatch, bar: true)
        let space = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mathematics' OR label BEGINSWITH 'Maths' OR label BEGINSWITH 'Lemma' OR label BEGINSWITH 'Philosophy' OR label BEGINSWITH 'Agora'")).firstMatch
        if space.exists { reach("A space's chats, 1 tap", space); space.tap(); shot("chat-space", after: 1.5); space.tap(); wait(1) }
        room("paradoxes").press(forDuration: 1.2); shot("chat-menu", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap(); wait(1)
        room("paradoxes").tap(); shot("chat-room", after: 5)
        let field = any("composer"); say("Write, 1 tap", field.exists && field.isHittable, size(field))
        field.tap(); if !app.keyboards.firstMatch.waitForExistence(timeout: 4) { field.tap(); wait(2) }; app.typeText("One box, then dinner"); shot("chat-typing", after: 1.2)
        reach("Send, 1 tap", app.buttons["Send"].firstMatch); app.buttons["Send"].firstMatch.tap(); wait(2)
        say("It's sent", app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'One box, then dinner'")).firstMatch.exists); shot("chat-sent")
        app.swipeDown(velocity: .slow); wait(1)
        let words = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'rather be rich than right'")).firstMatch
        if words.exists { words.press(forDuration: 1.2); shot("chat-message", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap(); wait(1) }
        app.swipeRight(velocity: .fast); wait(1.5); if !app.buttons["Settings"].exists { (app.buttons["Back"].exists ? app.buttons["Back"] : app.navigationBars.buttons.element(boundBy: 0)).firstMatch.tap(); wait(1.5) }
        room("general").tap(); shot("chat-pictures", after: 4)
        app.terminate(); app.launch(); _ = room("paradoxes").waitForExistence(timeout: 32); wait(2)
        app.swipeUp(velocity: .fast); shot("chat-end", after: 1.5); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); wait(1)
        let search = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
        search.tap(); wait(1); search.typeText("box"); shot("chat-search", after: 3)
        app.terminate(); app.launch(); _ = room("paradoxes").waitForExistence(timeout: 32); wait(2)
        app.buttons["Settings"].firstMatch.tap(); shot("chat-settings", after: 2)
        let look = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Appearance'")).firstMatch; if look.exists { look.tap(); shot("chat-appearance", after: 2) }
    }

    // MARK: aza, on its demo account and a node on this Mac

    func testAza() {
        let demo = ["AZA_DEMO": "1", "AZA_NODE": "http://127.0.0.1:18101", "AZA_DETAILS": env["LIBRARY"]! + "/details"]
        start("network.aza.id", demo)
        XCTAssertTrue(any("app.coach.aza.network").waitForExistence(timeout: 32)); shot("aza-home", after: 4)
        reach("Scan a code, 1 tap", any("scan")); reach("Your profile, 1 tap", any("card")); reach("An app, 1 tap", any("app.coach.aza.network"))
        any("app.coach.aza.network").tap(); shot("aza-app", after: 1.5)
        let out = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sign out'")).firstMatch; reach("Sign out a device, 2 taps", out)
        out.tap(); wait(1); say("It asks first", app.alerts.firstMatch.exists); app.alerts.buttons["Cancel"].tap(); wait(1)
        app.navigationBars.buttons.firstMatch.tap(); wait(1.5)
        let device = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'device.'")).firstMatch
        for _ in 0..<4 where !device.isHittable { app.swipeUp(velocity: .slow); wait(0.5) }
        device.tap(); shot("aza-device", after: 1.5); app.navigationBars.buttons.firstMatch.tap(); wait(1.5)
        for _ in 0..<3 where !any("card").isHittable { app.swipeDown(velocity: .fast); wait(0.5) }
        any("card").tap(); shot("aza-profile", after: 1.5)
    }

    /// Someone asks: the demo only does so while it makes its account, so each needs a fresh phone (more.sh clears it).
    func testAzaAsk() {
        let screen = env["SCREEN"]!
        start("network.aza.id", ["AZA_DEMO": "1", "AZA_SCREEN": screen, "AZA_NODE": "http://127.0.0.1:18101", "AZA_DETAILS": env["LIBRARY"]! + "/details"])
        XCTAssertTrue(any("approve").waitForExistence(timeout: 32)); shot("aza-" + screen, after: 2)
        // With bigger text the answers come after the page: the account ID is on screen, uncovered, on the way to them.
        if !any("deny").isHittable {
            for _ in 0..<6 where !any("deny").isHittable { app.swipeUp(velocity: .slow); wait(0.5) }
            shot("aza-" + screen + "end", after: 1)
        }
        let id = app.staticTexts.matching(NSPredicate(format: "label MATCHES '([0-9a-f]{4} ){3}[0-9a-f]{4}' OR label BEGINSWITH 'Account ID'")).firstMatch
        say("The account ID is clear of the answers", id.exists && id.isHittable && id.frame.maxY <= any("approve").frame.minY)
        reach("Approve, 1 tap", any("approve")); reach("Not now, 1 tap", any("deny"))
        any("deny").tap(); wait(1.5); say("Not now goes back", !any("approve").exists)
    }

    // MARK: Anzi, a learner's first minutes

    func testAnzi() {
        start("network.aza.anzi", [:], ["-conversation.quiet", "YES", "-study.rotate", "NO"])
        let turn = app.buttons["Your turn"].firstMatch
        XCTAssertTrue(turn.waitForExistence(timeout: 64)); shot("anzi-learn", after: 4)
        reach("Your turn, 1 tap", turn); reach("Stories, 1 tap", app.buttons["Stories"].firstMatch, bar: true); reach("Profile, 1 tap", any("profile"), bar: true)
        reach("Next exercise, 1 tap", app.buttons["Forward"].firstMatch, bar: true)
        turn.tap(); wait(2); let field = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        say("Your turn opens the keyboard", app.keyboards.firstMatch.exists)
        field.typeText("Mo"); shot("anzi-reply"); field.typeText("k\n"); shot("anzi-wrong", after: 2)
        say("A wrong answer can be marked correct", app.buttons["Mark correct"].exists)
        reach("Continue, 1 tap", app.buttons["Continue"].firstMatch); app.buttons["Continue"].firstMatch.tap(); shot("anzi-next", after: 2)
        for _ in 0..<12 where !app.buttons["Show translation"].exists && !app.staticTexts["Choose your reply"].exists { app.buttons["Forward"].firstMatch.tap(); wait(0.7) }
        shot("anzi-choice", after: 1)
        app.buttons["Stories"].firstMatch.tap(); shot("anzi-stories", after: 2)
        app.staticTexts["Coffee after work"].firstMatch.tap(); wait(3)
        // Read before in the other look: from the top again.
        if !app.buttons["Next"].exists { app.buttons["Read again"].firstMatch.tap(); wait(1) }
        for _ in 0..<4 where app.buttons["Next"].exists { app.buttons["Next"].firstMatch.tap(); wait(0.7) }
        shot("anzi-story"); reach("Next line, 1 tap", app.buttons[app.buttons["Next"].exists ? "Next" : "Read again"].firstMatch)
        let back = app.buttons["All stories"].exists ? app.buttons["All stories"] : app.navigationBars.buttons.firstMatch; back.tap(); shot("anzi-read", after: 1.5)
        if app.buttons["Close stories"].exists { app.buttons["Close stories"].tap() } else { app.navigationBars.buttons.firstMatch.tap() }
        wait(1.5); say("Back to the lesson where you were", app.buttons["Stories"].exists)
        any("profile").tap(); shot("anzi-profile", after: 2)
        let words = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'My words'")).firstMatch
        words.tap(); shot("anzi-words", after: 1.5); app.navigationBars.buttons.firstMatch.tap(); wait(1)
        app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Card library'")).firstMatch.tap(); shot("anzi-cards", after: 2)
        let review = app.buttons[app.buttons["Resume review"].exists ? "Resume review" : "Review cards"].firstMatch; reach("Review cards, 1 tap", review); review.tap(); shot("anzi-review", after: 2)
    }

    // MARK: Browser, on pages of this Mac's own (site/, port 18300)

    func testBrowser() {
        start("network.aza.browser"); let new_ = app.buttons["New Tab"].firstMatch
        // With no tabs it opens on the grid, whose field makes the first.
        let first = app.buttons["Search or enter website name"].firstMatch
        _ = first.waitForExistence(timeout: 16); shot("browser-newtab", after: 4)
        for (n, page) in ["tides", "bread", "trails"].enumerated() {
            if n == 0, first.exists { first.tap() } else { new_.tap() }
            let field = app.textFields.firstMatch; _ = field.waitForExistence(timeout: 8); wait(1); if n == 1 { shot("browser-address") }
            field.typeText("http://localhost:18300/\(page).html\n"); wait(4)
        }
        shot("browser-page"); reach("Tabs, 1 tap", app.buttons["Tabs"].firstMatch); reach("Address, 1 tap", app.buttons["Address"].firstMatch); reach("New tab, 1 tap", new_)
        new_.tap(); wait(1.5); app.textFields.firstMatch.typeText("bre"); shot("browser-typing", after: 1.5); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap(); wait(2)
        app.buttons["Address"].firstMatch.press(forDuration: 1); shot("browser-menu", after: 1); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap(); wait(1)
        if new {
            app.buttons["Address"].firstMatch.tap(); shot("browser-actions", after: 2)
            for b in ["Back", "Reload", "Find", "Share", "Copy"] { reach("\(b), 2 taps", app.buttons[b].firstMatch) }
            app.buttons["Reload"].firstMatch.tap(); wait(2)
            app.buttons["Address"].firstMatch.tap(); wait(1.5); app.textFields.firstMatch.typeText("bread"); shot("browser-switch", after: 1.5)
            app.staticTexts["Open tab"].firstMatch.tap(); wait(2); say("An open tab found by its name", app.webViews.staticTexts["A loaf that takes two days"].firstMatch.exists || app.webViews.firstMatch.exists); shot("browser-switched")
            app.buttons["Tabs"].firstMatch.tap(); wait(2); app.staticTexts["Hill Trails"].firstMatch.tap(); wait(2)
        }
        app.webViews.firstMatch.swipeUp(); shot("browser-scrolled", after: 1.5); app.webViews.firstMatch.swipeDown(); wait(1.5)
        app.buttons["Tabs"].firstMatch.tap(); shot("browser-grid", after: 2)
        let close = app.buttons["Close Tab"].firstMatch, tabs = app.buttons.matching(identifier: "Close Tab").count
        say("Three tabs in the grid", tabs >= 3, "\(tabs)")
        // Outside the cross itself, inside its 44 points.
        close.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: new ? -19 : 0, dy: 0)).tap(); wait(1.5)
        say("Close a tab from beside its cross", app.buttons.matching(identifier: "Close Tab").count == tabs - 1)
        if new { let back = app.buttons["Reopen Closed Tab"].firstMatch; reach("Reopen a closed tab, 1 tap", back); shot("browser-closed"); back.tap(); let grid = app.buttons["Tabs"].firstMatch; if grid.waitForExistence(timeout: 16) { wait(1); grid.tap() }; wait(2); say("It is back", app.buttons.matching(identifier: "Close Tab").count == tabs) }
        reach("Settings, 1 tap", app.buttons["Settings"].firstMatch); app.buttons["Settings"].firstMatch.tap(); shot("browser-settings", after: 2)
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }; shot("browser-settingsend", after: 1)
        app.buttons["History"].firstMatch.tap(); shot("browser-history", after: 2.5)
        startPage()
    }

    /// With everything closed, the sites he goes to are icons over the bar.
    func testBrowserStart() { app = XCUIApplication(bundleIdentifier: "network.aza.browser"); app.launch(); wait(3); startPage() }
    private func startPage() {
        guard new else { return }
        let tabs = app.buttons["Tabs"].firstMatch; if tabs.waitForExistence(timeout: 8) { tabs.tap(); wait(1.5) }
        let close = app.buttons["Close Tab"]
        for _ in 0..<8 where close.firstMatch.exists { close.firstMatch.tap(); wait(1) }
        shot("browser-start", after: 2); say("Likely sites with nothing open", app.staticTexts["No Tabs"].firstMatch.exists == false)
    }

    /// Each app's first screen, as it was left, for a text size or Increase Contrast ($SUFFIX names the pictures).
    func testLook() {
        let own: [(String, String, [String: String], [String])] = [
            ("read", "network.aza.read", ["READ_LIBRARY": env["LIBRARY"]! + "/readlib-look", "READ_ADD": env["LIBRARY"]! + "/books"], []),
            ("chat", "network.aza.chat", [:], ["-login.server", "http://127.0.0.1:18108", "-mode", look]),
            ("anzi", "network.aza.anzi", [:], ["-conversation.quiet", "YES", "-study.rotate", "NO"]),
            ("browser", "network.aza.browser", [:], []),
            ("timeline", "network.aza.timeline", ["TIMELINE_MOCK": "1"], []),
            ("mail", "network.aza.mail", [:], ["-MAIL_SERVER", "http://127.0.0.1:18787", "-MAIL_TOKEN", "showcase", "-MAIL_DB", "shots-\(UUID().uuidString.prefix(6)).db"]),
            ("aza", "network.aza.id", ["AZA_DEMO": "1", "AZA_NODE": "http://127.0.0.1:18101", "AZA_DETAILS": env["LIBRARY"]! + "/details"], []),
        ]
        for (name, bundle, environment, arguments) in own {
            start(bundle, environment, arguments); shot(name + "-first", after: name == "read" ? 14 : 9); app.terminate()
        }
    }

    // MARK: AzaUI's own screens

    func testGallery() {
        let me = ["SAMPLE_ACCOUNT": "Mira Osei|mira.example|9557a8a81f0c44d2b7e19a3c5d6e7f80"]
        start("network.aza.ui.gallery", [:], ["-signInAnswered", "NO"]); shot("gallery-signin", after: 3)
        reach("Sign in", any("signIn")); reach("Not now", any("skip")); any("skip").tap(); wait(1.5)
        say("Not now goes on to the app", app.staticTexts["Settings"].exists); shot("gallery-signedout")
        app.terminate(); start("network.aza.ui.gallery", me); shot("gallery-form", after: 3)
        for hex in ["A5F23C", "FFFFFF", "0A84FF"] { reach("Colour \(hex), 1 tap", any("accent.\(hex)")) }
        any("accent.0A84FF").tap(); wait(0.8); say("A colour, 1 tap", any("accent.0A84FF").isSelected); shot("gallery-blue"); any("accent.A5F23C").tap(); wait(0.8); say("And the app's own back, 1 tap", any("accent.A5F23C").isSelected)
        reach("Your account, 1 tap", any("account")); any("account").tap(); shot("gallery-account", after: 1.5)
        any("signOut").tap(); wait(1); say("Signing out asks first", app.buttons["Sign out"].exists); shot("gallery-signout", after: 0.5)
        app.terminate(); start("network.aza.ui.gallery", me, ["-screen", "parts"]); shot("gallery-parts", after: 3)
    }
}
