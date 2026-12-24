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
