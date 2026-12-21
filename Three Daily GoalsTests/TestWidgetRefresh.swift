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

    private final class CountingStore: TestPreferences {
        var writes = 0

        override func set(_ value: Int, forKey key: StorageKeys) {
            writes += 1
            super.set(value, forKey: key)
        }
        override func set(_ aString: String?, forKey key: StorageKeys) {
            writes += 1
            super.set(aString, forKey: key)
        }
        override func set(_ value: Bool, forKey key: StorageKeys) {
            writes += 1
            super.set(value, forKey: key)
        }
    }

    private func appWithRecordingUpdater() -> (AppComponents, RecordingWidgetUpdater) {
        let app = setupApp(isTesting: true)
        let updater = RecordingWidgetUpdater()
        app.dataManager.widgetUpdater = updater
        return (app, updater)
    }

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
        app.preferences.lastCompassCheck = app.timeProvider.getDate(daysPrior: 1)
        updater.reloads = 0

        app.compassCheckManager.endCompassCheck(didFinishCompassCheck: true)

        #expect(updater.reloads > 0)
    }

    @Test func aStreakChangedOutsideTheCompassCheckRedrawsTheWidgets() {
        let (app, updater) = appWithRecordingUpdater()

        app.preferences.daysOfCompassCheck = 7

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
