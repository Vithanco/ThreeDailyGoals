//
//  TestNotificationLogic.swift
//  Three Daily Goals
//
//  Created by AI Assistant on 2025-01-07.
//

import Foundation
import Testing
import UserNotifications

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@MainActor
final class FakeReminderCenter: ReminderCenter {
    weak var delegate: (any UNUserNotificationCenterDelegate)?
    private(set) var requests: [UNNotificationRequest] = []
    var isAllowed: Bool

    init(isAllowed: Bool) {
        self.isAllowed = isAllowed
    }

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { isAllowed }

    func add(_ request: UNNotificationRequest) async throws {
        requests.removeAll { $0.identifier == request.identifier }
        requests.append(request)
    }

    func removeAllPendingNotificationRequests() {
        requests = []
    }
}

@MainActor
struct CheckScenario {
    static let tuesday = 15
    static let wednesday = 16
    static let thursday = 17
    static let friday = 18

    let clock: MovableTimeProvider
    let store = TestPreferences()
    let center: FakeReminderCenter
    let app: AppComponents

    init(now: Date = at(tuesday, 14), checkHour: Int = 18, streak: Int = 5, isAllowed: Bool = true) {
        clock = MovableTimeProvider(now: now)
        center = FakeReminderCenter(isAllowed: isAllowed)
        store.set(checkHour, forKey: .compassCheckTimeHour)
        store.set(0, forKey: .compassCheckTimeMinute)
        app = setupApp(
            isTesting: true, timeProvider: clock, preferences: CloudPreferences(store: store, timeProvider: clock),
            reminderCenter: center)
        app.preferences.daysOfCompassCheck = streak
        app.preferences.lastCompassCheck = Self.at(Self.tuesday - 1, 14)
    }

    /// In January 2030, where the 15th is a Tuesday
    static func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2030, month: 1, day: day, hour: hour, minute: minute))!
    }

    func launch() async {
        app.compassCheckManager.setupCompassCheckNotification()
        await settle()
    }

    func finishCheck() async {
        app.compassCheckManager.endCompassCheck(didFinishCompassCheck: true)
        await settle()
    }

    func chooseLater() async {
        app.compassCheckManager.startCompassCheckNow()
        app.compassCheckManager.cancelCompassCheck()
        await settle()
    }

    func receiveFromAnotherDevice(_ value: Int, for key: StorageKeys) async {
        await receiveFromAnotherDevice { $0.set(value, forKey: key) }
    }

    func receiveFromAnotherDevice(_ change: (TestPreferences) -> Void) async {
        change(store)
        store.simulateExternalChange()
        await settle()
    }

    func settle() async {
        await app.pushNotificationManager.scheduling?.value
        try? await Task.sleep(for: .milliseconds(20))
    }

    var streakReminder: UNNotificationRequest? {
        center.requests.first { $0.content.title.contains("Streak") }
    }

    var dailyReminderTimes: [Date] {
        center.requests.filter { !$0.content.title.contains("Streak") }.compactMap(dueDate).sorted()
    }

    func dueDate(of request: UNNotificationRequest) -> Date? {
        (request.trigger as? UNCalendarNotificationTrigger).flatMap { clock.calendar.date(from: $0.dateComponents) }
    }
}

@Suite("Reminders")
@MainActor
struct TestNotificationLogic {
    private typealias Scenario = CheckScenario

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date { Scenario.at(day, hour, minute) }

    @Test("Given an open check, when reminders are planned, then one is due at 18:00 on each of the next 14 days")
    func openCheck() async {
        let scenario = Scenario()
        await scenario.launch()
        #expect(scenario.dailyReminderTimes == (15...28).map { at($0, 18) })
    }

