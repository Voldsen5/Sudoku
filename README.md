# Sudoku

A polished, fully native **Sudoku game for iOS**, built from scratch in **SwiftUI** with a clean MVVM architecture. Includes a puzzle generator that guarantees unique solutions, an efficient backtracking solver, a logic-based hint system, and the quality-of-life features you'd expect from a shipping app — pencil marks, undo, lives, persistence, haptics, and stats.

<p align="center">
  <img src="Screenshots/menu.png" width="200" alt="Main menu" />
  <img src="Screenshots/difficulty.png" width="200" alt="Difficulty selection" />
  <img src="Screenshots/gameplay.png" width="200" alt="Gameplay with same-number highlighting" />
  <img src="Screenshots/paused.png" width="200" alt="Paused with blurred board" />
</p>

<p align="center">
  <em>Menu &nbsp;·&nbsp; Difficulty picker &nbsp;·&nbsp; Gameplay (same-number highlighting, notes, a mistake) &nbsp;·&nbsp; Paused (board blurred)</em>
</p>

## Features

- **Unique-solution puzzle generator** across three difficulties (Easy / Medium / Hard), each with a different clue count and hint allowance.
- **Logic-based hints** — instead of revealing a fixed cell, the hint engine finds the *next logically solvable* cell (a "naked single" where only one value can go), so hints teach rather than just fill.
- **Three lives** — wrong entries cost a heart; three mistakes ends the run. Wrong guesses show red and auto-clear on your next correct move.
- **Pencil marks (notes)** with a larger, legible layout and automatic candidate elimination.
- **Undo** any move, note, erase, or hint (without refunding hearts or hints — no cheating the limit).
- **Timer + full persistence** — the game auto-saves on exit *and* when backgrounded, so you can resume exactly where you left off, even after force-quitting.
- **Stats** — best time per difficulty, total wins, and win streaks, all persisted locally.
- **Feedback & polish** — haptics on entry / error / win, same-number highlighting, a blurred board while paused, and portrait lock.

## Design: Atomic Bronze

The app shares its visual language with Overload, a sibling training app: mid-century modern shapes on basalt and bronze. All tokens live in `Sudoku/Views/Theme.swift`, and views never use raw colours or fonts.

- **Colour:** every token has a light value (cream ground, paper board, walnut text) and a dark value (basalt ground, walnut board, cream text); the app follows the system appearance. Bronze `#C9A45C` is the one accent. It is only 2:1 on cream, so it is used as a fill (the primary button, the selected cell, Notes when on) with dark ink and, in light mode, a deep-bronze edge. Bronze text uses `bronzeText`.
- **Digits:** given digits are walnut/cream, your entries bronze, hinted digits olive, mistakes terracotta with an × so they don't rely on colour. Cells in the selected row, column and box get a sand tint; cells with the same digit get a bronze wash.
- **Type:** Jost (bundled, SIL Open Font License) for titles, labels, buttons, the timer and the board's digits; San Francisco for body text. Titles are lowercase with a bronze period ("sudoku.", "medium.", "solved.").
- **Shape:** the atomic card (radius 28 with a tight 8 at bottom leading) for the menu cards and overlays; the board uses the same shape scaled down. Keys are 14-point rounded paper keys; buttons are pills.
- **Ornament:** the atomic starburst on the menu, the pause, win and loading screens.
- **Native structure stays:** the navigation bar, alerts and back button are system components, tinted bronze through the accent colour.

## Architecture

The app follows **MVVM** with a strict separation between pure game logic and the SwiftUI view layer — the entire model/logic layer has **zero UIKit/SwiftUI dependencies** (except a thin haptics wrapper), which keeps it fast to reason about and trivial to unit-test.

```
Sudoku/
├── Models/          Value types: Board, Cell, GameState, Difficulty
├── Services/        Pure logic: solver, generator, persistence, stats, haptics
├── ViewModels/      GameViewModel — the single source of truth (@MainActor, ObservableObject)
└── Views/           SwiftUI: menu, board, cells, number pad, timer
```

### Notable engineering

- **Solver** — recursive backtracking enhanced with the **Minimum Remaining Values (MRV)** heuristic and **bitmask candidate tracking**, so it always expands the most-constrained cell first. This makes both solving and the uniqueness check dramatically faster than a naïve left-to-right scan.
- **Generator** — builds a full solution from independent diagonal boxes, then removes cells one at a time, re-running a **2-solution-limited counter** to guarantee the puzzle stays uniquely solvable. Bounded by a deadline so generation can never hang — worst case it yields a slightly easier (but always valid) puzzle instead of spinning.
- **Correctness by construction** — the win check compares the board against the stored solution rather than trusting a "no duplicates" heuristic, so the game can never be won with a wrong cell on the board.
- **Concurrency** — puzzle generation runs on a detached background task and hands the result back to the `@MainActor` view model, keeping the UI responsive during generation.

## Tech

| | |
|---|---|
| Language | Swift 5 |
| UI | SwiftUI |
| Architecture | MVVM |
| Platform | iPhone |
| Min. iOS | 17.0 |
| Persistence | `UserDefaults` + `Codable` |
| Testing | XCTest |
| Dependencies | None |

## Testing

**Unit tests** (`SudokuTests`) cover the solver, the generator (unique solutions at every difficulty), the logic grader, and the view-model game logic: lives, notes, hints, undo, save and resume, and stats.

**UI tests** (`SudokuUITests`) play the app end to end like a person: they read the board through VoiceOver's labels, solve it, and tap cells and keys. They cover winning, losing on three mistakes, notes/erase/undo, hints, pause, backgrounding, and save and resume across relaunches. Apple's accessibility audit runs on every screen, and the layout is checked at the default and the largest text size. Debug builds accept `-ui-testing -ui-reset` so each test starts from an empty, separate store.

```bash
xcodebuild test \
  -project Sudoku.xcodeproj \
  -scheme Sudoku \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Getting started

1. Open `Sudoku.xcodeproj` in Xcode 15+.
2. Select an iOS Simulator (or a device).
3. Build & run (`⌘R`).
