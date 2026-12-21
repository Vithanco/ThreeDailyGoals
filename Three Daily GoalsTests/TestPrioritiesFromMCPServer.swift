import Foundation
import SwiftData
import Testing
import tdgCoreMain

@testable import Three_Daily_Goals

@MainActor
struct TestPrioritiesFromMCPServer {

    private final class RecordingWidgetUpdater: WidgetUpdater {
        var titles: [String] = []

        func updatePriorities(prioTasks: [TaskItem]) {
            titles = prioTasks.map(\.title)
        }

        func reloadWidgets() {}
    }

    private func container(at url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: Schema(versionedSchema: SchemaLatest.self),
            configurations: [ModelConfiguration(url: url, cloudKitDatabase: .none)])
    }

    /// The app and the server are two processes, each with its own connection to the same database.
    @Test func prioritiesOfAnotherConnectionArePublished() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "test.store")
        let dataManager = DataManager(
            modelContext: ModelContext(try container(at: url)), timeProvider: RealTimeProvider())
        let updater = RecordingWidgetUpdater()
        dataManager.widgetUpdater = updater
        dataManager.createTask(title: "From the app", state: .priority)
        dataManager.save()

        let server = ModelContext(try container(at: url))
        server.insert(TaskItem(title: "From the server", state: .priority))
        try server.save()
        let renamed = try #require(try server.fetch(FetchDescriptor<TaskItem>()).first { $0.title == "From the app" })
        renamed.setTitle("Renamed by the server")
        try server.save()

        dataManager.publishPriorities()

        #expect(Set(updater.titles) == ["Renamed by the server", "From the server"])
    }
}