    @Test("Given it is 19:00, when reminders are planned, then the first is due Wednesday 18:00")
    func checkTimeHasPassed() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 19))
        await scenario.launch()
        #expect(scenario.dailyReminderTimes.first == at(Scenario.wednesday, 18))
    }

    @Test("Given an open check, when it is finished, then the first reminder is due Wednesday 18:00")
    func firstReminderAfterFinishing() async {
        let scenario = Scenario()
        await scenario.finishCheck()
        #expect(scenario.dailyReminderTimes.first == at(Scenario.wednesday, 18))
    }

    @Test("Given an open check, when it is finished, then reminders are due on 14 days in a row")
    func remindersContinueAfterFinishing() async {
        let scenario = Scenario()
        await scenario.finishCheck()
        #expect(scenario.dailyReminderTimes == (16...29).map { at($0, 18) })
    }

    @Test(
        "Given a check time of 08:00, when the check is finished Tuesday 20:00, then the first reminder is due Thursday 08:00"
    )
    func morningCheckFinishedTheEveningBefore() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 20), checkHour: 8)
        await scenario.finishCheck()
        #expect(scenario.dailyReminderTimes.first == at(Scenario.thursday, 8))
    }

    @Test(
        "Given reminders planned three days ago, when the app comes to the front, then they reach 14 days ahead again")
    func comingToTheFront() async {
        let scenario = Scenario()
        await scenario.launch()
        scenario.clock.now = at(Scenario.friday, 14)
        scenario.app.compassCheckManager.onBecomeActive()
        await scenario.settle()
        #expect(scenario.dailyReminderTimes == (18...31).map { at($0, 18) })
    }

    @Test("Given an open check, when reminders are planned, then the streak reminder is due Wednesday 11:00")
    func streakReminder() async {
        let scenario = Scenario()
        await scenario.launch()
        #expect(scenario.streakReminder.flatMap(scenario.dueDate) == at(Scenario.wednesday, 11))
    }

    @Test("Given an open check, when it is finished, then the streak reminder is due Thursday 11:00")
    func streakReminderAfterFinishing() async {
        let scenario = Scenario()
        await scenario.finishCheck()
        #expect(scenario.streakReminder.flatMap(scenario.dueDate) == at(Scenario.thursday, 11))
    }

    @Test("Given an open check, when it is finished, then the streak reminder mentions 6 days")
    func streakReminderCountsTheFinishedCheck() async {
        let scenario = Scenario()
        await scenario.finishCheck()
        #expect(scenario.streakReminder?.content.body.contains("6-day streak") == true)
    }

    @Test("Given a 1-day streak, when reminders are planned, then there is no streak reminder")
    func shortStreak() async {
        let scenario = Scenario(streak: 1)
        await scenario.launch()
        #expect(scenario.streakReminder == nil)
    }

    @Test("Given it is Wednesday 11:30, when reminders are planned, then there is no streak reminder")
    func tooLateForTheStreakReminder() async {
        let scenario = Scenario(now: at(Scenario.wednesday, 11, 30))
        await scenario.launch()
        #expect(scenario.streakReminder == nil)
    }

    @Test("Given planned reminders, when they are switched off, then none are left")
    func switchedOff() async {
        let scenario = Scenario()
        await scenario.launch()
        scenario.app.preferences.notificationsEnabled = false
        await scenario.settle()
        #expect(scenario.center.requests.isEmpty)
    }

    @Test("Given notifications are denied, when reminders are planned, then there are none")
    func denied() async {
        let scenario = Scenario(isAllowed: false)
        await scenario.launch()
        #expect(scenario.center.requests.isEmpty)
    }

    @Test("Given an open check, when reminders are planned, then each has a sound")
    func sound() async {
        let scenario = Scenario()
        await scenario.launch()
        #expect(!scenario.center.requests.isEmpty)
        #expect(scenario.center.requests.allSatisfy { $0.content.sound != nil })
    }

    private func delegate(of scenario: Scenario) throws -> PushNotificationDelegate {
        try #require(scenario.center.delegate as? PushNotificationDelegate)
    }

    @Test("Given the app is in front, when a reminder arrives, then it is shown")
    func shownInFront() async throws {
        let scenario = Scenario()
        await scenario.launch()
        #expect(try delegate(of: scenario).presentationOptions.contains(.banner))
    }

    @Test("Given the check is on screen, when a reminder arrives, then it is not shown")
    func notShownDuringTheCheck() async throws {
        let scenario = Scenario()
        await scenario.launch()
        scenario.app.compassCheckManager.startCompassCheckNow()
        #expect(try delegate(of: scenario).presentationOptions.isEmpty)
    }

    @Test("Given the app has just launched, when a reminder is tapped, then the check opens")
    func tapAtLaunch() throws {
        let scenario = Scenario()
        try delegate(of: scenario).handleTap(actionIdentifier: UNNotificationDefaultActionIdentifier)
        #expect(scenario.app.uiState.showCompassCheckDialog)
    }
}

@Suite("Note about blocked notifications")
@MainActor
struct TestBlockedNotifications {
    private func switchReminders(_ isOn: Bool, in scenario: CheckScenario) async {
        scenario.app.preferences.notificationsEnabled = !isOn
        await scenario.launch()
        scenario.app.preferences.notificationsEnabled = isOn
        await scenario.settle()
    }

    private func allowAndReturn(to scenario: CheckScenario) async {
        scenario.center.isAllowed = true
        scenario.app.compassCheckManager.onBecomeActive()
        await scenario.settle()
    }

    @Test("Given notifications are denied, when reminders are switched on, then the note is shown")
    func deniedAndOn() async {
        let scenario = CheckScenario(isAllowed: false)
        await switchReminders(true, in: scenario)
        #expect(scenario.app.compassCheckManager.areRemindersBlocked)
    }

    @Test("Given notifications are denied, when reminders are switched off, then there is no note")
    func deniedAndOff() async {
        let scenario = CheckScenario(isAllowed: false)
        await switchReminders(false, in: scenario)
        #expect(!scenario.app.compassCheckManager.areRemindersBlocked)
    }

    @Test("Given notifications are allowed, when reminders are switched on, then there is no note")
    func allowedAndOn() async {
        let scenario = CheckScenario()
        await switchReminders(true, in: scenario)
        #expect(!scenario.app.compassCheckManager.areRemindersBlocked)
    }

