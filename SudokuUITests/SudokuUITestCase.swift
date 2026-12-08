import XCTest

/// Base for Sudoku's UI tests. Each test launches the app with its own empty
/// store (`-ui-testing -ui-reset`), then plays through the screens the way a
/// person would: it reads the board through VoiceOver's labels, solves it in
/// the test, and taps cells and number keys.
class SudokuUITestCase: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Launching

    @MainActor
    func launch(reset: Bool = true, _ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + (reset ? ["-ui-reset"] : []) + arguments
        app.launch()
        return app
    }

    /// From the menu: New Game, pick `difficulty`, and wait for the puzzle.
    @MainActor
    func startGame(_ app: XCUIApplication, _ difficulty: String) {
        let newGame = app.buttons["New Game"]
        XCTAssertTrue(newGame.waitForExistence(timeout: 5), "No New Game button on the menu")
        newGame.tap()
        let card = difficultyCard(app, difficulty)
        XCTAssertTrue(card.waitForExistence(timeout: 3), "No \(difficulty) card in the picker")
        card.tap()
        waitForBoard(app)
    }

    /// The board is hidden from accessibility while the puzzle is generated,
    /// so its first cell appearing means the game is ready.
    @MainActor
    func waitForBoard(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(cell(app, 0, 0).waitForExistence(timeout: 30), "The board never appeared", file: file, line: line)
    }

    // MARK: - Elements

    @MainActor
    func difficultyCard(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    @MainActor
    func cell(_ app: XCUIApplication, _ row: Int, _ col: Int) -> XCUIElement {
        app.descendants(matching: .any)["cell-\(row)-\(col)"]
    }

    @MainActor
    func digitKey(_ app: XCUIApplication, _ digit: Int) -> XCUIElement {
        app.buttons["digit-\(digit)"]
    }

    @MainActor
    func element(_ app: XCUIApplication, labelContains text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    func menuButton(_ app: XCUIApplication) -> XCUIElement {
        app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS 'Menu'")).firstMatch
    }

    @MainActor
    func resumeCard(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Resume '")).firstMatch
    }

    // MARK: - Playing

    /// Taps a cell, then a number key.
    @MainActor
    func enter(_ app: XCUIApplication, _ digit: Int, at row: Int, _ col: Int) {
        cell(app, row, col).tap()
        digitKey(app, digit).tap()
    }

    /// The board as VoiceOver reads it: 0 for empty or incorrect cells.
    @MainActor
    func readBoard(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) throws -> [[Int]] {
        var grid = Array(repeating: Array(repeating: 0, count: 9), count: 9)
        var found = 0
        func visit(_ node: any XCUIElementSnapshot) {
            let id = node.identifier
            if id.hasPrefix("cell-") {
                let parts = id.split(separator: "-").compactMap { Int($0) }
                if parts.count == 2 {
                    grid[parts[0]][parts[1]] = Self.value(fromLabel: node.label)
                    found += 1
                }
                return
            }
            node.children.forEach(visit)
        }
        visit(try app.snapshot())
        XCTAssertEqual(found, 81, "Expected 81 cells on the board", file: file, line: line)
        return grid
    }

    /// "Row 1, column 2. 5, given" → 5; "…. Empty" or "…, incorrect" → 0.
    static func value(fromLabel label: String) -> Int {
        guard let range = label.range(of: ". ") else { return 0 }
        let rest = label[range.upperBound...]
        if rest.contains("incorrect") { return 0 }
        guard let first = rest.first, let digit = Int(String(first)) else { return 0 }
        return digit
    }

    /// The empty cells of `puzzle`, in reading order.
    static func emptyCells(_ puzzle: [[Int]]) -> [(Int, Int)] {
        (0..<81).map { ($0 / 9, $0 % 9) }.filter { puzzle[$0.0][$0.1] == 0 }
    }

    // MARK: - Solver

    /// Solves `grid` in place by backtracking, most-constrained cell first.
    static func solve(_ grid: inout [[Int]]) -> Bool {
        var best: (Int, Int, [Int])?
        for r in 0..<9 {
            for c in 0..<9 where grid[r][c] == 0 {
                let options = candidates(grid, r, c)
                if options.isEmpty { return false }
                if best == nil || options.count < best!.2.count { best = (r, c, options) }
            }
        }
        guard let (r, c, options) = best else { return true }
        for d in options {
            grid[r][c] = d
            if solve(&grid) { return true }
        }
        grid[r][c] = 0
        return false
    }

    static func candidates(_ grid: [[Int]], _ r: Int, _ c: Int) -> [Int] {
        var used = Set<Int>()
        for i in 0..<9 {
            used.insert(grid[r][i])
            used.insert(grid[i][c])
            used.insert(grid[r / 3 * 3 + i / 3][c / 3 * 3 + i % 3])
        }
        return (1...9).filter { !used.contains($0) }
    }

    @MainActor
    func solution(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) throws -> (puzzle: [[Int]], solution: [[Int]]) {
        let puzzle = try readBoard(app, file: file, line: line)
        var solved = puzzle
        XCTAssertTrue(Self.solve(&solved), "The board as read has no solution", file: file, line: line)
        return (puzzle, solved)
    }

    // MARK: - Waiting

    @MainActor
    func expectGone(_ element: XCUIElement, timeout: TimeInterval = 3, _ message: String,
                    file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: timeout), .completed, message, file: file, line: line)
    }

    @MainActor
    func expectLabel(_ element: XCUIElement, contains text: String, _ message: String,
                     file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: 3)
        XCTAssertEqual(result, .completed, "\(message) (label: \"\(element.label)\")", file: file, line: line)
    }

    @MainActor
    func attachScreenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
