import SwiftUI

struct GameView: View {
    let vm: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// An overlay covers the board, so VoiceOver should only reach the overlay.
    private var isOverlayShown: Bool {
        vm.isLoading || vm.gameState.status != .playing
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                header
                    .padding(.horizontal)
                    .accessibilityHidden(isOverlayShown || vm.isHintSpotlit)

                BoardView(vm: vm)
                    .padding(.horizontal, 8)
                    .blur(radius: vm.gameState.status == .paused ? 18 : 0)
                    // A container, so each cell keeps its own label.
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Sudoku board")
                    .accessibilityHidden(isOverlayShown)

                if let message = vm.hintMessage {
                    HintBanner(message: message)
                        .anchorPreference(key: SpotlightHoles.self, value: .bounds) {
                            [SpotlightHole(anchor: $0) { banner in
                                RoundedRectangle(cornerRadius: Theme.tileRadius + 3)
                                    .path(in: banner.insetBy(dx: -3, dy: -3))
                            }]
                        }
                        .padding(.horizontal)
                        .accessibilityHidden(isOverlayShown)
                        .transition(.opacity)
                }

                if vm.gameState.status == .playing || vm.gameState.status == .paused {
                    NumberPadView(vm: vm)
                        .accessibilityHidden(isOverlayShown || vm.isHintSpotlit)
                }

                Spacer()
            }
            .padding(.top, 8)
            // While a hint is explained, dim everything but its cell and the
            // explanation; a tap anywhere closes it.
            .overlayPreferenceValue(SpotlightHoles.self) { holes in
                GeometryReader { proxy in
                    if vm.isHintSpotlit {
                        Spotlight(
                            holes: holes.map { $0.path(proxy[$0.anchor]) },
                            onDismiss: vm.dismissHint
                        )
                        .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: vm.isHintSpotlit)
            }
            .animation(.easeInOut(duration: 0.2), value: vm.hintMessage)
            .brandNavigationTitle(vm.gameState.difficulty.displayName, dimmed: vm.isHintSpotlit)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        vm.saveAndExit()
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Menu")
                        }
                        .opacity(vm.isHintSpotlit ? Theme.spotlightDimmedOpacity : 1)
                        .animation(.easeInOut(duration: 0.25), value: vm.isHintSpotlit)
                    }
                }
                .withoutGlassBubble()
            }

            if vm.gameState.status == .paused {
                Theme.background.opacity(0.55)
                    .ignoresSafeArea()
                OverlayCard {
                    Starburst(lineWidth: 2.5)
                        .foregroundStyle(Theme.bronzeText)
                        .frame(width: 56, height: 56)
                    BrandTitle(word: "Paused", size: 34, style: .largeTitle)
                    TimerView(seconds: vm.gameState.elapsedSeconds)
                    Button("Resume") { vm.togglePause() }
                        .buttonStyle(.bronze)
                }
            }

            if vm.gameState.status == .won {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                WinCard(
                    seconds: vm.gameState.elapsedSeconds,
                    isNewBestTime: vm.isNewBestTime,
                    streak: StatsStore.load().currentStreak,
                    onNewGame: { dismiss() }
                )
                .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            }

            if vm.gameState.status == .lost {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                OverlayCard {
                    Image(systemName: "heart.slash")
                        .font(.system(size: 44, weight: .medium))
                        .foregroundStyle(Theme.terracotta)
                        .accessibilityHidden(true)
                    BrandTitle(word: "Game over", size: 34, style: .largeTitle)
                    Text("\(GameState.maxMistakes) mistakes — better luck next time!")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                    Button("Try Again") { dismiss() }
                        .buttonStyle(.bronze)
                }
            }

            if vm.isLoading {
                Theme.background.opacity(0.92)
                    .ignoresSafeArea()
                LoadingView()
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35),
                   value: vm.gameState.status == .won)
        .task {
            Haptics.prepare()
            if vm.isResumed {
                vm.startTimer()
            } else {
                await vm.startGame()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active { vm.pauseIfPlaying() }
            if newPhase == .active { Haptics.prepare() }
            if newPhase == .background { vm.persist() }
        }
        .onChange(of: vm.hintMessage) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    /// Time on the left, lives in the middle, pause on the right. The two
    /// labels share a top edge so their eyebrows line up.
    private var header: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow("Time")
                TimerView(seconds: vm.gameState.elapsedSeconds)
            }
            .accessibilityElement(children: .combine)
            .frame(maxWidth: .infinity, alignment: .leading)

            // One element, at least 44 points tall like the pause key beside it.
            VStack(spacing: 6) {
                Eyebrow("Lives")
                MistakeView(count: vm.gameState.mistakeCount)
            }
            .frame(minWidth: 88, minHeight: 44, alignment: .top)
            .accessibilityElement(children: .combine)

            Button {
                vm.togglePause()
            } label: {
                Image(systemName: vm.gameState.status == .paused ? "play.fill" : "pause.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.key)
            .accessibilityLabel(vm.gameState.status == .paused ? "Resume" : "Pause")
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        // Like the number pad, the header stops growing at the first
        // accessibility size so the board keeps its width; the time and
        // lives show the large content viewer on a long press instead.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityShowsLargeContentViewer()
    }
}

