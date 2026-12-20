import Foundation

struct Board {
    var cells: [[Cell]]
    var solution: [[Int]]

    init(cells: [[Cell]], solution: [[Int]]) {
        self.cells = cells
        self.solution = solution
    }

    subscript(row: Int, col: Int) -> Cell {
        get { cells[row][col] }
        set { cells[row][col] = newValue }
    }

    /// How many units the correct digit at (row, col) has just finished:
    /// its row, column and box once every cell in them is right, plus the
    /// digit itself once all nine are placed.
    func unitsCompleted(at row: Int, col: Int) -> Int {
        func isRight(_ r: Int, _ c: Int) -> Bool { cells[r][c].value == solution[r][c] }
        let boxRow = (row / 3) * 3, boxCol = (col / 3) * 3
        let digit = solution[row][col]
        let finished = [
            (0..<9).allSatisfy { isRight(row, $0) },
            (0..<9).allSatisfy { isRight($0, col) },
            (0..<9).allSatisfy { isRight(boxRow + $0 / 3, boxCol + $0 % 3) },
            (0..<81).allSatisfy { solution[$0 / 9][$0 % 9] != digit || isRight($0 / 9, $0 % 9) },
        ]
        return finished.filter { $0 }.count
    }

    /// True only when every cell matches the solution exactly.
    var isSolved: Bool {
        for r in 0..<9 {
            for c in 0..<9 {
                if cells[r][c].value != solution[r][c] { return false }
            }
        }
        return true
    }
}