    @Test("Given the note is shown, when notifications are allowed and the app comes to the front, then the note is gone")
    func allowedLater() async {
        let scenario = CheckScenario(isAllowed: false)
        await scenario.launch()
        #expect(scenario.app.compassCheckManager.areRemindersBlocked)
        await allowAndReturn(to: scenario)
        #expect(!scenario.app.compassCheckManager.areRemindersBlocked)
    }

    @Test("Given notifications were denied, when they are allowed and the app comes to the front, then reminders are planned")
    func plannedOnceAllowed() async {
        let scenario = CheckScenario(isAllowed: false)
        await scenario.launch()
        await allowAndReturn(to: scenario)
        #expect(scenario.dailyReminderTimes.first == CheckScenario.at(CheckScenario.tuesday, 18))
    }
}

@Suite("Next reminder in the settings")
@MainActor
struct TestNextReminder {
    @Test("Given an open check, when reminders are planned, then the next reminder shown is Tuesday 18:00")
    func openCheck() async {
        let scenario = CheckScenario()
        await scenario.launch()
        #expect(scenario.app.compassCheckManager.nextReminder == CheckScenario.at(CheckScenario.tuesday, 18))
        #expect(!scenario.app.compassCheckManager.isTodaysReminderSkipped)
    }

    @Test(
        "Given an open check, when it is finished, then the next reminder shown is Wednesday 18:00, with the note that today's check is done"
    )
    func finishedCheck() async {
        let scenario = CheckScenario()
        await scenario.finishCheck()
        #expect(scenario.app.compassCheckManager.nextReminder == CheckScenario.at(CheckScenario.wednesday, 18))
        #expect(scenario.app.compassCheckManager.isTodaysReminderSkipped)
    }

    @Test("Given planned reminders, when they are switched off, then no next reminder is shown")
    func switchedOff() async {
        let scenario = CheckScenario()
        await scenario.launch()
        scenario.app.preferences.notificationsEnabled = false
        await scenario.settle()
        #expect(scenario.app.compassCheckManager.nextReminder == nil)
    }

    @Test("Given notifications are denied, when reminders are planned, then no next reminder is shown")
    func denied() async {
        let scenario = CheckScenario(isAllowed: false)
        await scenario.launch()
        #expect(scenario.app.compassCheckManager.nextReminder == nil)
    }
}

@Suite("The next reminder stays current while the settings are open")
@MainActor
struct TestNextReminderRefresh {
    /// What an open view shows: it reads the value again only when told that something changed.
    @MainActor
    private final class OpenView<Value> {
        private let read: () -> Value
        private(set) var shown: Value

        init(_ read: @escaping () -> Value) {
            self.read = read
            shown = read()
            track()
        }

        private func track() {
            withObservationTracking {
                shown = read()
            } onChange: { [weak self] in
                Task { @MainActor in self?.track() }
            }
        }
    }

    @Test(
        "Given today's check is done, when the check time changes to 20:00, then the next reminder shown changes to Wednesday 20:00 without leaving the settings"
    )
    func timeChangedAfterCheck() async {
        let scenario = CheckScenario()
        await scenario.finishCheck()
        let view = OpenView { scenario.app.compassCheckManager.nextReminder }
        scenario.app.preferences.compassCheckTime = CheckScenario.at(CheckScenario.tuesday, 20)
        await scenario.settle()
        #expect(view.shown == CheckScenario.at(CheckScenario.wednesday, 20))
    }

    @Test(
        "Given an open check, when another device changes the check time to 20:00, then the next reminder shown changes to Tuesday 20:00 without leaving the settings"
    )
    func timeReceived() async {
        let scenario = CheckScenario()
        await scenario.launch()
        let view = OpenView { scenario.app.compassCheckManager.nextReminder }
        await scenario.receiveFromAnotherDevice(20, for: .compassCheckTimeHour)
        #expect(view.shown == CheckScenario.at(CheckScenario.tuesday, 20))
    }

    @Test(
        "Given an open check, when another device changes the check time to 20:00, then the time shown in the settings changes to 20:00"
    )
    func timeFieldReceived() async {
        let scenario = CheckScenario()
        await scenario.launch()
        let view = OpenView { scenario.app.preferences.compassCheckTime }
        await scenario.receiveFromAnotherDevice(20, for: .compassCheckTimeHour)
        #expect(view.shown == CheckScenario.at(CheckScenario.tuesday, 20))
    }
    @Test("Given open settings, when another device switches reminders off, then \"Send a reminder\" shows off")
    func reminderSwitchReceived() async {
        let scenario = CheckScenario()
        await scenario.launch()
        let view = OpenView { scenario.app.preferences.notificationsEnabled }
        await scenario.receiveFromAnotherDevice { $0.set(false, forKey: .notificationsEnabled) }
        #expect(view.shown == false)
    }

    @Test(
        "Given open settings, when another device switches opening off, then \"Open the check at this time\" shows off")
    func openingSwitchReceived() async {
        let scenario = CheckScenario()
        await scenario.launch()
        let view = OpenView { scenario.app.preferences.autoCompassCheckEnabled }
        await scenario.receiveFromAnotherDevice { $0.set(false, forKey: .autoCompassCheckEnabled) }
        #expect(view.shown == false)
    }
}
