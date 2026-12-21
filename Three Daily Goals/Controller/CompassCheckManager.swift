//
//  CompassCheckManager.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 19/05/2024.
//

import Foundation
import SwiftUI
import TipKit
import os
import tdgCoreMain

enum CompassCheckState: CustomStringConvertible {
    case notStarted
    case inProgress(any CompassCheckStep)
    case finished
    case paused(any CompassCheckStep)

    var isUnderway: Bool {
        switch self {
        case .inProgress, .paused: return true
        case .notStarted, .finished: return false
        }
    }

    nonisolated var description: String {
        switch self {
        case .notStarted:
            return "notStarted"
        case .inProgress:
            return "inProgress"
        case .finished:
            return "finished"
        case .paused:
            return "paused"
        }
    }
}

@MainActor
@Observable
public final class CompassCheckManager {

    public static let DEFAULT_STEPS: [any CompassCheckStep] = [
        InformStep(),
        EnergyEffortMatrixConsistencyStep(),
        CurrentPrioritiesStep(),
        MovePrioritiesToOpenStep(),
        EnergyEffortMatrixStep(),
        PendingResponsesStep(),
        DueDateStep(),
        ReviewStep(),
        MoveToGraveyardStep(),
        PlanStep(),
    ]
    private let logger = Logger(
        subsystem: Bundle.safeSubsystem,
        category: String(describing: CompassCheckManager.self)
    )

    private var notificationTask: Task<Void, Never>? {
        willSet {
            notificationTask?.cancel()
        }
    }

    let timer: CompassCheckTimer = .init()

    var state: CompassCheckState = .notStarted {
        didSet {
            guard state.isUnderway != oldValue.isUnderway else { return }
            lastCompletionAtStart = state.isUnderway ? preferences.lastCompassCheck : nil
        }
    }

    private var lastCompletionAtStart: Date?

    var currentStep: any CompassCheckStep {
        switch state {
        case .notStarted, .finished:
            return steps.first ?? InformStep()
        case .inProgress(let step), .paused(let step):
            return step
        }
    }

    private let dataManager: DataManager
    private let uiState: UIStateManager
    private let preferences: CloudPreferences
    let timeProvider: TimeProvider
    private let pushNotificationManager: PushNotificationManager

    let steps: [any CompassCheckStep]

    var os: SupportedOS {
        #if os(iOS)
            if isLargeDevice {
                return .ipadOS
            }
            return .iOS
        #elseif os(macOS)
            return .macOS
        #endif
    }

    init(
        dataManager: DataManager,
        uiState: UIStateManager,
        preferences: CloudPreferences,
        timeProvider: TimeProvider,
        pushNotificationManager: PushNotificationManager,
        steps: [any CompassCheckStep] = CompassCheckManager.DEFAULT_STEPS
    ) {
        self.dataManager = dataManager
        self.uiState = uiState
        self.preferences = preferences
        self.timeProvider = timeProvider
        self.pushNotificationManager = pushNotificationManager
        self.steps = steps

        loadSavedState()
    }

    // MARK: - State Persistence

    private func loadSavedState() {
        guard let savedStepId = preferences.currentCompassCheckStepId else { return }

        guard preferences.compassCheckStepIdInCurrentPeriod != nil,
            let step = steps.first(where: { $0.id == savedStepId })
        else {
            logger.info("Saved step '\(savedStepId)' is unknown or from an earlier period, resetting")
            preferences.clearCompassCheckProgress()
            return
        }

        logger.info("Resuming compass check from saved step: \(savedStepId)")
        state = .paused(step)
    }

    private func saveCurrentProgress() {
        let currentInterval = timeProvider.getCompassCheckInterval()

        switch state {
        case .inProgress(let step), .paused(let step):
            preferences.currentCompassCheckStepId = step.id
            preferences.currentCompassCheckPeriodStart = currentInterval.start
            logger.info("Saved compass check progress: step=\(step.id), period=\(currentInterval.start)")
        case .notStarted, .finished:
            preferences.clearCompassCheckProgress()
            logger.info("Cleared compass check progress (state: \(self.state))")
        }
    }

