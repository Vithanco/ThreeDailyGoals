//
//  TestLayoutSwitch.swift
//  Three Daily GoalsTests
//
//  Folding an iPhone Duo switches between the one-column and the column layout;
//  the user must land on the same list and task.
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain

@Suite
@MainActor
struct TestLayoutSwitch {

    private func makeApp() -> AppComponents {
        let loader: TestDataLoader = { timeProvider in
            var result: [TaskItem] = []
            result.add(title: "Open task", changedDate: timeProvider.getDate(daysPrior: 1), state: .open)
            result.add(title: "Closed task", changedDate: timeProvider.getDate(daysPrior: 2), state: .closed)
            result.add(title: "Priority task", changedDate: timeProvider.getDate(daysPrior: 3), state: .priority)
            return result
        }
        return setupApp(isTesting: true, loaderForTests: loader)
    }

    private func task(_ state: TaskItemState, in app: AppComponents) throws -> TaskItem {
        try #require(app.dataManager.list(which: state).first)
    }

    // MARK: - Unfolding: one column to columns

    @Test
    func unfolding_showsTheTaskThatWasOpen() throws {
        let app = makeApp()
        let closed = try task(.closed, in: app)
        app.uiState.compactPath = [.list(.closed), .task(closed)]

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.whichList == .closed)
        #expect(app.uiState.selectedItem == closed)
    }

    @Test
    func unfolding_onAList_showsThatListWithoutATask() throws {
        let app = makeApp()
        app.uiState.selectedItem = try task(.open, in: app)
        app.uiState.compactPath = [.list(.closed)]

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.whichList == .closed)
        #expect(app.uiState.selectedItem == nil)
    }

    @Test
    func unfolding_onTheHomeScreen_clearsAStaleSelection() throws {
        let app = makeApp()
        app.uiState.selectedItem = try task(.open, in: app)
        app.uiState.compactPath = []

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.selectedItem == nil)
    }

    @Test
    func unfolding_onATaskOpenedFromTodaysGoals_keepsTheShownList() throws {
        let app = makeApp()
        let priority = try task(.priority, in: app)
        app.uiState.whichList = .closed
        app.uiState.compactPath = [.task(priority)]

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.selectedItem == priority)
        #expect(app.uiState.whichList == .closed, "Today's Goals are always visible, so the list column stays")
    }

    @Test
    func unfolding_onATaskOpenedFromAWidget_showsItsList() throws {
        let app = makeApp()
        let closed = try task(.closed, in: app)
        app.uiState.compactPath = [.task(closed)]

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.whichList == .closed)
        #expect(app.uiState.selectedItem == closed)
    }

    @Test
    func unfolding_duringASearch_keepsSearching() throws {
        let app = makeApp()
        let open = try task(.open, in: app)
        app.uiState.startSearch()
        app.uiState.searchText = "Open"
        app.uiState.compactPath.append(.task(open))

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.isSearching)
        #expect(app.uiState.searchText == "Open")
        #expect(app.uiState.selectedItem == open)
    }

    @Test
    func unfolding_onATask_showsListAndTaskWithoutCoveringThemWithTheSidebar() throws {
        let app = makeApp()
        app.uiState.compactPath = [.list(.closed), .task(try task(.closed, in: app))]

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.columnVisibility == .doubleColumn)
    }

    @Test
    func unfolding_withoutATask_showsAllColumns() throws {
        let app = makeApp()
        app.uiState.columnVisibility = .doubleColumn
        app.uiState.compactPath = []

        app.uiState.adoptRegularLayout()

        #expect(app.uiState.columnVisibility == .all)
    }

    // MARK: - Half-typed tags

    @Test
    func tagDraft_survivesTheEditorBeingRebuilt() throws {
        let app = makeApp()
        let open = try task(.open, in: app)

        app.uiState.setTagDraft("half", for: open)

        #expect(app.uiState.tagDraft(for: open) == "half")
    }

    @Test
    func tagDraft_belongsToItsTask() throws {
        let app = makeApp()
        let open = try task(.open, in: app)
        let closed = try task(.closed, in: app)

        app.uiState.setTagDraft("half", for: open)

        #expect(app.uiState.tagDraft(for: closed) == "")
    }

    @Test
    func tagDraft_isForgottenOnceEmpty() throws {
        let app = makeApp()
        let open = try task(.open, in: app)
        app.uiState.setTagDraft("half", for: open)

        app.uiState.setTagDraft("", for: open)

        #expect(app.uiState.tagDrafts.isEmpty)
    }

    // MARK: - Folding: columns to one column

    @Test
    func folding_opensTheSelectedTaskOnTopOfItsList() throws {
        let app = makeApp()
        let closed = try task(.closed, in: app)
        app.uiState.whichList = .closed
        app.uiState.selectedItem = closed

        app.uiState.adoptCompactLayout()

        #expect(app.uiState.compactPath == [.list(.closed), .task(closed)])
    }

    @Test
    func folding_withATaskFromTodaysGoals_opensOnlyTheTask() throws {
        let app = makeApp()
        let priority = try task(.priority, in: app)
        app.uiState.whichList = .open
        app.uiState.selectedItem = priority

        app.uiState.adoptCompactLayout()

        #expect(app.uiState.compactPath == [.task(priority)])
    }

    @Test
    func folding_withoutASelection_showsTheHomeScreen() throws {
        let app = makeApp()
        app.uiState.compactPath = [.list(.dead)]
        app.uiState.selectedItem = nil

        app.uiState.adoptCompactLayout()

        #expect(app.uiState.compactPath.isEmpty)
    }

    @Test
    func folding_duringASearch_keepsTheSearchAndTheResult() throws {
        let app = makeApp()
        let open = try task(.open, in: app)
        app.uiState.startSearch()
        app.uiState.searchText = "Open"
        app.uiState.whichList = .open
        app.uiState.selectedItem = open

        app.uiState.adoptCompactLayout()

        #expect(app.uiState.compactPath == [.search, .task(open)])
        #expect(app.uiState.isSearching)
        #expect(app.uiState.searchText == "Open")
    }

    @Test
    func foldingAndUnfolding_returnsToTheSameTask() throws {
        let app = makeApp()
        let closed = try task(.closed, in: app)
        app.uiState.whichList = .closed
        app.uiState.selectedItem = closed

        app.uiState.adoptCompactLayout()
        app.uiState.adoptRegularLayout()

        #expect(app.uiState.whichList == .closed)
        #expect(app.uiState.selectedItem == closed)
    }

    // MARK: - Leaving search in the one-column layout

    @Test
    func goingBackFromSearch_endsTheSearch() throws {
        let app = makeApp()
        app.uiState.startSearch()
        app.uiState.searchText = "query"

        app.uiState.compactPath.removeLast()

        #expect(app.uiState.isSearching == false)
        #expect(app.uiState.searchText == "")
    }

    @Test
    func goingBackFromASearchResult_keepsSearching() throws {
        let app = makeApp()
        let open = try task(.open, in: app)
        app.uiState.startSearch()
        app.uiState.searchText = "query"
        app.uiState.compactPath.append(.task(open))

        app.uiState.compactPath.removeLast()

        #expect(app.uiState.isSearching)
        #expect(app.uiState.searchText == "query")
    }
}
