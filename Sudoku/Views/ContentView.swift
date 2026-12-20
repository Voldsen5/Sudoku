import SwiftUI

struct ContentView: View {
    @State private var showGame = false
    @State private var vm: GameViewModel?
    @State private var savedGame: SavedGame? = nil
    @State private var showOverwriteAlert = false
    @State private var showDifficultyCards = false
    @State private var stats = StatsStore.load()
    @State private var hapticsOn = Haptics.isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
            ScrollView {
                VStack(spacing: 28) {
                    Spacer(minLength: 24)

                    header

                    VStack(spacing: 14) {
                        if let saved = savedGame {
                            resumeCard(saved)
                        }

                        if !showDifficultyCards {
                            newGameButton
                        }
                    }

                    if showDifficultyCards {
                        difficultyPicker
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }

                    Spacer(minLength: 24)

                    if stats.totalWins > 0 {
                        statsRow
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .frame(maxWidth: 480, minHeight: geo.size.height)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    hapticsButton
                }
                .withoutGlassBubble()
            }
            .onAppear {
                savedGame = GamePersistence.load()
                stats = StatsStore.load()
            }
            .navigationDestination(isPresented: $showGame) {
                if let vm {
                    GameView(vm: vm)
                        .onDisappear {
                            savedGame = GamePersistence.load()
                            stats = StatsStore.load()
                        }
                }
            }
        }
        .tint(Theme.bronzeText)
    }

    /// Turns vibration in the game on or off. A tap confirms turning it on.
    private var hapticsButton: some View {
        Button {
            hapticsOn.toggle()
            Haptics.isEnabled = hapticsOn
            if hapticsOn { Haptics.play(.toggle) }
        } label: {
            Image(systemName: hapticsOn ? "iphone.radiowaves.left.and.right" : "iphone.slash")
                .contentTransition(.symbolEffect(.replace))
        }
        .accessibilityLabel("Haptics")
        .accessibilityValue(hapticsOn ? "On" : "Off")
        .accessibilityHint("Vibration when you play")
        .accessibilityIdentifier("haptics-toggle")
        .accessibilityShowsLargeContentViewer {
            Image(systemName: hapticsOn ? "iphone.radiowaves.left.and.right" : "iphone.slash")
            Text(hapticsOn ? "Haptics on" : "Haptics off")
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            Starburst(lineWidth: 2.5)
                .foregroundStyle(Theme.bronzeText)
                .frame(width: 72, height: 72)
            BrandTitle(word: "Sudoku", size: 52, style: .largeTitle)
            Text("Fill the grid, one number at a time")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    /// The game in progress, raised and edged in bronze: the main action
    /// whenever there is one.
    private func resumeCard(_ saved: SavedGame) -> some View {
        let difficulty = Difficulty(rawValue: saved.difficulty) ?? .medium
        return Button {
            let resumeVM = GameViewModel(difficulty: difficulty)
            resumeVM.resumeGame(from: saved)
            vm = resumeVM
            showGame = true
        } label: {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("In progress · \(difficulty.displayName)")
                    Text("Resume game")
                        .font(Theme.jost(24, .bold, relativeTo: .title2))
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(formatClock(saved.elapsedSeconds))
                        .font(Theme.number)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.onBronze)
                    .frame(width: 52, height: 52)
                    .background(Theme.bronze, in: .circle)
                    .overlay(Circle().strokeBorder(Theme.bronzeEdge, lineWidth: 1.5))
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .atomicCard(fill: Theme.cardRaised, edge: Theme.bronzeText, lineWidth: 1.5)
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Resume \(difficulty.displayName) game, \(formatClock(saved.elapsedSeconds))")
    }

    @ViewBuilder
    private var newGameButton: some View {
        let button = Button {
            if savedGame != nil {
                showOverwriteAlert = true
            } else {
                withAnimation(pickerAnimation) {
                    showDifficultyCards = true
                }
            }
        } label: {
            Text("New Game")
                .frame(maxWidth: .infinity)
        }
        .alert("Abandon current game?", isPresented: $showOverwriteAlert) {
            Button("Abandon & Start New", role: .destructive) {
                GamePersistence.abandon()
                savedGame = nil
                stats = StatsStore.load()
                withAnimation(pickerAnimation) {
                    showDifficultyCards = true
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(stats.currentStreak > 0
                 ? "Your unfinished game will be discarded and counted as a loss, ending your \(stats.currentStreak)-game win streak."
                 : "Your unfinished game will be discarded and counted as a loss.")
        }

        // One bronze action per screen: with a game to resume, New Game steps back.
        if savedGame != nil {
            button.buttonStyle(.outline)
        } else {
            button.buttonStyle(.bronze)
        }
    }

    private var difficultyPicker: some View {
        VStack(spacing: 12) {
            Eyebrow("Choose difficulty")

            ForEach(Difficulty.allCases) { difficulty in
                DifficultyCard(difficulty: difficulty) {
                    startNewGame(difficulty: difficulty)
                }
            }

            Button("Cancel") {
                withAnimation(pickerAnimation) {
                    showDifficultyCards = false
                }
            }
            .font(Theme.jost(16, .semibold, relativeTo: .subheadline))
            .foregroundStyle(Theme.bronzeText)
            .frame(minHeight: 44)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            StatFigure(value: "\(stats.totalWins)", label: "Won")
            Divider().overlay(Theme.grain)
            StatFigure(value: "\(stats.currentStreak)", label: "Streak")
            Divider().overlay(Theme.grain)
            StatFigure(value: "\(stats.bestStreak)", label: "Best streak")
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 16)
        .atomicCard()
    }

    private var pickerAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35)
    }

    private func startNewGame(difficulty: Difficulty) {
        let newVM = GameViewModel(difficulty: difficulty)
        vm = newVM
        // Collapse the picker now (no animation) so it isn't briefly visible
        // behind the game when the user navigates back.
        showDifficultyCards = false
        showGame = true
    }
}

private struct StatFigure: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(Theme.number)
                .foregroundStyle(Theme.text)
            Eyebrow(label)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct DifficultyCard: View {
    let difficulty: Difficulty
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(difficulty.displayName)
                        .font(Theme.jost(21, .bold, relativeTo: .title3))
                        .foregroundStyle(Theme.text)
                    Text(difficulty.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    if let best = StatsStore.bestSeconds(for: difficulty) {
                        Eyebrow("Best \(formatClock(best))")
                            .padding(.top, 4)
                            .accessibilityLabel("Best time \(formatClock(best))")
                    }
                }
                Spacer(minLength: 0)
                Chip(text: difficulty.badge, color: badgeColor)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .atomicCard()
        }
        .buttonStyle(PressableCardStyle())
    }

    private var badgeColor: Color {
        switch difficulty {
        case .easy:   return Theme.olive
        case .medium: return Theme.bronzeText
        case .hard:   return Theme.terracotta
        }
    }
}

/// A card that is itself a button: it sinks slightly while pressed.
private struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(Theme.cardShape)
    }
}
