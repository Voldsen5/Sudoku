import XCTest

/// End-to-end flows through the menu and the game.
final class GameFlowTests: SudokuUITestCase {

    @MainActor
    func testFirstLaunchShowsOnlyTheMenu() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["Sudoku"].waitForExistence(timeout: 5), "No title on the menu")
        XCTAssertTrue(app.buttons["New Game"].isHittable, "New Game can't be tapped")
        XCTAssertFalse(resumeCard(app).exists, "A fresh install shows a game to resume")
        XCTAssertFalse(element(app, labelContains: "Won").exists, "A fresh install shows stats")
        attachScreenshot(app, "Menu, first launch")
    }

    @MainActor
    func testDifficultyPickerOffersEveryLevelAndCancels() {
        let app = launch()
        app.buttons["New Game"].tap()
        var labels: [String] = []
        for name in ["Easy", "Medium", "Hard"] {
            let card = difficultyCard(app, name)
            XCTAssertTrue(card.waitForExistence(timeout: 3), "No \(name) card")
            XCTAssertTrue(card.isHittable, "\(name) card can't be tapped")
            labels.append(card.label)
        }
        add(XCTAttachment(string: labels.joined(separator: "\n")))
        attachScreenshot(app, "Difficulty picker")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["New Game"].waitForExistence(timeout: 3), "Cancel didn't bring New Game back")
        XCTAssertFalse(difficultyCard(app, "Easy").exists, "The picker stayed open after Cancel")
    }

    @MainActor
    func testSolvingAPuzzleShowsTheWinCardAndRecordsStats() throws {
        let app = launch()
        startGame(app, "Easy")
        XCTAssertTrue(app.staticTexts["Easy"].exists, "The game's title doesn't name the difficulty")

        let (puzzle, solution) = try solution(app)
        let empties = Self.emptyCells(puzzle)
        XCTAssertGreaterThan(empties.count, 0)
        for (r, c) in empties {
            enter(app, solution[r][c], at: r, c)
        }

        XCTAssertTrue(app.staticTexts["Solved"].waitForExistence(timeout: 5), "No win card after filling the board")
        XCTAssertTrue(element(app, labelContains: "New best time").exists, "The first win isn't a new best time")
        XCTAssertTrue(element(app, labelContains: "Win streak").exists, "The win card has no streak")
        attachScreenshot(app, "Win card")

        app.buttons["New Game"].tap()
        XCTAssertTrue(element(app, labelContains: "Won").waitForExistence(timeout: 5), "The menu shows no stats after a win")
        XCTAssertFalse(resumeCard(app).exists, "A finished game can still be resumed")
        app.buttons["New Game"].tap()
        expectLabel(difficultyCard(app, "Easy"), contains: "Best", "The Easy card doesn't show the best time")
    }

    @MainActor
    func testThreeMistakesEndTheGame() throws {
        let app = launch()
        startGame(app, "Medium")
        let (puzzle, solution) = try solution(app)
        let (r, c) = Self.emptyCells(puzzle)[0]
        let wrong = (1...9).filter { $0 != solution[r][c] && digitKey(app, $0).isEnabled }
        XCTAssertGreaterThanOrEqual(wrong.count, 3)

        let lives = element(app, labelContains: "lives left")
        expectLabel(lives, contains: "3 of 3", "A new game doesn't start with three lives")

        enter(app, wrong[0], at: r, c)
        expectLabel(cell(app, r, c), contains: "incorrect", "A wrong number isn't marked incorrect")
        expectLabel(lives, contains: "2 of 3", "A mistake didn't cost a life")

        // Tapping the same wrong number again must not cost another life.
        digitKey(app, wrong[0]).tap()
        expectLabel(lives, contains: "2 of 3", "Re-tapping the same wrong number cost a life")

        digitKey(app, wrong[1]).tap()
        expectLabel(lives, contains: "1 of 3", "The second mistake didn't cost a life")
        digitKey(app, wrong[2]).tap()

        XCTAssertTrue(app.staticTexts["Game over"].waitForExistence(timeout: 3), "No game over card after three mistakes")
        attachScreenshot(app, "Game over")
        app.buttons["Try Again"].tap()
        XCTAssertTrue(app.buttons["New Game"].waitForExistence(timeout: 3), "Try Again didn't return to the menu")
        XCTAssertFalse(resumeCard(app).exists, "A lost game can still be resumed")
    }

    @MainActor
    func testNotesEraseUndoAndRemainingCounts() throws {
        let app = launch()
        startGame(app, "Easy")
        let (puzzle, solution) = try solution(app)
        let (r, c) = Self.emptyCells(puzzle)[0]
        let target = cell(app, r, c)

        let notes = app.buttons["Notes"]
        target.tap()
        notes.tap()
        XCTAssertEqual(notes.value as? String, "On", "Notes doesn't say it is on")
        digitKey(app, 1).tap()
        digitKey(app, 2).tap()
        expectLabel(target, contains: "notes 1, 2", "Notes weren't added to the cell")

        app.buttons["Erase"].tap()
        expectLabel(target, contains: "Empty", "Erase didn't clear the notes")
        XCTAssertFalse(target.label.contains("notes"), "Erase left notes behind")

        app.buttons["Undo"].tap()
        expectLabel(target, contains: "notes 1, 2", "Undo didn't bring the notes back")

        notes.tap()
        XCTAssertEqual(notes.value as? String, "Off", "Notes doesn't say it is off")

        let digit = solution[r][c]
        let key = digitKey(app, digit)
        let before = key.label
        key.tap()
        expectLabel(target, contains: ". \(digit)", "The correct number wasn't placed")
        XCTAssertFalse(target.label.contains("incorrect"), "The correct number was marked incorrect")
        XCTAssertNotEqual(key.label, before, "The key's remaining count didn't change (\(before))")
    }

    @MainActor
    func testHintFillsACellExplainsAndRunsOut() throws {
        let app = launch()
        startGame(app, "Hard")
        let hint = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hint'")).firstMatch
        expectLabel(hint, contains: "1 left", "Hard doesn't start with one hint")

        hint.tap()
        // On a busy machine (parallel test clones) the banner can take a moment.
        let banner = app.descendants(matching: .any)["hint-banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 8), "A hint shows no explanation")
        XCTAssertFalse(banner.label.isEmpty, "The hint explanation is empty")
        add(XCTAttachment(string: "Hint banner: \(banner.label)"))
        // The spotlight leaves only the hinted cell, the explanation and a
        // way to close it within reach.
        XCTAssertTrue(element(app, labelContains: ", hint").exists, "No cell is marked as a hint")
        XCTAssertTrue(app.descendants(matching: .any)["hint-dismiss"].exists, "No way to close the hint")
        attachScreenshot(app, "Hint")

        // The pad is dimmed under the spotlight: tapping a key there only
        // closes the hint and doesn't enter anything.
        let erase = app.buttons["Erase"]
        let before = cell(app, 0, 0).label
        digitKey(app, 5).tap()
        XCTAssertTrue(banner.waitForNonExistence(timeout: 3), "Tapping outside didn't close the hint")
        XCTAssertEqual(cell(app, 0, 0).label, before)
        XCTAssertTrue(erase.exists)
        expectLabel(hint, contains: "0 left", "The hint count didn't go down")
        XCTAssertFalse(hint.isEnabled, "Hint is still enabled with none left")
    }

    @MainActor
    func testPauseHidesTheBoardAndStopsTheClock() {
        let app = launch()
        startGame(app, "Easy")
        sleep(2)
        app.buttons["Pause"].tap()
        // The card is modal (exposed as an alert), so VoiceOver stays inside
        // it and can't explore the blurred board behind it.
        let card = app.alerts.firstMatch
        XCTAssertTrue(card.staticTexts["Paused"].waitForExistence(timeout: 3), "No modal pause card")

        let clock = card.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Time '")).firstMatch
        let pausedAt = clock.label
        sleep(3)
        XCTAssertEqual(clock.label, pausedAt, "The clock kept running while paused")

        card.buttons["Resume"].tap()
        expectGone(app.alerts.firstMatch, "The pause card stayed after Resume")
        XCTAssertTrue(digitKey(app, 1).isHittable, "The number pad isn't usable after Resume")
    }

    @MainActor
    func testBackgroundingPausesTheGame() {
        let app = launch()
        startGame(app, "Easy")
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()
        XCTAssertTrue(app.staticTexts["Paused"].waitForExistence(timeout: 5), "Coming back to the app didn't show the pause card")
    }

    @MainActor
    func testLeavingSavesAndResumeRestoresTheGame() throws {
        var app = launch()
        startGame(app, "Easy")
        let (puzzle, solution) = try solution(app)
        let (r, c) = Self.emptyCells(puzzle)[0]
        enter(app, solution[r][c], at: r, c)
        expectLabel(cell(app, r, c), contains: ". \(solution[r][c])", "The move wasn't placed before leaving")

        menuButton(app).tap()
        let resume = resumeCard(app)
        XCTAssertTrue(resume.waitForExistence(timeout: 3), "No Resume card after leaving a game")
        XCTAssertTrue(resume.label.contains("Easy"), "The Resume card doesn't name the difficulty (\(resume.label))")
        resume.tap()
        waitForBoard(app)
        expectLabel(cell(app, r, c), contains: ". \(solution[r][c])", "The resumed game lost its move")

        // Quitting from the game and relaunching keeps it too.
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
        app = launch(reset: false)
        XCTAssertTrue(resumeCard(app).waitForExistence(timeout: 5), "The game wasn't saved when the app was closed")

        // Starting over asks first, and Cancel keeps the game.
        app.buttons["New Game"].tap()
        let alert = app.alerts["Abandon current game?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3), "New Game didn't warn about the saved game")
        attachScreenshot(app, "Abandon alert")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(resumeCard(app).exists, "Cancel lost the saved game")

        app.buttons["New Game"].tap()
        alert.buttons["Abandon & Start New"].tap()
        XCTAssertTrue(difficultyCard(app, "Easy").waitForExistence(timeout: 3), "Abandoning didn't open the picker")
        XCTAssertFalse(resumeCard(app).exists, "The abandoned game can still be resumed")
    }

    @MainActor
    func testHapticsSwitchRemembersItsSetting() {
        var app = launch()
        let toggle = app.buttons["haptics-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "No haptics button on the menu")
        XCTAssertEqual(toggle.value as? String, "On")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "Off")
        attachScreenshot(app, "Menu, haptics off")
        app.terminate()
        app = launch(reset: false)
        XCTAssertTrue(app.buttons["haptics-toggle"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["haptics-toggle"].value as? String, "Off", "Haptics came back on after a relaunch")
    }
}