    /// Comparing with the start of the check keeps a deliberate second check on the same day running.
    private var wasCompletedOnAnotherDevice: Bool {
        guard let lastCompletionAtStart else { return false }
        return preferences.lastCompassCheck > lastCompletionAtStart
    }

    /// An unfinished check from an earlier period must start over, but never while the user is looking at it.
    private func discardOutdatedCheck() {
        guard state.isUnderway, !uiState.showCompassCheckDialog,
            preferences.compassCheckStepIdInCurrentPeriod == nil
        else { return }
        logger.info("Discarding unfinished compass check from an earlier period")
        state = .notStarted
        preferences.clearCompassCheckProgress()
    }

    // MARK: - Compass Check Logic

    var dueDateSoon: [TaskItem] {
        let due = timeProvider.getDate(inDays: 3)
        let open = self.dataManager.allTasks.filter({ $0.isActive }).filter({ $0.dueUntil(date: due) })
        return open.sorted()
    }

    func moveAllPrioritiesToOpen() {
        for p in dataManager.list(which: .priority) {
            dataManager.move(task: p, to: .open)
        }
    }

    func moveStateForward() {
        if let remoteStepId = preferences.compassCheckStepIdInCurrentPeriod,
           isStepAhead(remoteStepId, of: currentStep.id) {
            logger.info("Remote device is ahead at step '\(remoteStepId)', syncing...")
            if let remoteStep = steps.first(where: { $0.id == remoteStepId }) {
                state = .inProgress(remoteStep)
                // Not saved: this step came from the other device
                processSilentSteps()
                return
            }
        }

        executeCurrentStep()

        if let nextStep = getNextStep(from: currentStep, os: os) {
            state = .inProgress(nextStep)

            saveCurrentProgress()

            processSilentSteps()
        } else {
            endCompassCheck(didFinishCompassCheck: true)
        }
    }

    func goBackOneStep() {
        guard canGoBack else { return }

        if let previousStep = getPreviousVisibleStep(from: currentStep) {
            state = .inProgress(previousStep)
            saveCurrentProgress()
            logger.info("Went back to step: \(previousStep.id)")
        }
    }

    var canGoBack: Bool {
        return getPreviousVisibleStep(from: currentStep) != nil
    }

    var visibleSteps: [any CompassCheckStep] {
        steps.filter { !$0.isSilent && preferences.isCompassCheckStepEnabled(stepId: $0.id) }
    }

    var currentVisibleIndex: Int {
        let visible = visibleSteps
        guard !visible.isEmpty else { return 0 }
        switch state {
        case .notStarted:
            return 0
        case .finished:
            return visible.count - 1
        case .inProgress(let step), .paused(let step):
            return visible.firstIndex(where: { $0.id == step.id }) ?? 0
        }
    }

    var moveStateForwardText: String {
        return getButtonText(for: currentStep, os: os)
    }

    var isFinished: Bool {
        if case .finished = state {
            return true
        }
        return false
    }

    @ViewBuilder
    func getCurrentStepView() -> some View {
        currentStep.view(compassCheckManager: self)
    }

    func cancelCompassCheck() {
        uiState.showCompassCheckDialog = false
        setupCompassCheckNotification()
    }

