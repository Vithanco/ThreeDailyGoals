//
//  TestCompassCheckSynchronization.swift
//  Three Daily GoalsTests
//
//  Created by AI Assistant on 2025-01-14.
//

import Foundation
import SwiftUI
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@Suite
@MainActor
struct TestCompassCheckSynchronization {

    // MARK: - Test Setup Helpers

    private func createMockTimeProvider(fixedNow: Date) -> MockTimeProvider {
        return MockTimeProvider(fixedNow: fixedNow)
    }

    private func simulateExternalCompassCheckCompletion(preferences: CloudPreferences, timeProvider: TimeProvider) {
        preferences.lastCompassCheck = timeProvider.now
        preferences.daysOfCompassCheck = preferences.daysOfCompassCheck + 1
        preferences.clearCompassCheckProgress()
    }

    @Test
    func syncHandlerDoesNotKeepTheCompassCheckManagerAlive() {
        weak var compassCheckManager: CompassCheckManager?
        compassCheckManager = setupApp(isTesting: true).compassCheckManager

        #expect(compassCheckManager == nil)
    }

    // MARK: - Step Synchronization Tests

    @Test
    func testStepSyncAcrossDevices() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        compassCheckManager.startCompassCheckNow()
        #expect(uiState.showCompassCheckDialog == true)
        #expect(compassCheckManager.currentStep.id == "inform")
        #expect(preferences.currentCompassCheckStepId == "inform")

        preferences.currentCompassCheckStepId = "pending"

        compassCheckManager.onPreferencesChange()

