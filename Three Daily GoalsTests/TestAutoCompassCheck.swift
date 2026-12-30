//
//  TestAutoCompassCheck.swift
//  Three Daily GoalsTests
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@Suite
@MainActor
struct TestAutoCompassCheck {

    @Test
    func testAutoCompassCheckEnabled_DefaultIsTrue() {
        let appComponents = setupApp(isTesting: true, timeProvider: MockTimeProvider(fixedNow: Date()))
        #expect(appComponents.preferences.autoCompassCheckEnabled == true)
    }

    @Test
    func testAutoCompassCheckEnabled_PersistsSetting() {
        let appComponents = setupApp(isTesting: true, timeProvider: MockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences

        preferences.autoCompassCheckEnabled = false
        #expect(preferences.autoCompassCheckEnabled == false)

        preferences.autoCompassCheckEnabled = true
        #expect(preferences.autoCompassCheckEnabled == true)
    }

    @Test
    func testSetupCompassCheckNotification_WhenAutoDisabled_DoesNotScheduleTimer() {
        let timeProvider = MockTimeProvider(fixedNow: Date())
        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let preferences = appComponents.preferences
        let compassCheckManager = appComponents.compassCheckManager

        // Ensure compass check is pending so timer would otherwise be scheduled
        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        preferences.autoCompassCheckEnabled = false
        compassCheckManager.setupCompassCheckNotification()

        #expect(compassCheckManager.timer.timer == nil, "Timer must not be scheduled when auto compass check is disabled")
    }

    @Test
    func testSetupCompassCheckNotification_WhenAutoDisabled_CancelsExistingTimer() {
        let timeProvider = MockTimeProvider(fixedNow: Date())
        let appComponents = setupApp(isTesting: true, timeProvider: timeProvider)
        let preferences = appComponents.preferences
        let compassCheckManager = appComponents.compassCheckManager

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)

        // Pretend a timer was already installed
        compassCheckManager.timer.setTimer(forWhen: Date().addingTimeInterval(3600)) {}
        #expect(compassCheckManager.timer.timer != nil)

        preferences.autoCompassCheckEnabled = false
        compassCheckManager.setupCompassCheckNotification()

        #expect(compassCheckManager.timer.timer == nil, "Existing timer must be cancelled when auto compass check is disabled")
    }

    @Test
    func manualStartWorksWhenAutoDisabled() {
        let app = setupApp(isTesting: true)
        app.preferences.autoCompassCheckEnabled = false

        app.compassCheckManager.startCompassCheckNow()

        #expect(app.uiState.showCompassCheckDialog)
    }

    @Test(arguments: [false, true])
    func scheduledCheckDoesNotInterruptAnOpenDialog(isSettingsOpen: Bool) {
        let app = setupApp(isTesting: true)
        app.preferences.lastCompassCheck = app.timeProvider.getDate(daysPrior: 2)
        app.uiState.showSettingsDialog = isSettingsOpen

        app.compassCheckManager.onCCNotification()

        #expect(app.uiState.showCompassCheckDialog == !isSettingsOpen)
    }

    private func replacesTimer(in app: AppComponents, _ change: (CloudPreferences) -> Void) -> Bool {
        let outdated = Date().addingTimeInterval(3600)
        app.compassCheckManager.timer.setTimer(forWhen: outdated) {}
        change(app.preferences)
        return app.compassCheckManager.timer.timer?.fireDate != outdated
    }

    @Test
    func changingAScheduleSettingReplacesTheTimer() {
        let app = CheckScenario().app

        #expect(replacesTimer(in: app) { $0.compassCheckTime = app.timeProvider.todayAt(hour: 20, min: 0) })
        #expect(replacesTimer(in: app) { $0.notificationsEnabled = false })
        #expect(replacesTimer(in: app) { $0.autoCompassCheckEnabled = false })
    }

    @Test
    func settingTheSameValuesKeepsTheTimer() {
        let app = CheckScenario().app

        #expect(
            !replacesTimer(in: app) {
                $0.compassCheckTime = $0.compassCheckTime
                $0.notificationsEnabled = $0.notificationsEnabled
                $0.autoCompassCheckEnabled = $0.autoCompassCheckEnabled
            })
    }

    @Test
    func newTimeLaterTodayOpensTheCheckToday() {
        let app = CheckScenario().app
        let evening = app.timeProvider.todayAt(hour: 20, min: 0)

        app.preferences.compassCheckTime = evening

        #expect(app.compassCheckManager.nextCheckTimeWhileRunning == evening)
    }

    @Test
    func newTimeThatHasPassedWaitsUntilTomorrow() {
        let app = CheckScenario().app
        let morning = app.timeProvider.todayAt(hour: 9, min: 0)

        app.preferences.compassCheckTime = morning

        #expect(app.compassCheckManager.nextCheckTimeWhileRunning == app.timeProvider.addADay(morning))
    }

    @Test
    func viewsNoticeANewCheckTime() async {
        let app = CheckScenario().app

        await confirmation { noticed in
            withObservationTracking {
                _ = app.preferences.compassCheckTime
            } onChange: {
                noticed()
            }
            app.preferences.compassCheckTime = app.timeProvider.todayAt(hour: 20, min: 0)
        }
    }
}

@Suite("Opening the check")
@MainActor
struct TestOpeningTheCheck {
    private typealias Scenario = CheckScenario

