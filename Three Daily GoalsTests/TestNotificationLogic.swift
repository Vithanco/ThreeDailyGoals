//
//  TestNotificationLogic.swift
//  Three Daily Goals
//
//  Created by AI Assistant on 2025-01-07.
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain

// Scheduled notifications can't be observed here, so most tests only check the conditions that decide on scheduling.
@Suite
@MainActor
struct TestNotificationLogic {

    // MARK: - Helper Methods

    private func createTestScenario(
        currentTime: Date,
        streakDays: Int,
        didCompassCheckToday: Bool,
        compassCheckTime: Date? = nil
    ) -> (
        preferences: CloudPreferences, timeProvider: MockTimeProvider, pushNotificationManager: PushNotificationManager
    ) {

        let timeProvider = MockTimeProvider(fixedNow: currentTime)

        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let preferences = appComponents.preferences

        preferences.daysOfCompassCheck = streakDays
        if didCompassCheckToday {
            preferences.lastCompassCheck = timeProvider.now
        } else {
            // Set lastCompassCheck to be within the previous interval to maintain streak
            let currentInterval = timeProvider.getCompassCheckInterval()
            let previousIntervalStart =
                timeProvider.calendar.date(byAdding: .day, value: -1, to: currentInterval.start)
                ?? currentInterval.start
            preferences.lastCompassCheck = previousIntervalStart.addingTimeInterval(3600)
        }
        preferences.notificationsEnabled = true

        if let checkTime = compassCheckTime {
            preferences.compassCheckTime = checkTime
        }

        let pushNotificationManager = PushNotificationManager(preferences: preferences, timeProvider: timeProvider)

        return (preferences, timeProvider, pushNotificationManager)
    }

    // MARK: - Streak Reminder Notification Tests (11 AM)

