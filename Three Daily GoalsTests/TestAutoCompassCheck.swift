//
//  TestAutoCompassCheck.swift
//  Three Daily GoalsTests
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain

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

    // MARK: - Changing the settings

    private func makeAppWithPendingCheck(hour: Int) throws -> AppComponents {
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: hour)))
        let timeProvider = MockTimeProvider(fixedNow: now)
        let app = setupApp(isTesting: true, timeProvider: timeProvider)
        app.preferences.lastCompassCheck = timeProvider.getDate(daysPrior: 2)
        app.preferences.compassCheckTime = timeProvider.todayAt(hour: 18, min: 0)
        return app
    }

    private func replacesTimer(in app: AppComponents, _ change: (CloudPreferences) -> Void) -> Bool {
        let outdated = Date().addingTimeInterval(3600)
        app.compassCheckManager.timer.setTimer(forWhen: outdated) {}
        change(app.preferences)
        return app.compassCheckManager.timer.timer?.fireDate != outdated
    }

    @Test
    func changingAScheduleSettingReplacesTheTimer() throws {
        let app = try makeAppWithPendingCheck(hour: 14)

        #expect(replacesTimer(in: app) { $0.compassCheckTime = app.timeProvider.todayAt(hour: 20, min: 0) })
        #expect(replacesTimer(in: app) { $0.notificationsEnabled = false })
        #expect(replacesTimer(in: app) { $0.autoCompassCheckEnabled = false })
    }

    @Test
    func settingTheSameValuesKeepsTheTimer() throws {
        let app = try makeAppWithPendingCheck(hour: 14)

        #expect(
            !replacesTimer(in: app) {
                $0.compassCheckTime = $0.compassCheckTime
                $0.notificationsEnabled = $0.notificationsEnabled
                $0.autoCompassCheckEnabled = $0.autoCompassCheckEnabled
            })
    }

    @Test
    func newTimeLaterTodayOpensTheCheckToday() throws {
        let app = try makeAppWithPendingCheck(hour: 14)
        let evening = app.timeProvider.todayAt(hour: 20, min: 0)

        app.preferences.compassCheckTime = evening

        #expect(app.compassCheckManager.checkTimeAfterSettingsChange == evening)
    }

    @Test
    func newTimeThatHasPassedWaitsUntilTomorrow() throws {
        let app = try makeAppWithPendingCheck(hour: 14)
        let morning = app.timeProvider.todayAt(hour: 9, min: 0)

        app.preferences.compassCheckTime = morning

        #expect(app.compassCheckManager.checkTimeAfterSettingsChange == app.timeProvider.addADay(morning))
    }

    @Test
    func viewsNoticeANewCheckTime() async throws {
        let app = try makeAppWithPendingCheck(hour: 14)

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
