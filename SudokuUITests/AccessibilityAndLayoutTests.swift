import XCTest

/// Apple's accessibility audit on each screen, and screenshots of each screen
/// at the default and the largest text size for layout review.
final class AccessibilityAndLayoutTests: SudokuUITestCase {

    /// Runs the audit and reports every issue, not just the first.
    @MainActor
    func audit(_ app: XCUIApplication, _ screen: String, file: StaticString = #filePath, line: UInt = #line) throws {
        var issues: [String] = []
        try app.performAccessibilityAudit { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) “\($0.label)” [\($0.identifier)]" } ?? "no element"
            issues.append("\(issue.compactDescription) — \(element) — \(issue.detailedDescription)")
            return true
        }
        for issue in issues {
            XCTFail("\(screen): \(issue)", file: file, line: line)
        }
    }

    @MainActor
    func testAuditMenuAndPicker() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["New Game"].waitForExistence(timeout: 5))
        try audit(app, "Menu")
        app.buttons["New Game"].tap()
        XCTAssertTrue(difficultyCard(app, "Easy").waitForExistence(timeout: 3))
        try audit(app, "Difficulty picker")
    }

    @MainActor
    func testAuditGameAndPause() throws {
        let app = launch()
        startGame(app, "Easy")
        try audit(app, "Game")
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.staticTexts["Paused"].waitForExistence(timeout: 3))
        try audit(app, "Paused")
    }

    @MainActor
    func testAuditResumeCard() throws {
        var app = launch()
        startGame(app, "Easy")
        menuButton(app).tap()
        XCTAssertTrue(resumeCard(app).waitForExistence(timeout: 3))
        app.terminate()
        app = launch(reset: false)
        XCTAssertTrue(resumeCard(app).waitForExistence(timeout: 5))
        try audit(app, "Menu with Resume card")
    }

    // MARK: - Layout at text sizes

    @MainActor
    func testScreensAtDefaultTextSize() throws {
        try captureScreens(size: nil, label: "default")
    }

    @MainActor
    func testScreensAtLargestTextSize() throws {
        try captureScreens(size: "UICTContentSizeCategoryAccessibilityXXXL", label: "AX5")
    }

    /// Menu, picker, game and pause; checks the main controls are on screen
    /// and tappable at this size.
    @MainActor
    func captureScreens(size: String?, label: String) throws {
        let args = size.map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []
        var app = launch(args)
        let newGame = app.buttons["New Game"]
        XCTAssertTrue(newGame.waitForExistence(timeout: 5))
        XCTAssertTrue(newGame.isHittable, "[\(label)] New Game is off screen")
        attachScreenshot(app, "\(label) – menu")

        newGame.tap()
        for name in ["Easy", "Medium", "Hard"] {
            let card = difficultyCard(app, name)
            XCTAssertTrue(card.waitForExistence(timeout: 3))
            for _ in 0..<6 where !card.isHittable { app.swipeUp() }
            XCTAssertTrue(card.isHittable, "[\(label)] \(name) card can't be reached")
        }
        attachScreenshot(app, "\(label) – picker")

        difficultyCard(app, "Easy").tap()
        waitForBoard(app)
        for digit in 1...9 {
            XCTAssertTrue(digitKey(app, digit).isHittable, "[\(label)] Key \(digit) is off screen")
        }
        for tool in ["Undo", "Erase", "Notes"] {
            XCTAssertTrue(app.buttons[tool].isHittable, "[\(label)] \(tool) is off screen")
        }
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hint'")).firstMatch.isHittable,
                      "[\(label)] Hint is off screen")
        cell(app, 4, 4).tap()
        attachScreenshot(app, "\(label) – game")

        app.buttons["Pause"].tap()
        let resume = app.alerts.buttons["Resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 3))
        XCTAssertTrue(resume.isHittable, "[\(label)] Resume is off screen")
        attachScreenshot(app, "\(label) – paused")

        resume.tap()
        menuButton(app).tap()
        app.terminate()
        app = launch(reset: false, args)
        XCTAssertTrue(resumeCard(app).waitForExistence(timeout: 5))
        XCTAssertTrue(resumeCard(app).isHittable, "[\(label)] Resume card is off screen")
        attachScreenshot(app, "\(label) – menu with resume")
    }
}
