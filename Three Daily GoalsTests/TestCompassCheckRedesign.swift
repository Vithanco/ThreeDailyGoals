//
//  TestCompassCheckRedesign.swift
//  Three Daily GoalsTests
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@Suite
@MainActor
struct TestCompassCheckRedesign {

    private static let steps: [any CompassCheckStep] = [
        InformStep(), CurrentPrioritiesStep(), MovePrioritiesToOpenStep(), EnergyEffortMatrixStep(),
        PendingResponsesStep(), DueDateStep(), ReviewStep(), MoveToGraveyardStep(),
    ]

    private func makeApp(
        steps: [any CompassCheckStep] = steps, tasks: @escaping TestDataLoader
    ) -> AppComponents {
        let app = setupApp(
            isTesting: true, timeProvider: MockTimeProvider(fixedNow: Date.now), loaderForTests: tasks,
            compassCheckSteps: steps)
        for step in steps {
            app.preferences.setCompassCheckStepEnabled(stepId: step.id, enabled: true)
        }
        app.preferences.lastCompassCheck = app.timeProvider.getDate(daysPrior: 2)
        return app
    }

    private nonisolated static func task(
        _ title: String, _ state: TaskItemState, daysOld: Int = 0, dueInDays: Int? = nil, sorted: Bool = true,
        _ timeProvider: TimeProvider
    ) -> TaskItem {
        let task = TaskItem(title: title, changedDate: timeProvider.getDate(daysPrior: daysOld), state: state)
        if sorted { task.tags = EnergyEffortQuadrant.lowEnergySmallTask.tags }
        task.due = dueInDays.map { timeProvider.getDate(inDays: $0) }
        task.changed = timeProvider.getDate(daysPrior: daysOld)
        task.created = task.changed
        return task
    }

    private func moveForward(_ app: AppComponents, to stepId: String) throws {
        for _ in Self.steps where app.compassCheckManager.currentStep.id != stepId {
            app.compassCheckManager.moveStateForward()
        }
        try #require(app.compassCheckManager.currentStep.id == stepId)
    }

    private func finish(_ app: AppComponents) throws {
        for _ in Self.steps where !app.compassCheckManager.isFinished {
            app.compassCheckManager.moveStateForward()
        }
        try #require(app.compassCheckManager.isFinished)
    }

    @Test
    func agendaCountsWhatIsWaiting() {
        let app = makeApp { time in
            [
                Self.task("goal", .priority, time), Self.task("goal 2", .priority, time),
                Self.task("unsorted", .open, daysOld: 10, sorted: false, time),
                Self.task("waiting", .pendingResponse, time),
                Self.task("due", .open, dueInDays: 1, time), Self.task("due later", .open, dueInDays: 20, time),
                Self.task("closed", .closed, dueInDays: 1, time),
            ]
        }

        let agenda = app.compassCheckManager.agenda

        #expect(agenda.map(\.stepId) == ["currentPriorities", "EnergyEffortMatrix", "pending", "dueDate"])
        #expect(agenda.map(\.count) == [2, 1, 1, 1])
    }

    @Test
    func agendaLeavesOutEmptyAndDisabledSteps() {
        let app = makeApp { time in
            [Self.task("goal", .priority, time), Self.task("waiting", .pendingResponse, time)]
        }
        app.preferences.setCompassCheckStepEnabled(stepId: "pending", enabled: false)

        #expect(app.compassCheckManager.agenda.map(\.stepId) == ["currentPriorities"])
    }

    @Test
    func welcomeIsNotCountedAsAStep() throws {
        let app = makeApp { time in [Self.task("goal", .priority, time)] }
        let manager = app.compassCheckManager

        manager.startCompassCheckNow()
        #expect(manager.progress == CompassCheckProgress(segments: 6, completed: 0, step: nil, stepCount: 5))

        manager.moveStateForward()
        #expect(manager.progress == CompassCheckProgress(segments: 6, completed: 1, step: 1, stepCount: 5))

        try finish(app)
        #expect(manager.progress == CompassCheckProgress(segments: 6, completed: 6, step: nil, stepCount: 5))
    }

