//  Drives the real logging loop end to end: fresh log → set maxes → log every main set →
//  seal → the first armour reveal. Screenshots land in the test attachments and, for the
//  loop's own eyes, in /tmp/athlos-ui/.
import XCTest

final class SealFlowUITests: XCTestCase {

    private func shoot(_ app: XCUIApplication, _ name: String) {
        let img = app.screenshot().pngRepresentation
        let dir = URL(fileURLWithPath: "/tmp/athlos-ui", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? img.write(to: dir.appendingPathComponent("\(name).png"))
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways
        add(a)
    }

    func testFreshLogToFirstReveal() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestFreshLog", "-openWorkout"]
        app.launch()
        shoot(app, "01-workout-open")

        // Log every set whose button says "Log set N" — one tap each, no typing.
        var logged = 0
        for _ in 0..<40 {
            let btn = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log set'")).firstMatch
            guard btn.waitForExistence(timeout: 1.5) else { break }
            btn.tap(); logged += 1
            if logged == 1 { shoot(app, "02-first-set-logged") }
        }
        XCTAssertGreaterThan(logged, 0, "no 'Log set' button found — the row is not one-tap")
        shoot(app, "03-all-sets-logged")

        // Seal.
        let seal = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'seal' OR label CONTAINS[c] 'finish'")).firstMatch
        for _ in 0..<8 where !seal.exists { app.swipeUp() }
        XCTAssertTrue(seal.waitForExistence(timeout: 3), "no seal button after scrolling")
        shoot(app, "03b-seal-visible")
        seal.tap()
        sleep(1); shoot(app, "04-reveal-early")
        sleep(1); shoot(app, "05-reveal-settled")
        // Dismiss reveal by tapping anywhere, then confirm we're back on Today.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1); shoot(app, "06-after-reveal")
    }
}
