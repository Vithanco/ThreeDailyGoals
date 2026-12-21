import Foundation
import SwiftData
import Testing
import tdgCoreMain

@testable import Three_Daily_Goals

/// The MCP server and iCloud delete tasks behind the app's back. Such a task still looks valid,
/// but reading its comments or attachments crashes the app if they aren't loaded yet.
@MainActor
struct TestExternalDeletion {
    private let url: URL
    private let dataManager: DataManager
    private let uiState = UIStateManager()

    init() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: "test.store")
        dataManager = DataManager(
            modelContext: ModelContext(try Self.container(at: url)), timeProvider: RealTimeProvider())
        dataManager.itemSelector = uiState
    }

    private static func container(at url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: Schema(versionedSchema: SchemaLatest.self),
            configurations: [ModelConfiguration(url: url, cloudKitDatabase: .none)])
    }

    private func deleteFromAnotherConnection(_ title: String) throws {
        let context = ModelContext(try Self.container(at: url))
        let task = try #require(try context.fetch(FetchDescriptor<TaskItem>()).first { $0.title == title })
        context.delete(task)
        try context.save()
    }

    private func wait(until condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() {
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    @Test func deletedTaskIsNoLongerShown() async throws {
        let shown = dataManager.createTask(title: "Shown", state: .closed)
        dataManager.save()
        uiState.selectedItem = shown
        uiState.compactPath = [.list(.closed), .task(shown)]
        uiState.searchResults = [shown]

        try deleteFromAnotherConnection("Shown")
        try await wait { uiState.selectedItem == nil }

        #expect(uiState.selectedItem == nil)
        #expect(uiState.compactPath == [.list(.closed)])
        #expect(uiState.searchResults.isEmpty)
    }

    @Test func otherTasksStayShown() async throws {
        let shown = dataManager.createTask(title: "Shown")
        let other = dataManager.createTask(title: "Other", state: .closed)
        dataManager.save()
        let unsaved = dataManager.createTask(title: "Not saved yet")
        uiState.selectedItem = shown
        uiState.compactPath = [.task(unsaved), .task(other)]
        uiState.searchResults = [shown, other]

        try deleteFromAnotherConnection("Other")
        try await wait { uiState.compactPath.count == 1 }

        #expect(uiState.selectedItem == shown)
        #expect(uiState.compactPath == [.task(unsaved)])
        #expect(uiState.searchResults == [shown])
    }
}