    @Test
    func withoutWelcomeTheFirstStepIsStepOne() {
        let app = makeApp(steps: [ReviewStep()]) { _ in [] }
        app.compassCheckManager.startCompassCheckNow()

        #expect(
            app.compassCheckManager.progress
                == CompassCheckProgress(segments: 1, completed: 0, step: 1, stepCount: 1))
    }

    @Test
    func aDueTaskThatCanWaitStaysOpen() throws {
        let app = makeApp { time in
            [Self.task("now", .open, dueInDays: 1, time), Self.task("can wait", .open, dueInDays: 2, time)]
        }
        let manager = app.compassCheckManager
        manager.startCompassCheckNow()
        try moveForward(app, to: "dueDate")
        let canWait = try #require(manager.dueDateSoon.first { $0.title == "can wait" })

        #expect(manager.becomesGoal(canWait))
        manager.toggleBecomesGoal(canWait)
        #expect(!manager.becomesGoal(canWait))
        manager.moveStateForward()

        #expect(app.dataManager.list(which: .priority).map(\.title) == ["now"])
        #expect(canWait.state == .open)
    }

    @Test
    func aNewCheckForgetsWhichTasksCouldWait() throws {
        let app = makeApp { time in [Self.task("due", .open, dueInDays: 1, time)] }
        let manager = app.compassCheckManager
        let task = try #require(manager.dueDateSoon.first)
        manager.startCompassCheckNow()
        manager.toggleBecomesGoal(task)
        try finish(app)
        manager.closeFinishedCheck()

        manager.startCompassCheckNow()

        #expect(manager.becomesGoal(task))
    }

    @Test
    func finishScreenStaysUntilClosed() throws {
        let app = makeApp { _ in [] }
        app.compassCheckManager.startCompassCheckNow()
        try finish(app)

        #expect(app.uiState.showCompassCheckDialog)
        #expect(app.preferences.didCompassCheckToday)

        app.compassCheckManager.closeFinishedCheck()

        #expect(!app.uiState.showCompassCheckDialog)
        #expect(app.compassCheckManager.isFinished)
    }

    @Test
    func syncDoesNotCloseTheFinishScreen() throws {
        let app = makeApp { _ in [] }
        app.compassCheckManager.startCompassCheckNow()
        try finish(app)

        app.compassCheckManager.onPreferencesChange()

        #expect(app.uiState.showCompassCheckDialog)
    }

    @Test
    func aNewCheckCanStartFromTheFinishScreen() throws {
        let app = makeApp { _ in [] }
        app.compassCheckManager.startCompassCheckNow()
        try finish(app)

        app.compassCheckManager.startCompassCheckNow()

        #expect(!app.compassCheckManager.isFinished)
        #expect(app.uiState.showCompassCheckDialog)
    }

    @Test
    func aFinishScreenLeftOpenDoesNotBlockTheNextCheck() throws {
        let app = makeApp { _ in [] }
        app.compassCheckManager.startCompassCheckNow()
        try finish(app)
        app.preferences.lastCompassCheck = app.timeProvider.getDate(daysPrior: 2)

        app.compassCheckManager.onCCNotification()

        #expect(!app.compassCheckManager.isFinished)
        #expect(app.uiState.showCompassCheckDialog)
    }

    @Test
    func finishReportsHowManyTasksWentToTheGraveyard() throws {
        let app = makeApp { time in
            [
                Self.task("old", .open, daysOld: 400, time), Self.task("older", .open, daysOld: 500, time),
                Self.task("new", .open, time),
            ]
        }
        let manager = app.compassCheckManager
        manager.startCompassCheckNow()
        try finish(app)
        #expect(manager.movedToGraveyard == 2)

        manager.startCompassCheckNow()
        #expect(manager.movedToGraveyard == 0)
    }
}