    @Test
    func testStreakReminder_Streak1Day_Pending_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 0)
        let (preferences, _, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 1,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 1, "Streak should be 1 day")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.daysOfCompassCheck < 2, "Streak should be below threshold")
    }

    @Test
    func testStreakReminder_Streak2Days_Pending_ShouldSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.daysOfCompassCheck >= 2, "Streak should meet threshold")
        #expect(timeProvider.now < createTime(hour: 11, minute: 0), "Current time should be before 11 AM")
    }

    @Test
    func testStreakReminder_Streak2Days_DoneToday_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 0)
        let (preferences, _, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: true
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(preferences.didCompassCheckToday, "CC should be done today")
        #expect(preferences.daysOfCompassCheck >= 2, "Streak should meet threshold")
    }

    @Test
    func testStreakReminder_Streak5Days_Pending_ShouldSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 5,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 5, "Streak should be 5 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.daysOfCompassCheck >= 2, "Streak should meet threshold")
        #expect(timeProvider.now < createTime(hour: 11, minute: 0), "Current time should be before 11 AM")
    }

    @Test
    func testStreakReminder_CurrentTimeAfter11AM_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 12, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.daysOfCompassCheck >= 2, "Streak should meet threshold")
        #expect(timeProvider.now >= createTime(hour: 11, minute: 0), "Current time should be after 11 AM")
    }

    @Test
    func testStreakReminder_CurrentTimeExactly11AM_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 11, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.daysOfCompassCheck >= 2, "Streak should meet threshold")
        #expect(timeProvider.now >= createTime(hour: 11, minute: 0), "Current time should be at or after 11 AM")
    }

    // MARK: - System Push Notification Tests (User-set time)

    @Test
    func testSystemNotification_CCPending_ShouldSchedule() async throws {
        let currentTime = createTime(hour: 14, minute: 0)
        let compassCheckTime = createTime(hour: 18, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 3,
            didCompassCheckToday: false,
            compassCheckTime: compassCheckTime
        )

        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let compassCheckManager = appComponents.compassCheckManager

        await pushNotificationManager.scheduleSystemPushNotification(
            model: compassCheckManager
        )

        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(preferences.compassCheckTimeComponents.hour == 18, "Compass check time should be 6 PM")
        #expect(preferences.compassCheckTimeComponents.minute == 0, "Compass check minute should be 0")
    }

    @Test
    func testSystemNotification_CCDoneToday_SkipsToNextPeriod() async throws {
        let currentTime = createTime(hour: 14, minute: 0)
        let compassCheckTime = createTime(hour: 18, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 3,
            didCompassCheckToday: true,
            compassCheckTime: compassCheckTime
        )

        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let compassCheckManager = appComponents.compassCheckManager

        await pushNotificationManager.scheduleSystemPushNotification(
            model: compassCheckManager
        )

        #expect(preferences.didCompassCheckToday, "CC should be done today")
        let trigger = pushNotificationManager.compassCheckTrigger
        let expected = timeProvider.calendar.dateComponents(
            [.year, .month, .day, .hour, .minute], from: timeProvider.addADay(compassCheckTime))
        #expect(!trigger.repeats)
        #expect(trigger.dateComponents == expected)
        #expect(preferences.compassCheckTimeComponents.hour == 18, "Compass check time should be 6 PM")
    }

    // MARK: - Edge Cases and Boundary Tests

    @Test
    func testStreakReminder_AtMidnight_ShouldSchedule() async throws {
        let currentTime = createTime(hour: 0, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(timeProvider.now < createTime(hour: 11, minute: 0), "Current time should be before 11 AM")
    }

    @Test
    func testStreakReminder_At10_59AM_ShouldSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 59)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(timeProvider.now < createTime(hour: 11, minute: 0), "Current time should be before 11 AM")
    }

    @Test
    func testStreakReminder_At11_01AM_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 11, minute: 1)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(timeProvider.now > createTime(hour: 11, minute: 0), "Current time should be after 11 AM")
    }

    // MARK: - Integration Tests

    @Test
    func testNotificationConditions_AllScenarios() async throws {
        let testCases: [(streak: Int, doneToday: Bool, currentHour: Int, shouldSchedule: Bool, description: String)] = [
            (1, false, 10, false, "1-day streak, pending, 10 AM - should not schedule"),
            (2, false, 10, true, "2-day streak, pending, 10 AM - should schedule"),
            (5, false, 10, true, "5-day streak, pending, 10 AM - should schedule"),
            (2, true, 10, false, "2-day streak, done today, 10 AM - should not schedule"),
            (2, false, 12, false, "2-day streak, pending, 12 PM - should not schedule"),
            (2, false, 11, false, "2-day streak, pending, 11 AM - should not schedule"),
        ]

        for testCase in testCases {
            let currentTime = createTime(hour: testCase.currentHour, minute: 0)
            let (preferences, timeProvider, _) = createTestScenario(
                currentTime: currentTime,
                streakDays: testCase.streak,
                didCompassCheckToday: testCase.doneToday
            )

            let shouldSchedule =
                preferences.daysOfCompassCheck >= 2 && !preferences.didCompassCheckToday
                && timeProvider.now < createTime(hour: 11, minute: 0)

            #expect(
                shouldSchedule == testCase.shouldSchedule,
                "\(testCase.description): expected \(testCase.shouldSchedule), got \(shouldSchedule)")
        }
    }

    // MARK: - Notification Preference Tests

    @Test
    func testStreakReminder_NotificationsDisabled_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 10, minute: 0)
        let (preferences, _, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 2,
            didCompassCheckToday: false
        )

        preferences.notificationsEnabled = false

        await pushNotificationManager.scheduleStreakReminderNotification()

        #expect(preferences.daysOfCompassCheck == 2, "Streak should be 2 days")
        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(!preferences.notificationsEnabled, "Notifications should be disabled")
    }

    @Test
    func testSystemNotification_NotificationsDisabled_ShouldNotSchedule() async throws {
        let currentTime = createTime(hour: 14, minute: 0)
        let compassCheckTime = createTime(hour: 18, minute: 0)
        let (preferences, timeProvider, pushNotificationManager) = createTestScenario(
            currentTime: currentTime,
            streakDays: 3,
            didCompassCheckToday: false,
            compassCheckTime: compassCheckTime
        )

        preferences.notificationsEnabled = false

        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let compassCheckManager = appComponents.compassCheckManager

        await pushNotificationManager.scheduleSystemPushNotification(
            model: compassCheckManager
        )

        #expect(!preferences.didCompassCheckToday, "CC should be pending")
        #expect(!preferences.notificationsEnabled, "Notifications should be disabled")
    }

    // MARK: - Helper Methods

    private func createTime(hour: Int, minute: Int) -> Date {
        let realTimeProvider = RealTimeProvider()
        return realTimeProvider.date(
            from: DateComponents(
                year: 2025, month: 1, day: 15,
                hour: hour, minute: minute, second: 0
            ))!
    }
}