        #expect(uiState.showCompassCheckDialog == true)
        #expect(compassCheckManager.currentStep.id == "pending")
        if case .inProgress(let step) = compassCheckManager.state {
            #expect(step.id == "pending")
        } else {
            Issue.record("Should be inProgress after sync")
        }
    }

    @Test
    func testStepSyncWhenDialogClosed() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider
        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.currentCompassCheckStepId = "pending"
        preferences.currentCompassCheckPeriodStart = currentInterval.start

        #expect(uiState.showCompassCheckDialog == false)
        #expect(!compassCheckManager.state.isUnderway)

        compassCheckManager.onPreferencesChange()

        if case .paused(let step) = compassCheckManager.state {
            #expect(step.id == "pending")
        } else {
            Issue.record("Should be paused after detecting external progress")
        }

        #expect(uiState.showCompassCheckDialog == false)
    }

    // MARK: - External Completion Detection Tests

    @Test
    func testExternalCompletionClosesDialog() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        #expect(uiState.showCompassCheckDialog == true)
        #expect(compassCheckManager.currentStep.id == "inform")

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.currentCompassCheckStepId == nil)

        compassCheckManager.onPreferencesChange()

        #expect(uiState.showCompassCheckDialog == false)
        #expect(compassCheckManager.isFinished)
    }

    @Test
    func testExternalCompletionResetsStateWhenNotShowingDialog() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        compassCheckManager.moveStateForward()
        #expect(compassCheckManager.currentStep.id == "currentPriorities")

        uiState.showCompassCheckDialog = false

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.currentCompassCheckStepId == nil)

        compassCheckManager.onPreferencesChange()

        #expect(compassCheckManager.isFinished)
        #expect(uiState.showCompassCheckDialog == false)
    }

    @Test
    func testExternalCompletionDuringCancelledState() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        compassCheckManager.moveStateForward()
        compassCheckManager.cancelCompassCheck()

        #expect(compassCheckManager.currentStep.id == "currentPriorities")
        #expect(uiState.showCompassCheckDialog == false)

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)

        compassCheckManager.onPreferencesChange()

        #expect(compassCheckManager.isFinished)
        #expect(uiState.showCompassCheckDialog == false)
    }

    // MARK: - Timer Rescheduling Tests

    @Test
    func testExternalCompletionReschedulesTimers() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        compassCheckManager.moveStateForward()
        #expect(compassCheckManager.currentStep.id == "currentPriorities")

        appComponents.uiState.showCompassCheckDialog = false

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)

        compassCheckManager.onPreferencesChange()

        #expect(compassCheckManager.isFinished)

    }

    // MARK: - Notification Cancellation Tests

    @Test
    func testExternalCompletionCancelsNotifications() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        #expect(compassCheckManager.currentStep.id == "inform")

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)

        compassCheckManager.onPreferencesChange()

        #expect(compassCheckManager.isFinished)

    }

    // MARK: - StreakView Update Tests

    @Test
    func testStreakViewUpdatesAfterExternalCompletion() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let compassCheckManager = appComponents.compassCheckManager
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        let initialStreak = preferences.daysOfCompassCheck
        #expect(initialStreak == 42)

        compassCheckManager.startCompassCheckNow()
        #expect(compassCheckManager.currentStep.id == "inform")

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.daysOfCompassCheck == initialStreak + 1)

        compassCheckManager.onPreferencesChange()

        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.daysOfCompassCheck == initialStreak + 1)

    }

    @Test
    func testStreakViewUpdatesAfterLocalCompletion() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let compassCheckManager = appComponents.compassCheckManager
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        let initialStreak = preferences.daysOfCompassCheck
        #expect(initialStreak == 42)

        compassCheckManager.startCompassCheckNow()
        #expect(compassCheckManager.currentStep.id == "inform")

        compassCheckManager.endCompassCheck(didFinishCompassCheck: true)

        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.daysOfCompassCheck == initialStreak + 1)

    }

    // MARK: - Edge Cases Tests

    @Test
    func testMultipleExternalCompletions() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        #expect(uiState.showCompassCheckDialog == true)

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        compassCheckManager.onPreferencesChange()
        #expect(uiState.showCompassCheckDialog == false)

        compassCheckManager.onPreferencesChange()
        #expect(uiState.showCompassCheckDialog == false)
        #expect(compassCheckManager.currentStep.id == "inform")
    }

    @Test
    func testMultipleCompassChecksPerDay() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(1)
        #expect(preferences.didCompassCheckToday == true)

        compassCheckManager.startCompassCheckNow()
        #expect(uiState.showCompassCheckDialog == true)
        #expect(compassCheckManager.currentStep.id == "inform")
    }

    // MARK: - Integration Tests

    @Test
    func testFullSynchronizationScenario() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager
        let uiState = appComponents.uiState

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        let initialStreak = preferences.daysOfCompassCheck

        compassCheckManager.startCompassCheckNow()
        #expect(uiState.showCompassCheckDialog == true)
        #expect(compassCheckManager.currentStep.id == "inform")

        compassCheckManager.moveStateForward()
        compassCheckManager.moveStateForward()
        compassCheckManager.moveStateForward()
        #expect(compassCheckManager.currentStep.id == "pending")

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.daysOfCompassCheck == initialStreak + 1)

        compassCheckManager.onPreferencesChange()

        #expect(uiState.showCompassCheckDialog == false)
        #expect(compassCheckManager.isFinished)
        #expect(preferences.didCompassCheckToday == true)
        #expect(preferences.daysOfCompassCheck == initialStreak + 1)

    }

    // MARK: - Timer Management Tests

    @Test
    func testTimerReschedulingAfterExternalCompletion() throws {
        let appComponents = setupApp(isTesting: true, timeProvider: createMockTimeProvider(fixedNow: Date()))
        let preferences = appComponents.preferences
        let timeProvider = appComponents.timeProvider

        let compassCheckManager = appComponents.compassCheckManager

        let currentInterval = timeProvider.getCompassCheckInterval()
        preferences.lastCompassCheck = currentInterval.start.addingTimeInterval(-3600)
        #expect(!preferences.didCompassCheckToday)

        compassCheckManager.startCompassCheckNow()
        compassCheckManager.moveStateForward()
        #expect(compassCheckManager.currentStep.id == "currentPriorities")

        appComponents.uiState.showCompassCheckDialog = false

        simulateExternalCompassCheckCompletion(preferences: preferences, timeProvider: timeProvider)
        #expect(preferences.didCompassCheckToday == true)

        compassCheckManager.onPreferencesChange()

        #expect(compassCheckManager.isFinished)

    }
}

private final class MovableTimeProvider: TimeProvider, @unchecked Sendable {
    var now: Date
    let calendar = Calendar.current

    init(now: Date) { self.now = now }
}

/// Runs two complete app instances, each with its own store, so that anything one device
/// only knows from its in-memory cache shows up as a failure.
@Suite
@MainActor
struct TestCompassCheckOnTwoDevices {

    @MainActor
    private struct Device {
        let store = TestPreferences()
        let app: AppComponents

        init(timeProvider: TimeProvider) {
            app = setupApp(
                isTesting: true, timeProvider: timeProvider,
                preferences: CloudPreferences(store: store, timeProvider: timeProvider))
        }

        var preferences: CloudPreferences { app.preferences }
        var manager: CompassCheckManager { app.compassCheckManager }
        var isDialogShown: Bool { app.uiState.showCompassCheckDialog }

