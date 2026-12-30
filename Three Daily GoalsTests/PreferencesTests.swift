//
//  PreferencesTests.swift
//  Three Daily GoalsTests
//
//  Created by Klaus Kneupner on 30/01/2024.
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@Suite
struct PreferencesTests {

    @Test
    @MainActor
    func testDates() throws {
        let tester = TestPreferences()
        let preferences = CloudPreferences(store: tester, timeProvider: RealTimeProvider())
        let timeProvider = RealTimeProvider()
        var date = timeProvider.todayAt(hour: 23, min: 59)
        debugPrint("Date is : \(date.formatted())")
        #expect(timeProvider.component(.second, from: date) == 0)
        #expect(timeProvider.component(.minute, from: date) == 59)
        #expect(timeProvider.component(.hour, from: date) == 23)

        preferences.compassCheckTime = date
        #expect(preferences.compassCheckTime == date)
        #expect(tester.int(forKey: StorageKeys.compassCheckTimeHour) == 23)
        #expect(tester.int(forKey: StorageKeys.compassCheckTimeMinute) == 59)
        var newDate = preferences.compassCheckTime
        debugPrint(
            "Time is : \(stdOnlyTimeFormat.format(newDate)), date is: \(stdOnlyDateFormat.format(newDate))"
        )
        #expect(newDate > Date.now)
        #expect(newDate != timeProvider.today)
        #expect(newDate <= Date.now.addingTimeInterval(Seconds.fullDay))
        #expect(23 == timeProvider.hour(of: newDate))
        #expect(59 == timeProvider.minute(of: newDate))
        #expect(timeProvider.isToday(newDate) || timeProvider.isDateInTomorrow(newDate))

        date = timeProvider.todayAt(hour: 0, min: 1)
        preferences.compassCheckTime = date
        #expect(tester.int(forKey: StorageKeys.compassCheckTimeHour) == 0)
        #expect(tester.int(forKey: StorageKeys.compassCheckTimeMinute) == 1)
        newDate = preferences.nextCompassCheckTime
        debugPrint(
            "Time is : \(stdOnlyTimeFormat.format(newDate)), date is: \(stdOnlyDateFormat.format(newDate))"
        )
        #expect(newDate > Date.now)
        #expect(preferences.compassCheckTime < Date.now)
        #expect(newDate != timeProvider.today)
        #expect(newDate <= Date.now.addingTimeInterval(Seconds.fullDay))
        #expect(0 == timeProvider.component(.hour, from: newDate))
        #expect(1 == timeProvider.component(.minute, from: newDate))
        #expect(timeProvider.isToday(newDate) || timeProvider.isDateInTomorrow(newDate))

        date = Date.now
        preferences.lastCompassCheck = date
        newDate = preferences.nextCompassCheckTime
        debugPrint(
            "Time is : \(stdOnlyTimeFormat.format(newDate)), date is: \(stdOnlyDateFormat.format(newDate))"
        )
        #expect(newDate > Date.now)
        #expect(newDate != timeProvider.today)
        #expect(newDate <= Date.now.addingTimeInterval(Seconds.fullDay))
        #expect(timeProvider.isToday(newDate) || timeProvider.isDateInTomorrow(newDate))
    }

}

@Suite
@MainActor
struct CloudPreferencesSyncTests {

    private let store = TestPreferences()
    private let time = MockTimeProvider(fixedNow: Date(timeIntervalSince1970: 1_797_700_000))

    private func makePreferences() -> CloudPreferences {
        CloudPreferences(store: store, timeProvider: time)
    }

    @Test
    func onlyExternalChangesNotify() {
        let preferences = makePreferences()
        var notified = false
        preferences.onExternalChange = { notified = true }
        preferences.expiryAfter = 40
        #expect(!notified)

        store.set(60, forKey: .expiryAfter)
        store.simulateExternalChange()

        #expect(notified)
        #expect(preferences.expiryAfter == 60)
    }

    @Test
    func missingExpiryKeepsTheDefaultAfterAnExternalChange() {
        let preferences = makePreferences()
        store.set(nil as String?, forKey: .expiryAfter)

        store.simulateExternalChange()

        #expect(preferences.expiryAfter == 30)
    }

    @Test
    func datesAreStoredIndependentlyOfTheDeviceLocale() {
        makePreferences().lastCompassCheck = time.now

        #expect(store.string(forKey: .lastCompassCheckString) == "2026-12-19T17:06:40Z")
        #expect(makePreferences().lastCompassCheck == time.now)
    }

    @Test(arguments: ["en_US", "en_GB", "de_DE"])
    func datesWrittenByOlderVersionsAreStillRead(localeIdentifier: String) throws {
        let legacy = DateFormatter()
        legacy.locale = Locale(identifier: localeIdentifier)
        legacy.dateStyle = .medium
        legacy.timeStyle = .short
        store.set(legacy.string(from: time.now), forKey: .lastCompassCheckString)

        let read = makePreferences().lastCompassCheck

        #expect(abs(read.timeIntervalSince(time.now)) < 60)
    }

    @Test
    func unreadableDateDoesNotCountAsDoneToday() {
        store.set("not a date", forKey: .lastCompassCheckString)

        #expect(!makePreferences().didCompassCheckToday)
    }

