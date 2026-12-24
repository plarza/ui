import XCTest

/// Writes every screen of every direction, light and dark, to $SHOTS (a folder on the Mac).
final class Shots: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    private var env: [String: String] { ProcessInfo.processInfo.environment }

    func testScreens() throws {
        let folder = URL(filePath: env["SHOTS"]!), app = XCUIApplication()
        let only = env["ONLY"] ?? ""
        for direction in ["plane", "ledger", "folio", "stage"] {
            for screen in ["chat", "mail", "coach", "stream"] {
                for look in ["light", "dark"] {
                    let name = "\(direction)-\(screen)-\(look)"
                    guard only.isEmpty || only.split(separator: ",").contains(where: { name.contains($0) }) else { continue }
                    app.launchArguments = ["-direction", direction, "-screen", screen, "-look", look]
                    app.launch()
                    _ = app.wait(for: .runningForeground, timeout: 32)
                    RunLoop.current.run(until: .now + 1)
                    try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: "\(name).png"))
                }
            }
        }
    }

    /// Round 2: `design.screen` names in $LIST, each in light and dark, in one launch.
    func testRound2() throws {
        let folder = URL(filePath: env["SHOTS"]!), app = XCUIApplication()
        let names = env["LIST"]!.split(separator: ",").flatMap { ["\($0).light", "\($0).dark"] }
        XCUIDevice.shared.press(.home); RunLoop.current.run(until: .now + 1.5)   // no "back to" in the status bar
        app.launchArguments = ["-list", names.joined(separator: ",")]
        app.launch()
        for name in names {
            RunLoop.current.run(until: .now + (name.contains(".run.") || name.hasPrefix("timeline.") ? 6 : 1.2))
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name.replacingOccurrences(of: ".", with: "-") + ".png"))
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    /// Frames of Done on the workout, as fast as the simulator hands them over.
    func testMotion() throws {
        let folder = URL(filePath: env["SHOTS"]!), app = XCUIApplication()
        for direction in ["plane", "ledger", "folio", "stage"] {
            app.launchArguments = ["-direction", direction, "-screen", "coach", "-look", "light", "-slow", "8", "-play", "1"]
            app.launch()
            let start = Date.now
            while Date.now.timeIntervalSince(start) < 8 {
                let at = Date.now.timeIntervalSince(start)
                try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: String(format: "motion-%@-%05d.png", direction, Int(at * 1000))))
            }
        }
    }
}
