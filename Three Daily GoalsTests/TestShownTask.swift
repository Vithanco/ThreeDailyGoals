//
//  TestShownTask.swift
//  Three Daily GoalsTests
//
//  In the column layout, the task in the details must be one the user can see in a list next to it.
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain

@Suite
@MainActor
struct TestShownTask {

    private func makeApp() -> AppComponents {
        let loader: TestDataLoader = { timeProvider in
            var result: [TaskItem] = []
            result.add(title: "Open task", changedDate: timeProvider.getDate(daysPrior: 1), state: .open)
            result.add(title: "Closed task", changedDate: timeProvider.getDate(daysPrior: 2), state: .closed)
            return result
        }
        return setupApp(isTesting: true, loaderForTests: loader)
    }

    private func showOpenTask(in app: AppComponents) throws -> TaskItem {
        let task = try #require(app.dataManager.list(which: .open).first)
        app.uiState.whichList = .open
        app.uiState.selectedItem = task
        return task
    }

    @Test
    func closingTheShownTask_emptiesTheDetails() throws {
        let app = makeApp()
        let task = try showOpenTask(in: app)

        app.dataManager.move(task: task, to: .closed)
        app.uiState.clearSelectionOutsideShownLists()

        #expect(app.uiState.selectedItem == nil)
    }

    @Test
    func makingTheShownTaskAGoal_keepsIt() throws {
        let app = makeApp()
        let task = try showOpenTask(in: app)

        app.dataManager.move(task: task, to: .priority)
        app.uiState.clearSelectionOutsideShownLists()

        #expect(app.uiState.selectedItem == task, "Today's Goals are always visible")
    }

    @Test
    func changingATaskThatStaysInItsList_keepsIt() throws {
        let app = makeApp()
        let task = try showOpenTask(in: app)

        app.uiState.clearSelectionOutsideShownLists()

        #expect(app.uiState.selectedItem == task)
    }

    @Test
    func closingAFoundTask_keepsItWhileSearching() throws {
        let app = makeApp()
        app.uiState.startSearch()
        let task = try showOpenTask(in: app)

        app.dataManager.move(task: task, to: .closed)
        app.uiState.clearSelectionOutsideShownLists()

        #expect(app.uiState.selectedItem == task, "Search results show tasks of every state")
    }

    @Test
    func addingATask_showsTheListItIsIn() async throws {
        let app = makeApp()
        app.uiState.whichList = .closed

        app.uiState.addNewItem()
        try await Task.sleep(for: .milliseconds(50))

        #expect(app.uiState.selectedItem?.state == .open)
        #expect(app.uiState.whichList == .open)
    }

    @Test(arguments: [
        (0, "Pick up to three in your Compass Check"), (1, "Room for two more"), (2, "Room for one more"),
    ])
    func todaysGoals_sayHowManyMoreFit(count: Int, hint: String) {
        #expect(TodaysGoalsHint.text(forGoals: count) == hint)
    }

    @Test(arguments: [3, 4])
    func todaysGoals_sayNothingOnceFull(count: Int) {
        #expect(TodaysGoalsHint.text(forGoals: count) == nil)
    }
}
