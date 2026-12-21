import Foundation
import Testing

@testable import tdgCoreWidget

@MainActor
struct WidgetDataChangeTests {
    private let store = TestPreferences()
    private let preferences: CloudPreferences
    private let signals: Signals

    final class Signals {
        var count = 0
        var externalChangeSeen = false
    }

    init() {
        preferences = CloudPreferences(
            store: store, timeProvider: MockTimeProvider(fixedNow: Date(timeIntervalSince1970: 1_797_700_000)))
        let signals = Signals()
        preferences.onWidgetDataChange = { signals.count += 1 }
        self.signals = signals
    }

    @Test func newStreakIsSignalled() {
        preferences.daysOfCompassCheck = 7

        #expect(signals.count == 1)
    }

    @Test func newCompassCheckDateIsSignalled() {
        preferences.lastCompassCheck = Date(timeIntervalSince1970: 1_797_800_000)

        #expect(signals.count == 1)
    }

    @Test func changedPriorityIsSignalled() {
        preferences.setPriority(nr: 1, value: "Write the report")
        preferences.setPriorityUUID(nr: 1, value: "A-UUID")

        #expect(signals.count == 2)
    }

    @Test func unchangedPriorityIsNotSignalled() {
        preferences.setPriority(nr: 1, value: "Write the report")
        preferences.setPriorityUUID(nr: 1, value: "A-UUID")
        signals.count = 0

        preferences.setPriority(nr: 1, value: "Write the report")
        preferences.setPriorityUUID(nr: 1, value: "A-UUID")
        preferences.setPriority(nr: 2, value: "")

        #expect(signals.count == 0)
    }

    @Test func preferencesWidgetsDoNotShowAreNotSignalled() {
        preferences.expiryAfter = 40
        preferences.notificationsEnabled = false
        preferences.longestStreak = 12
        preferences.currentCompassCheckStepId = "plan"

        #expect(signals.count == 0)
    }

    @Test func externalChangeIsSignalledAfterTheSyncHandlerRan() {
        preferences.onExternalChange = { [signals] in signals.externalChangeSeen = signals.count == 0 }

        store.simulateExternalChange()

        #expect(signals.externalChangeSeen)
        #expect(signals.count == 1)
    }
}