/// A cut-out in the hint spotlight: the hinted cell or the explanation.
/// `path` draws it from where `anchor` lands on screen.
struct SpotlightHole: Sendable {
    let anchor: Anchor<CGRect>
    let path: @Sendable (CGRect) -> Path
}

struct SpotlightHoles: PreferenceKey {
    static let defaultValue: [SpotlightHole] = []
    static func reduce(value: inout [SpotlightHole], nextValue: () -> [SpotlightHole]) {
        value.append(contentsOf: nextValue())
    }
}

/// Dims the screen except for `holes`. Taps on the dimmed part close the
/// hint; taps in a hole reach what is underneath.
private struct Spotlight: View {
    let holes: [Path]
    let onDismiss: () -> Void

    var body: some View {
        let shape = SpotlightShape(holes: holes)
        shape
            .fill(Theme.background.opacity(Theme.spotlightDim), style: FillStyle(eoFill: true))
            .contentShape(shape, eoFill: true)
            .onTapGesture(perform: onDismiss)
            .accessibilityElement()
            .accessibilityLabel("Close hint")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("hint-dismiss")
            .accessibilityAction { onDismiss() }
            .accessibilityAction(.escape) { onDismiss() }
    }
}

private struct SpotlightShape: Shape {
    let holes: [Path]

    func path(in rect: CGRect) -> Path {
        // Reaches well past the edges so the safe areas are dimmed too.
        var path = Path(rect.insetBy(dx: -1000, dy: -1000))
        for hole in holes { path.addPath(hole) }
        return path
    }
}

/// The explanation for the last hint, edged in olive like hinted digits.
private struct HintBanner: View {
    let message: String

    var body: some View {
        Label {
            Text(message)
                .foregroundStyle(Theme.text)
        } icon: {
            Image(systemName: "lightbulb.fill")
                .foregroundStyle(Theme.olive)
        }
        .font(.subheadline)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: .rect(cornerRadius: Theme.tileRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.tileRadius).strokeBorder(Theme.olive, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("hint-banner")
    }
}

/// A solid atomic card over the board (rather than text over a dimmed board),
/// so it stays easy to read in both light and dark mode.
private struct OverlayCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 18) {
            content
        }
        .padding(28)
        .frame(maxWidth: 340)
        .atomicCard()
        .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}

private struct WinCard: View {
    let seconds: Int
    let isNewBestTime: Bool
    let streak: Int
    let onNewGame: () -> Void

    var body: some View {
        OverlayCard {
            Starburst(lineWidth: 2.5)
                .foregroundStyle(Theme.bronzeText)
                .frame(width: 64, height: 64)

            BrandTitle(word: "Solved", size: 34, style: .largeTitle)

            HStack(spacing: 12) {
                StatTile(title: "Time", value: formatClock(seconds))
                StatTile(title: "Win streak", value: "\(streak)")
            }

            if isNewBestTime {
                Label("New best time", systemImage: "trophy.fill")
                    .font(Theme.jost(16, .semibold, relativeTo: .headline))
                    .foregroundStyle(Theme.bronzeText)
            }

            Button(action: onNewGame) {
                Text("New Game")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bronze)
        }
    }
}

private struct LoadingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spinning = false

    var body: some View {
        VStack(spacing: 16) {
            Starburst(lineWidth: 2.5)
                .foregroundStyle(Theme.bronzeText)
                .frame(width: 56, height: 56)
                .rotationEffect(.degrees(spinning ? 360 : 0))
                .animation(reduceMotion ? nil : .linear(duration: 6).repeatForever(autoreverses: false), value: spinning)
            Text("Generating puzzle…")
                .font(Theme.jost(16, .medium, relativeTo: .subheadline))
                .foregroundStyle(Theme.textSecondary)
        }
        .onAppear { spinning = true }
    }
}

private struct MistakeView: View {
    let count: Int

    var body: some View {
        let livesRemaining = GameState.maxMistakes - count
        HStack(spacing: 6) {
            ForEach(0..<GameState.maxMistakes, id: \.self) { i in
                let alive = i < livesRemaining
                Image(systemName: alive ? "heart.fill" : "heart")
                    .font(.system(size: 18))
                    .foregroundStyle(alive ? Theme.terracotta : Theme.grainStrong)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(livesRemaining) of \(GameState.maxMistakes) lives left")
    }
}