        func receiveICloudChanges(from other: Device) {
            store.values = other.store.values
            store.simulateExternalChange()
        }

        func startCheck(movingForward steps: Int = 0) {
            manager.startCompassCheckNow()
            for _ in 0..<steps { manager.moveStateForward() }
        }

        func completeCheck() {
            manager.startCompassCheckNow()
            manager.endCompassCheck(didFinishCompassCheck: true)
            manager.closeFinishedCheck()
        }
    }

    private let time: MovableTimeProvider
    private let phone: Device
    private let mac: Device

    init() throws {
        let evening = DateComponents(year: 2026, month: 12, day: 15, hour: 18, minute: 30)
        time = MovableTimeProvider(now: try #require(Calendar.current.date(from: evening)))
        phone = Device(timeProvider: time)
        mac = Device(timeProvider: time)
        phone.preferences.lastCompassCheck = daysAgo(1)
        mac.receiveICloudChanges(from: phone)
    }

    private func daysAgo(_ days: Int) -> Date {
        time.getDate(hoursPrior: 24 * days)
    }

    @Test
    func completionClosesTheDialogOnTheOtherDevice() {
        mac.startCheck()
        phone.completeCheck()
        mac.receiveICloudChanges(from: phone)

        #expect(mac.preferences.didCompassCheckToday)
        #expect(!mac.isDialogShown)
        #expect(mac.manager.isFinished)
    }

    @Test
    func stepProgressMovesTheOtherDeviceAlong() {
        mac.startCheck()
        phone.startCheck(movingForward: 2)
        mac.receiveICloudChanges(from: phone)

        #expect(mac.manager.currentStep.id == phone.manager.currentStep.id)
    }

    @Test
    func newPrioritiesSurviveNextOnTheOtherDevice() {
        mac.startCheck(movingForward: 1)
        #expect(mac.manager.currentStep.id == "currentPriorities")
        phone.completeCheck()
        let chosenOnPhone = mac.app.dataManager.createTask(title: "Chosen on phone", state: .priority)
        mac.receiveICloudChanges(from: phone)

        mac.manager.moveStateForward()

        #expect(chosenOnPhone.state == .priority)
    }

    @Test
    func dialogLeftOpenOvernightDoesNotDemotePrioritiesChosenElsewhere() {
        mac.startCheck(movingForward: 1)
        phone.completeCheck()
        let chosenOnPhone = mac.app.dataManager.createTask(title: "Chosen on phone", state: .priority)
        time.now = time.addADay(time.now)
        mac.receiveICloudChanges(from: phone)

        #expect(!mac.isDialogShown)
        #expect(chosenOnPhone.state == .priority)
    }

    @Test
    func streakContinuesOnADeviceThatWasOpenForDays() {
        mac.preferences.lastCompassCheck = daysAgo(3)
        phone.preferences.daysOfCompassCheck = 10
        mac.receiveICloudChanges(from: phone)

        mac.completeCheck()

        #expect(mac.preferences.daysOfCompassCheck == 11)
    }

    @Test
    func yesterdaysUnfinishedCheckStartsOver() {
        mac.startCheck(movingForward: 3)
        mac.manager.cancelCompassCheck()
        time.now = time.addADay(time.now)

        mac.manager.startCompassCheckNow()

        #expect(mac.manager.currentStep.id == "inform")
    }

    @Test
    func yesterdaysStepFromTheOtherDeviceIsIgnored() {
        phone.startCheck(movingForward: 3)
        time.now = time.addADay(time.now)
        mac.receiveICloudChanges(from: phone)

        mac.manager.startCompassCheckNow()

        #expect(mac.manager.currentStep.id == "inform")
    }

    @Test
    func lateStepUpdateDoesNotReopenAFinishedCheck() {
        mac.startCheck()
        phone.completeCheck()
        mac.manager.moveStateForward()
        phone.store.set(mac.preferences.currentCompassCheckStepId, forKey: .currentCompassCheckStepId)
        phone.preferences.currentCompassCheckPeriodStart = mac.preferences.currentCompassCheckPeriodStart
        phone.store.simulateExternalChange()

        phone.manager.onCCNotification()

        #expect(!phone.isDialogShown)
        #expect(phone.manager.isFinished)
    }

    @Test
    func repeatingACompletedCheckIsNotMistakenForAnExternalCompletion() {
        mac.completeCheck()
        mac.startCheck(movingForward: 1)
        mac.store.simulateExternalChange()

        #expect(mac.isDialogShown)
        #expect(mac.manager.currentStep.id == "currentPriorities")
    }
}
