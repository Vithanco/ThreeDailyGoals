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

    @Test func finishedCompassCheckIsSignalledOnce() {
        preferences.recordCompassCheck()
        preferences.recordCompassCheck()

        #expect(preferences.daysOfCompassCheck == 1)
        #expect(signals.count == 1)
    }

    @Test func changedPrioritiesAreSignalledOnce() {
        preferences.setPriorities([("Write the report", "A-UUID"), ("Call the bank", "B-UUID")])

        #expect(signals.count == 1)
    }

    @Test func unchangedPrioritiesAreNotSignalled() {
        preferences.setPriorities([("Write the report", "A-UUID")])
        signals.count = 0

        preferences.setPriorities([("Write the report", "A-UUID")])

        #expect(signals.count == 0)
    }

    @Test func removedPriorityIsCleared() {
        preferences.setPriorities([("Write the report", "A-UUID"), ("Call the bank", "B-UUID")])

        preferences.setPriorities([("Write the report", "A-UUID")])

        #expect(preferences.getPriority(nr: 2) == "")
        #expect(preferences.getPriorityUUID(nr: 2) == "")
    }

    @Test func preferencesWidgetsDoNotShowAreNotSignalled() {
        preferences.expiryAfter = 40
        preferences.notificationsEnabled = false
        preferences.longestStreak = 12
        preferences.currentCompassCheckStepId = "plan"

        #expect(signals.count == 0)
    }

    @Test func externalChangeIsSignalledAfterTheSyncHandlerRan() {
        var signalsBeforeSyncHandler: Int?
        preferences.onExternalChange = { [signals] in signalsBeforeSyncHandler = signals.count }

        store.simulateExternalChange()

        #expect(signalsBeforeSyncHandler == 0)
        #expect(signals.count == 1)
    }
}