    @Test
    func noCompassCheckYetIsPendingWithoutAStreak() {
        let preferences = makePreferences()

        #expect(!preferences.didCompassCheckToday)
        #expect(!preferences.isStreakActive)
        #expect(preferences.daysOfCompassCheck == 0)
    }

    // MARK: - Streaks from two devices

    private func daysAgo(_ days: Int) -> Date {
        time.getDate(hoursPrior: 24 * days)
    }

    private func receive(streak: Int, longest: Int, lastCheck: Date) {
        store.set(streak, forKey: .daysOfCompassCheck)
        store.set(longest, forKey: .longestStreak)
        store.set(lastCheck, forKey: .lastCompassCheckString)
        store.simulateExternalChange()
    }

    private func preferences(streak: Int, lastCheck: Date) -> CloudPreferences {
        let preferences = makePreferences()
        preferences.daysOfCompassCheck = streak
        preferences.longestStreak = streak
        preferences.lastCompassCheck = lastCheck
        return preferences
    }

    @Test
    func checkOnANewDeviceContinuesTheStreakThatArrivesLater() {
        let newDevice = preferences(streak: 1, lastCheck: time.now)

        receive(streak: 10, longest: 10, lastCheck: daysAgo(1))

        #expect(newDevice.didCompassCheckToday)
        #expect(newDevice.daysOfCompassCheck == 11)
        #expect(newDevice.longestStreak == 11)
        #expect(makePreferences().daysOfCompassCheck == 11)
        #expect(makePreferences().lastCompassCheck == time.now)
    }

    @Test
    func streakOfOneFromANewDeviceDoesNotReplaceTheRealOne() {
        let oldDevice = preferences(streak: 10, lastCheck: daysAgo(1))

        receive(streak: 1, longest: 1, lastCheck: time.now)

        #expect(oldDevice.didCompassCheckToday)
        #expect(oldDevice.daysOfCompassCheck == 11)
        #expect(oldDevice.longestStreak == 11)
        #expect(makePreferences().daysOfCompassCheck == 11)
    }

    @Test
    func checksOnBothDevicesInOnePeriodCountOnce() {
        let newDevice = preferences(streak: 1, lastCheck: time.now)

        receive(streak: 11, longest: 11, lastCheck: time.now.addingTimeInterval(-60))
        store.simulateExternalChange()

        #expect(newDevice.daysOfCompassCheck == 11)
    }

    @Test
    func brokenStreakIsNotRevivedByACheckOnANewDevice() {
        let newDevice = preferences(streak: 1, lastCheck: time.now)

        receive(streak: 10, longest: 12, lastCheck: daysAgo(3))

        #expect(newDevice.didCompassCheckToday)
        #expect(newDevice.daysOfCompassCheck == 1)
        #expect(newDevice.longestStreak == 12)
    }

    @Test
    func checkFinishedOnAnotherDeviceIsTakenOverAsIs() {
        let device = preferences(streak: 10, lastCheck: daysAgo(1))

        receive(streak: 11, longest: 15, lastCheck: time.now)

        #expect(device.daysOfCompassCheck == 11)
        #expect(device.longestStreak == 15)
    }

    @Test
    func longestStreakSurvivesAShorterOneFromANewDevice() {
        let oldDevice = preferences(streak: 10, lastCheck: daysAgo(1))
        oldDevice.longestStreak = 40

        receive(streak: 1, longest: 1, lastCheck: time.now)

        #expect(oldDevice.longestStreak == 40)
        #expect(makePreferences().longestStreak == 40)
    }

    @Test
    func longerLongestStreakFromAnotherDeviceIsTakenOver() {
        let newDevice = preferences(streak: 1, lastCheck: time.now)

        receive(streak: 1, longest: 40, lastCheck: time.now)

        #expect(newDevice.longestStreak == 40)
        #expect(makePreferences().longestStreak == 40)
    }

    @Test
    func nextReminderFallsIntoTheNextPeriodOnceDone() {
        let preferences = makePreferences()
        preferences.compassCheckTime = time.todayAt(hour: 18, min: 0)
        preferences.lastCompassCheck = time.now

        let next = preferences.firstCompassCheckTimeOfNextPeriod

        #expect(next >= time.getCompassCheckInterval().end)
        #expect(next == time.todayAt(hour: 18, min: 0) || next == time.addADay(time.todayAt(hour: 18, min: 0)))
        #expect(next.timeIntervalSince(time.getCompassCheckInterval().end) < Seconds.fullDay)
    }
}

@Suite("Check time")
@MainActor
struct CheckTimeTests {
    private let store = TestPreferences()
    private let time = MockTimeProvider(fixedNow: Date(timeIntervalSince1970: 1_797_700_000))

    @Test("Given no check time was ever chosen, when it is read, then it is 18:00")
    func neverChosen() {
        let preferences = CloudPreferences(store: store, timeProvider: time)
        #expect(preferences.compassCheckTime == time.todayAt(hour: 18, min: 0))
    }

    @Test("Given midnight was chosen, when it is read, then it is 00:00")
    func midnight() {
        CloudPreferences(store: store, timeProvider: time).compassCheckTime = time.todayAt(hour: 0, min: 0)
        let preferences = CloudPreferences(store: store, timeProvider: time)
        #expect(preferences.compassCheckTime == time.todayAt(hour: 0, min: 0))
    }
}
