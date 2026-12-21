import Foundation
import SwiftData
import Testing
import tdgCoreMain

@testable import Three_Daily_Goals
@testable import tdgCoreWidget

@MainActor
struct TestWidgetRefresh {

    private final class RecordingWidgetUpdater: WidgetUpdater {
        var publishedPriorities: [[String]] = []
        var reloads = 0

        func updatePriorities(prioTasks: [TaskItem]) {
            publishedPriorities.append(prioTasks.map(\.title))
        }

        func reloadWidgets() {
            reloads += 1
        }
    }

    private final class CountingStore: KeyValueStorage {
        private let values = TestPreferences()
        var writes = 0

        func int(forKey key: StorageKeys) -> Int { values.int(forKey: key) }
        func set(_ value: Int, forKey key: StorageKeys) {
            writes += 1
            values.set(value, forKey: key)
        }
        func string(forKey key: StorageKeys) -> String? { values.string(forKey: key) }
        func set(_ aString: String?, forKey key: StorageKeys) {
            writes += 1
            values.set(aString, forKey: key)
        }
        func bool(forKey key: StorageKeys, default defaultValue: Bool) -> Bool {
            values.bool(forKey: key, default: defaultValue)
        }
        func set(_ value: Bool, forKey key: StorageKeys) {
            writes += 1
            values.set(value, forKey: key)
        }
        func observeExternalChanges(_ handler: @escaping @MainActor @Sendable () -> Void) {}
    }

    private func appWithRecordingUpdater() -> (AppComponents, RecordingWidgetUpdater) {
        let app = setupApp(isTesting: true)
        let updater = RecordingWidgetUpdater()
        app.dataManager.widgetUpdater = updater
        return (app, updater)
    }

    /// The Compass Check and drag and drop move tasks without asking for the widgets to be updated
    @Test func anySavedMoveIntoPrioritiesIsPublished() throws {
        let (app, updater) = appWithRecordingUpdater()
        let task = app.dataManager.createTask(title: "Picked in the Compass Check")

        app.dataManager.move(task: task, to: .priority)

        let published = try #require(updater.publishedPriorities.last)
        #expect(published.contains("Picked in the Compass Check"))
    }

    @Test func renamingAPriorityInTheTaskViewIsPublished() throws {
        let (app, updater) = appWithRecordingUpdater()
        app.dataManager.move(task: app.dataManager.createTask(title: "Old name"), to: .priority)

        let viewContext = app.modelContainer.mainContext
        let task = try #require(try viewContext.fetch(FetchDescriptor<TaskItem>()).first { $0.title == "Old name" })
        task.setTitle("New name")
        try viewContext.save()

        let published = try #require(updater.publishedPriorities.last)
        #expect(published.contains("New name"))
        #expect(!published.contains("Old name"))
    }

    @Test func finishingACompassCheckRedrawsTheStreak() {
        let (app, updater) = appWithRecordingUpdater()

        app.compassCheckManager.endCompassCheck(didFinishCompassCheck: true)

        #expect(updater.reloads > 0)
    }

    /// Another device may have changed the priorities before this one has the matching tasks,
    /// so this device must not write its older priorities back.
    @Test func preferencesFromAnotherDeviceRedrawWithoutOverwritingPriorities() throws {
        let (app, updater) = appWithRecordingUpdater()
        let store = try #require(app.preferences.store as? TestPreferences)

        store.simulateExternalChange()

        #expect(updater.reloads > 0)
        #expect(updater.publishedPriorities.isEmpty)
    }

    /// Publishing now happens on every save; unchanged values must not be sent to iCloud again
    @Test func unchangedPrioritiesAreNotWrittenAgain() {
        let store = CountingStore()
        let preferences = CloudPreferences(store: store)
        let tasks = [TaskItem(title: "First", state: .priority), TaskItem(title: "Second", state: .priority)]
        preferences.updatePriorities(prioTasks: tasks)
        store.writes = 0

        preferences.updatePriorities(prioTasks: tasks)

        #expect(store.writes == 0)
    }
}
