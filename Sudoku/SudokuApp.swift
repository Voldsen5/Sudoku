import SwiftUI

@main
struct SudokuApp: App {
    init() {
        Theme.styleNavigationBars()
        #if DEBUG
        Self.configureForUITesting()
        #endif
    }

    #if DEBUG
    /// UI tests launch with `-ui-testing` to keep saved games and stats in
    /// their own store, and add `-ui-reset` to start that store empty.
    private static func configureForUITesting() {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-ui-testing") else { return }
        let suite = "ui-testing"
        if arguments.contains("-ui-reset") {
            UserDefaults.standard.removePersistentDomain(forName: suite)
        }
        guard let defaults = UserDefaults(suiteName: suite) else { return }
        GamePersistence.defaults = defaults
        StatsStore.defaults = defaults
        Haptics.defaults = defaults
    }
    #endif

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
