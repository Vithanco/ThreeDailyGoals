import Foundation
import MCP
import Testing
import tdgCoreWidget

@testable import tdgCoreMCP

@MainActor
struct PreferenceToolTests {

    private func store(lastCheckHoursAgo hours: Double?) -> KeyValueStorage {
        let store = TestPreferences()
        store.set(7, forKey: .daysOfCompassCheck)
        store.set(21, forKey: .longestStreak)
        store.set(45, forKey: .expiryAfter)
        store.set(17, forKey: .compassCheckTimeHour)
        store.set(5, forKey: .compassCheckTimeMinute)
        store.set(false, forKey: .notificationsEnabled)
        store.set("HOME", forKey: .shortIdPrefix)
        if let hours {
            store.set(MCPTestServer.now.addingTimeInterval(-hours * 3600), forKey: .lastCompassCheckString)
        }
        return store
    }

    /// A check counts for the period from noon to noon, and it is 15:30.
    @Test(arguments: [(1.0, true, 7), (20.0, false, 7), (72.0, false, 0)])
    func compassCheckStatusComesFromTheApp(hoursAgo: Double, doneToday: Bool, streak: Int) async throws {
        let server = try MCPTestServer(preferences: store(lastCheckHoursAgo: hoursAgo))

        let status = try await server.object("get_compass_check_status")

        #expect(status["done_today"] as? Bool == doneToday)
        #expect(status["current_streak"] as? Int == streak)
        #expect(status["longest_streak"] as? Int == 21)
    }

    @Test func noCompassCheckYetIsNotDoneToday() async throws {
        let server = try MCPTestServer(preferences: store(lastCheckHoursAgo: nil))

        let status = try await server.object("get_compass_check_status")

        #expect(status["done_today"] as? Bool == false)
        #expect(status["streak_active"] as? Bool == false)
        #expect(status["current_streak"] as? Int == 0)
        #expect(status["last_check"] is NSNull)
    }

    @Test func preferencesComeFromTheApp() async throws {
        let server = try MCPTestServer(preferences: store(lastCheckHoursAgo: 1))

        let preferences = try await server.object("get_preferences")

        #expect(preferences["expiry_after_days"] as? Int == 45)
        #expect(preferences["compass_check_time"] as? String == "17:05")
        #expect(preferences["notifications_enabled"] as? Bool == false)
        #expect(preferences["short_id_prefix"] as? String == "HOME")
    }

    private func preferencesReadByAIClient(from store: TestPreferences) async throws -> [String: Any] {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = PreferencesFile(folder: folder)
        _ = MirroredKeyValueStore(store: store, file: file)
        return try await MCPTestServer(preferences: file.read()).object("get_preferences")
    }

    @Test("Given no check time was ever chosen, when an AI client reads the preferences, then it is 18:00")
    func checkTimeNeverChosen() async throws {
        let preferences = try await preferencesReadByAIClient(from: TestPreferences())
        #expect(preferences["compass_check_time"] as? String == "18:00")
    }

    @Test("Given midnight was chosen, when an AI client reads the preferences, then the check time is 00:00")
    func midnightChosen() async throws {
        let store = TestPreferences()
        store.set(0, forKey: .compassCheckTimeHour)
        store.set(0, forKey: .compassCheckTimeMinute)
        let preferences = try await preferencesReadByAIClient(from: store)
        #expect(preferences["compass_check_time"] as? String == "00:00")
    }

    @Test("Given the reminder switch was never touched, when an AI client reads the preferences, then reminders are on")
    func reminderSwitchNeverTouched() async throws {
        let preferences = try await preferencesReadByAIClient(from: TestPreferences())
        #expect(preferences["notifications_enabled"] as? Bool == true)
    }

    @Test func shortIdsUseTheConfiguredPrefix() async throws {
        let server = try MCPTestServer(preferences: store(lastCheckHoursAgo: 1))
        let id = try await server.createTask()
        let shortId = try #require(try await server.task(id)["short_id"] as? String)

        #expect(shortId.hasPrefix("HOME-"))
        #expect(try await server.task(.string(shortId))["title"] as? String == "Task")
    }

    @Test(arguments: ["get_compass_check_status", "get_preferences"])
    func missingPreferencesAreReportedInsteadOfDefaults(tool: String) async throws {
        let server = try MCPTestServer(preferences: nil)

        await #expect(throws: ToolFailure.self) {
            try await server.call(tool)
        }
    }

    @Test func tasksWorkWithoutPreferences() async throws {
        let server = try MCPTestServer(preferences: nil)
        #expect(try await server.task(server.createTask())["title"] as? String == "Task")
    }

    // MARK: - Widget

    @Test func onlyChangesToPrioritiesAreAnnounced() async throws {
        var announcements = 0
        let server = try MCPTestServer(onPriorityChange: { announcements += 1 })

        let open = try await server.createTask()
        try await server.call("update_task", ["id": open, "title": "Still open"])
        #expect(announcements == 0)

        let priority = try await server.createTask(["state": "priority"])
        #expect(announcements == 1)
        try await server.call("update_task", ["id": priority, "title": "Renamed"])
        #expect(announcements == 2)
    }
}