    func endCompassCheck(didFinishCompassCheck: Bool) {
        // Before closing the dialog, which would otherwise briefly show the first step
        state = .finished

        preferences.clearCompassCheckProgress()

        uiState.showCompassCheckDialog = false

        timer.cancelTimer()

        let didCCAlreadyHappenInCurrentInterval = preferences.didCompassCheckToday

        if didFinishCompassCheck {
            if !didCCAlreadyHappenInCurrentInterval {
                let secondsOfLastCCBeforeCurrentInterval: TimeInterval = timeProvider.getCompassCheckInterval().start
                    .timeIntervalSince(preferences.lastCompassCheck)
                if !(0...Seconds.fullDay).contains(secondsOfLastCCBeforeCurrentInterval) {
                    preferences.daysOfCompassCheck = 0
                }
                preferences.daysOfCompassCheck = preferences.daysOfCompassCheck + 1
                if preferences.daysOfCompassCheck > preferences.longestStreak {
                    preferences.longestStreak = preferences.daysOfCompassCheck
                }
                preferences.lastCompassCheck = timeProvider.now
            }
        }

        dataManager.updateUndoRedoStatus()
        setupCompassCheckNotification()
        // The streak and the Compass Check status changed
        dataManager.widgetUpdater?.reloadWidgets()

    }

    func resumeCompassCheck() {
        if case .paused(let step) = state {
            state = .inProgress(step)
        }
        uiState.showCompassCheckDialog = true
    }

    var priorityTasks: [TaskItem] {
        return dataManager.list(which: .priority)
    }

    func onPreferencesChange() {
        if wasCompletedOnAnotherDevice {
            logger.info("Compass check completed on another device")
            endCompassCheck(didFinishCompassCheck: false)
            return
        }

        discardOutdatedCheck()

        guard let savedStepId = preferences.compassCheckStepIdInCurrentPeriod else {
            // Even with no check underway here, today's reminders are no longer needed
            if preferences.didCompassCheckToday {
                endCompassCheck(didFinishCompassCheck: false)
            }
            return
        }

        switch state {
        case .inProgress(let currentStep), .paused(let currentStep):
            if currentStep.id != savedStepId {
                if let newStep = steps.first(where: { $0.id == savedStepId }) {
                    logger.info("Step changed on another device from '\(currentStep.id)' to '\(savedStepId)', syncing...")
                    state = .inProgress(newStep)
                } else {
                    logger.warning("External step ID '\(savedStepId)' not found in steps")
                }
            }
        case .notStarted, .finished:
            // A step that arrives after today's check is finished is a late update, not a new check
            let isLateUpdate = isFinished && preferences.didCompassCheckToday
            if !isLateUpdate, let step = steps.first(where: { $0.id == savedStepId }) {
                logger.info("Compass check started on another device at step '\(savedStepId)', syncing...")
                state = .paused(step)
            }
        }
    }

    func startCompassCheckNow() {
        if !uiState.showCompassCheckDialog {
            discardOutdatedCheck()
            switch state {
            case .notStarted, .finished:
                let firstStep = steps.first ?? InformStep()
                state = .inProgress(firstStep)
                saveCurrentProgress()
                uiState.showCompassCheckDialog = true
            case .paused:
                state = .inProgress(currentStep)
                uiState.showCompassCheckDialog = true
            case .inProgress:
                uiState.showCompassCheckDialog = true
            }
        }
    }

    var nextRegularCompassCheckTime: Date {
        var result = self.preferences.compassCheckTime
        if timeProvider.isDate(preferences.lastCompassCheck, inSameDayAs: result) {
            result = timeProvider.addADay(result)
        } else {
            if result < timeProvider.now {
                // Gives the app time to load
                return timeProvider.now.addingTimeInterval(Seconds.oneMin)
            }
        }
        return result
    }

    func onCCNotification() {
        discardOutdatedCheck()

        if case .paused = state {
            resumeCompassCheck()
            return
        }

        if uiState.showCompassCheckDialog {
            return
        }

        if uiState.showInfoMessage || uiState.showExportDialog || uiState.showImportDialog || uiState.showSettingsDialog
        {
            return
        }

        if !self.preferences.didCompassCheckToday {
            self.startCompassCheckNow()
        }
    }