    private func at(_ day: Int, _ hour: Int) -> Date { Scenario.at(day, hour) }

    @Test("Given an open check, when it is finished, then the next one opens Wednesday 18:00")
    func finished() async {
        let scenario = Scenario()
        await scenario.finishCheck()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 18))
    }

    @Test("Given it is Wednesday 10:00, when the check is finished, then the next one opens Wednesday 18:00")
    func finishedTheMorningAfter() async {
        let scenario = Scenario(now: at(Scenario.wednesday, 10))
        await scenario.finishCheck()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 18))
    }

    @Test(
        "Given a check time of 08:00, when the check is finished Tuesday 20:00, then the next one opens Thursday 08:00")
    func morningCheckFinishedTheEveningBefore() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 20), checkHour: 8)
        await scenario.finishCheck()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.thursday, 8))
    }

    @Test("Given the check opened Tuesday 18:00, when it is left unfinished, then it opens again Wednesday 18:00")
    func leftUnfinished() async {
        let scenario = Scenario()
        await scenario.launch()
        scenario.clock.now = at(Scenario.tuesday, 18)
        scenario.app.compassCheckManager.timer.timer?.fire()
        await scenario.settle()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 18))
    }

    @Test("Given notifications are denied, when the app launches, then the check still opens at 18:00")
    func denied() async {
        let scenario = Scenario(isAllowed: false)
        await scenario.launch()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.tuesday, 18))
    }

    @Test("Given it is 19:00, when the user chooses \"Later\", then the check opens Wednesday 18:00")
    func later() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 19))
        await scenario.chooseLater()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 18))
    }

    @Test("Given a check due at 18:00, when the app comes to the front, then it is still due at 18:00")
    func comingToTheFront() async {
        let scenario = Scenario()
        await scenario.launch()
        scenario.clock.now = at(Scenario.tuesday, 19)
        scenario.app.compassCheckManager.onBecomeActive()
        await scenario.settle()
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.tuesday, 18))
    }

    @Test("Given a running app, when another device changes the check time to 20:00, then the check opens at 20:00")
    func checkTimeFromAnotherDevice() async {
        let scenario = Scenario()
        await scenario.launch()
        await scenario.receiveFromAnotherDevice(20, for: .compassCheckTimeHour)
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.tuesday, 20))
    }

    @Test(
        "Given a running app, when another device changes the check time to 20:00, then the first reminder is due at 20:00"
    )
    func reminderTimeFromAnotherDevice() async {
        let scenario = Scenario()
        await scenario.launch()
        await scenario.receiveFromAnotherDevice(20, for: .compassCheckTimeHour)
        #expect(scenario.dailyReminderTimes.first == at(Scenario.tuesday, 20))
    }

    @Test(
        "Given \"Later\" was chosen at 19:00, when another device changes something else, then the check still opens Wednesday 18:00"
    )
    func laterSurvivesOtherChanges() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 19))
        await scenario.chooseLater()
        await scenario.receiveFromAnotherDevice(60, for: .expiryAfter)
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 18))
    }
    @Test("Given planned reminders, when another device switches them off, then none are left")
    func remindersSwitchedOffElsewhere() async {
        let scenario = Scenario()
        await scenario.launch()
        await scenario.receiveFromAnotherDevice { $0.set(false, forKey: .notificationsEnabled) }
        #expect(scenario.center.requests.isEmpty)
    }

    @Test("Given reminders are off, when another device switches them on, then the first is due Tuesday 18:00")
    func remindersSwitchedOnElsewhere() async {
        let scenario = Scenario()
        scenario.app.preferences.notificationsEnabled = false
        await scenario.launch()
        await scenario.receiveFromAnotherDevice { $0.set(true, forKey: .notificationsEnabled) }
        #expect(scenario.dailyReminderTimes.first == at(Scenario.tuesday, 18))
    }

    @Test("Given a check due at 18:00, when another device switches opening off, then no check opens by itself")
    func openingSwitchedOffElsewhere() async {
        let scenario = Scenario()
        await scenario.launch()
        await scenario.receiveFromAnotherDevice { $0.set(false, forKey: .autoCompassCheckEnabled) }
        #expect(scenario.app.compassCheckManager.nextOpening == nil)
    }

    @Test(
        "Given the app was launched at 19:00, when another device changes something else, then the check still opens at 19:01"
    )
    func overdueCheckSurvivesOtherChanges() async {
        let scenario = Scenario(now: at(Scenario.tuesday, 19))
        await scenario.launch()
        await scenario.receiveFromAnotherDevice(60, for: .expiryAfter)
        #expect(scenario.app.compassCheckManager.nextOpening == Scenario.at(Scenario.tuesday, 19, 1))
    }

    @Test(
        "Given an open check, when another device finishes it and changes the time to 20:00, then the next one opens Wednesday 20:00"
    )
    func finishedAndChangedElsewhere() async {
        let scenario = Scenario()
        await scenario.launch()
        await scenario.receiveFromAnotherDevice {
            $0.set(6, forKey: .daysOfCompassCheck)
            $0.set(at(Scenario.tuesday, 14), forKey: .lastCompassCheckString)
            $0.set(20, forKey: .compassCheckTimeHour)
        }
        #expect(scenario.app.compassCheckManager.nextOpening == at(Scenario.wednesday, 20))
    }
}
