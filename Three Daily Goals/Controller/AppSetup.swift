import Foundation
import SwiftData
import SwiftUI
import UserNotifications
import WidgetKit
import tdgCoreMain

public struct AppComponents {
    let modelContainer: ModelContainer
    let modelContext: ModelContext
    let preferences: CloudPreferences
    let uiState: UIStateManager
    let dataManager: DataManager
    let compassCheckManager: CompassCheckManager
    let pushNotificationManager: PushNotificationManager
    let timeProvider: TimeProvider
    let timeProviderWrapper: TimeProviderWrapper
    let isTesting: Bool
}

@MainActor
func setupApp(
    isTesting: Bool, timeProvider: TimeProvider? = nil, loaderForTests: TestDataLoader? = nil,
    preferences: CloudPreferences? = nil, compassCheckSteps: [any CompassCheckStep] = CompassCheckManager.DEFAULT_STEPS,
    reminderCenter: (any ReminderCenter)? = nil
) -> AppComponents {

    // MARK: - Step 1: Create TimeProvider (needed by everything)
    let finalTimeProvider = timeProvider ?? (isTesting ? MockTimeProvider(fixedNow: Date.now) : RealTimeProvider())

    // MARK: - Step 2: Create Storage Layer
    let container: ModelContainer
    let modelContext: ModelContext
    let finalModelContext: ModelContext
    var databaseError: DatabaseError?

    let sharedUndoManager = UndoManager()

    if isTesting {
        switch sharedModelContainer(inMemory: true, withCloud: false) {
        case .success(let testContainer):
            container = testContainer
            modelContext = ModelContext(container)
            modelContext.undoManager = sharedUndoManager

            let testData = loaderForTests?(finalTimeProvider) ?? createDefaultTestData(timeProvider: finalTimeProvider)
            for item in testData {
                modelContext.insert(item)
            }
            try? modelContext.save()

            // Undoing in a test must not undo the test data itself
            sharedUndoManager.removeAllActions()

            print("✅ Populated ModelContext with \(testData.count) test items")
            finalModelContext = modelContext

        case .failure(let error):
            container = try! ModelContainer(
                for: TaskItem.self, Attachment.self, Comment.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            modelContext = ModelContext(container)
            modelContext.undoManager = sharedUndoManager

            let testData = createDefaultTestData(timeProvider: finalTimeProvider)
            for item in testData {
                modelContext.insert(item)
            }
            try? modelContext.save()

            sharedUndoManager.removeAllActions()

            finalModelContext = modelContext
            print("⚠️ Database container creation failed in test mode: \(error)")
        }
    } else {
        switch sharedModelContainer(inMemory: false, withCloud: true) {
        case .success(let prodContainer):
            container = prodContainer
            modelContext = ModelContext(container)
            modelContext.undoManager = sharedUndoManager
            finalModelContext = modelContext
        case .failure(let error):
            container = try! ModelContainer(
                for: TaskItem.self, Attachment.self, Comment.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            modelContext = ModelContext(container)
            modelContext.undoManager = sharedUndoManager
            finalModelContext = modelContext

            // Reported once uiState exists
            databaseError = error
        }
    }

    // MARK: - Step 3: Create CloudPreferences
    let finalPreferences: CloudPreferences
    var mirroredStore: MirroredKeyValueStore?
    if let customPreferences = preferences {
        finalPreferences = customPreferences
    } else if isTesting {
        finalPreferences = CloudPreferences(store: TestPreferences(), timeProvider: finalTimeProvider)
        finalPreferences.lastCompassCheck = finalTimeProvider.now
    } else {
        let cloudStore = CloudKeyValueStore(store: NSUbiquitousKeyValueStore.default)
        #if os(macOS)
            if let folder = AppGroup.folder {
                mirroredStore = MirroredKeyValueStore(store: cloudStore, file: PreferencesFile(folder: folder))
            }
        #endif
        finalPreferences = CloudPreferences(store: mirroredStore ?? cloudStore, timeProvider: finalTimeProvider)
    }

    if isTesting {
        finalPreferences.daysOfCompassCheck = 42
    }

    // MARK: - Step 4: Create UI State Manager
    let uiState = UIStateManager()

    // MARK: - Step 5: Create Data Manager
    let dataManager = DataManager(modelContext: finalModelContext, timeProvider: finalTimeProvider)

    // MARK: - Step 6: Create Push Notification Manager with dependencies
    // Sample data must not replace the reminders of the real app
    let finalReminderCenter = reminderCenter ?? (isTesting ? nil : UNUserNotificationCenter.current())
    let pushNotificationManager = PushNotificationManager(
        preferences: finalPreferences, timeProvider: finalTimeProvider, center: finalReminderCenter)

    // MARK: - Step 7: Create Compass Check Manager
    let compassCheckManager = CompassCheckManager(
        dataManager: dataManager,
        uiState: uiState,
        preferences: finalPreferences,
        timeProvider: finalTimeProvider,
        pushNotificationManager: pushNotificationManager,
        steps: compassCheckSteps
    )

    // MARK: - Step 8: Set up Cross-Component Dependencies
    pushNotificationManager.handleReminders(with: compassCheckManager)
    uiState.newItemProducer = dataManager
    dataManager.widgetUpdater = finalPreferences
    dataManager.itemSelector = uiState
    dataManager.dataIssueReporter = uiState
    finalPreferences.onExternalChange = { [mirroredStore, weak compassCheckManager] in
        mirroredStore?.updateFile()
        compassCheckManager?.onPreferencesChange()
    }
    finalPreferences.onCheckScheduleChange = { [weak compassCheckManager] in
        compassCheckManager?.rescheduleWhileRunning()
    }
    // Only redraws: this device may not have the tasks yet that go with another device's priorities
    finalPreferences.onWidgetDataChange = { [weak dataManager] in
        dataManager?.widgetUpdater?.reloadWidgets()
    }

    // MARK: - Step 9: Initialize Data and Setup
    dataManager.loadData()
    // mergeDataFromCentralStorageAsync() runs from MainView instead, so it doesn't block launch

    if let error = databaseError {
        uiState.showDatabaseError(error)
    }

    let migrationIssues = getPendingMigrationIssues()
    for issue in migrationIssues {
        uiState.reportMigrationIssue(issue.message, details: issue.details)
    }

    if !isTesting {
        // Fetches whatever changed on other devices while the app wasn't running
        NSUbiquitousKeyValueStore.default.synchronize()

        compassCheckManager.setupCompassCheckNotification()

        #if os(macOS)
            publishPrioritiesChangedByMCPServer(dataManager: dataManager)
        #endif
    }

    // MARK: - Step 10: Return Complete App Components
    return AppComponents(
        modelContainer: container,
        modelContext: finalModelContext,
        preferences: finalPreferences,
        uiState: uiState,
        dataManager: dataManager,
        compassCheckManager: compassCheckManager,
        pushNotificationManager: pushNotificationManager,
        timeProvider: finalTimeProvider,
        timeProviderWrapper: TimeProviderWrapper(finalTimeProvider),
        isTesting: isTesting
    )
}

#if os(macOS)
    @MainActor
    private func publishPrioritiesChangedByMCPServer(dataManager: DataManager) {
        guard let signal = AppGroup.folder.map(PriorityChangeSignal.init) else { return }
        let publish: @MainActor @Sendable () -> Void = {
            if signal.receive() { dataManager.publishPriorities() }
        }
        PriorityChangeSignal.observe(publish)
        publish()
    }
#endif

extension CloudPreferences: WidgetUpdater {
    /// Reloads even when the priorities are unchanged, because the "Get me a Task" widget shows any open task
    public func updatePriorities(prioTasks: [TaskItem]) {
        setPriorities(prioTasks.map { (title: $0.title, uuid: $0.id) })
        reloadWidgets()
    }

    public func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