    func setupCompassCheckNotification(when: Date? = nil) {
        Task {
            await pushNotificationManager.scheduleSystemPushNotification(model: self)
            await pushNotificationManager.scheduleStreakReminderNotification()
        }

        let time = when ?? nextRegularCompassCheckTime

        uiState.showCompassCheckDialog = false

        guard preferences.autoCompassCheckEnabled else {
            timer.cancelTimer()
            return
        }

        guard !preferences.didCompassCheckToday else { return }

        Task {
            let isAuthorized = await pushNotificationManager.checkNotificationAuthorization()
            if isAuthorized {
                timer.setTimer(forWhen: time) {
                    Task {
                        do {
                            await self.onCCNotification()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Command Buttons

    var compassCheckButton: some View {
        Button(action: { self.startCompassCheckNow() }) {
            Label("Compass Check", systemImage: imgCompassCheck)
                .foregroundStyle(Color.priority)
                .help("Start compass check")
        }
        .accessibilityIdentifier("compassCheckButton")
        .popoverTip(CompassCheckTip())
    }

    // MARK: - Step Management Methods

    func stepIndex(of stepId: String) -> Int? {
        return steps.firstIndex { $0.id == stepId }
    }

    private func isStepAhead(_ stepId: String, of otherStepId: String) -> Bool {
        guard let stepIdx = stepIndex(of: stepId),
              let otherIdx = stepIndex(of: otherStepId) else {
            return false
        }
        return stepIdx > otherIdx
    }

    private func getPreviousVisibleStep(from currentStep: any CompassCheckStep) -> (any CompassCheckStep)? {
        guard let currentIndex = steps.firstIndex(where: { $0.id == currentStep.id }), currentIndex > 0 else {
            return nil
        }

        for i in stride(from: currentIndex - 1, through: 0, by: -1) {
            let step = steps[i]

            if !shouldSkipStep(step) && !step.isSilent {
                return step
            }
        }

        return nil
    }

    private func getNextStep(from currentStep: any CompassCheckStep, os: SupportedOS) -> (any CompassCheckStep)? {
        let currentIndex = steps.firstIndex { $0.id == currentStep.id } ?? 0

        for i in (currentIndex + 1)..<steps.count {
            let step = steps[i]

            if !shouldSkipStep(step) {
                return step
            }
        }

        return nil
    }

    private func getButtonText(for currentStep: any CompassCheckStep, os: SupportedOS) -> String {
        let nextVisibleStep = getNextVisibleStep(from: currentStep, os: os)

        if nextVisibleStep == nil {
            return "Finish"
        }

        return "Next"
    }

    private func shouldSkipStep(_ step: any CompassCheckStep) -> Bool {
        if !isStepEnabled(step) {
            return true
        }

        return !step.isApplicable(dataManager: dataManager, timeProvider: timeProvider)
    }

    private func isStepEnabled(_ step: any CompassCheckStep) -> Bool {
        return preferences.isCompassCheckStepEnabled(stepId: step.id)
    }

    // MARK: - State Machine Helper Methods

    private func executeCurrentStep() {
        currentStep.act(dataManager: dataManager, timeProvider: timeProvider, preferences: preferences)
    }

    private func processSilentSteps() {
        while currentStep.isSilent {
            executeCurrentStep()

            guard let nextStep = getNextStep(from: currentStep, os: os) else {
                endCompassCheck(didFinishCompassCheck: true)
                break
            }
            state = .inProgress(nextStep)
            saveCurrentProgress()
        }
    }

    private func getNextVisibleStep(from currentStep: any CompassCheckStep, os: SupportedOS) -> (any CompassCheckStep)?
    {
        let currentIndex = steps.firstIndex { $0.id == currentStep.id } ?? 0

        for i in (currentIndex + 1)..<steps.count {
            let step = steps[i]

            if !shouldSkipStep(step) {
                guard step.isSilent else {
                    return step
                }
                return getNextVisibleStep(from: step, os: os)
            }
        }

        return nil
    }
}

