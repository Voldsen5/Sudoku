import CoreHaptics
import UIKit

/// What just happened in the game, each with its own feel, so the player can
/// tell moves apart without looking.
enum Feedback: Equatable {
    /// A different cell was selected: the faintest tick.
    case select
    /// A correct digit (or a hint) went in: a firm, round tap.
    case place
    /// A note was added or removed: a soft, quiet tap.
    case note
    /// Erase or undo: a short, crisp tap.
    case remove
    /// Notes mode switched on or off.
    case toggle
    /// A wrong digit cost a life.
    case mistake
    /// The last life went: a heavy thud that fades out.
    case gameOver
    /// A correct digit finished `units` rows, columns, boxes or digits at
    /// once: a double pulse, and one more pulse for each extra unit (up to 3).
    case completed(units: Int)
    /// The puzzle is solved: a rising ripple.
    case win
}

/// Plays `Feedback`. Simple taps use UIKit's generators, kept ready so they
/// fire without lag; the longer patterns use Core Haptics.
@MainActor
enum Haptics {
    // MARK: Setting

    nonisolated(unsafe) static var defaults = UserDefaults.standard
    private static let enabledKey = "hapticsEnabled"

    /// The player's on/off choice. On unless they turned it off.
    static var isEnabled: Bool {
        get { defaults.object(forKey: enabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: enabledKey) }
    }

    #if DEBUG
    /// Everything asked for, played or not, so tests can check which feel
    /// each move gets.
    static var log: [Feedback] = []
    #endif

    // MARK: Playing

    private static let selection = UISelectionFeedbackGenerator()
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notification = UINotificationFeedbackGenerator()

    static func play(_ feedback: Feedback) {
        #if DEBUG
        log.append(feedback)
        #endif
        guard isEnabled else { return }

        switch feedback {
        case .select:
            selection.selectionChanged()
            selection.prepare()
        case .place:
            medium.impactOccurred(intensity: 0.8)
            medium.prepare()
        case .note:
            soft.impactOccurred(intensity: 0.5)
            soft.prepare()
        case .remove:
            rigid.impactOccurred(intensity: 0.6)
            rigid.prepare()
        case .toggle:
            rigid.impactOccurred(intensity: 0.4)
            rigid.prepare()
        case .mistake:
            notification.notificationOccurred(.error)
            notification.prepare()
        case .gameOver:
            playPattern(gameOverPattern) { notification.notificationOccurred(.error) }
        case .completed(let units):
            playPattern(completedPattern(units: units)) { medium.impactOccurred(intensity: 1) }
        case .win:
            playPattern(winPattern) { notification.notificationOccurred(.success) }
        }
    }

    /// Wakes the Taptic Engine so the next taps land without delay. Call when
    /// the player is about to act, such as when the board appears. It stays
    /// ready for a few seconds.
    static func prepare() {
        guard isEnabled else { return }
        selection.prepare()
        medium.prepare()
        soft.prepare()
        rigid.prepare()
        notification.prepare()
        startEngine()
    }

    // MARK: Core Haptics

    private static var engine: CHHapticEngine?

    /// Starts (or restarts) the engine for patterns. Returns nil on hardware
    /// without haptics, such as the simulator.
    @discardableResult
    private static func startEngine() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        if engine == nil {
            guard let created = try? CHHapticEngine() else { return nil }
            // Lets iOS power the engine down when idle; it is started again
            // before each pattern.
            created.isAutoShutdownEnabled = true
            created.playsHapticsOnly = true
            created.resetHandler = { [weak created] in try? created?.start() }
            engine = created
        }
        do {
            try engine?.start()
        } catch {
            engine = nil
        }
        return engine
    }

    private static func playPattern(_ pattern: CHHapticPattern?, fallback: () -> Void) {
        guard let pattern, let engine = startEngine(),
              let player = try? engine.makePlayer(with: pattern) else {
            fallback()
            return
        }
        do {
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            fallback()
        }
    }

    private static func tap(at time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticTransient, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
        ], relativeTime: time)
    }

    /// A quick double pulse, each a little stronger, with one more pulse for
    /// each extra unit finished by the same move.
    private static func completedPattern(units: Int) -> CHHapticPattern? {
        let count = min(max(units, 1), 3)
        let pulses = (0...count).map { i in
            tap(at: Double(i) * 0.09, intensity: 0.65 + 0.35 * Float(i) / Float(count), sharpness: 0.55)
        }
        return try? CHHapticPattern(events: pulses, parameters: [])
    }

    /// Six taps rising in strength and brightness, then a short swell that
    /// fades.
    private static var winPattern: CHHapticPattern? {
        var events = (0..<6).map { i in
            tap(at: Double(i) * 0.07, intensity: 0.35 + 0.13 * Float(i), sharpness: 0.3 + 0.1 * Float(i))
        }
        events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4),
        ], relativeTime: 0.45, duration: 0.35))
        let fade = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
            .init(relativeTime: 0, value: 1),
            .init(relativeTime: 0.35, value: 0),
        ], relativeTime: 0.45)
        return try? CHHapticPattern(events: events, parameterCurves: [fade])
    }

    /// A heavy, dull thud and a low rumble that dies away.
    private static var gameOverPattern: CHHapticPattern? {
        let events = [
            tap(at: 0, intensity: 1, sharpness: 0.15),
            CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05),
            ], relativeTime: 0.05, duration: 0.5),
        ]
        let fade = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
            .init(relativeTime: 0, value: 1),
            .init(relativeTime: 0.5, value: 0),
        ], relativeTime: 0.05)
        return try? CHHapticPattern(events: events, parameterCurves: [fade])
    }
}
