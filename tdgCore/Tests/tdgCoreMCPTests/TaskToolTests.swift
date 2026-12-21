import MCP
import Testing
import tdgCoreMain

@testable import tdgCoreMCP

@MainActor
struct TaskToolTests {
    let server: MCPTestServer

    init() throws {
        server = try MCPTestServer()
    }

    // MARK: - Titles

    /// The app deletes tasks without a title, details, URL and attachments when it launches.
    @Test(arguments: ["", "   ", emptyTaskTitle])
    func blankTitlesAreRejected(title: String) async throws {
        let id = try await server.createTask(["title": "Keep me", "tags": ["work"]])

        await #expect(throws: ToolFailure.self) {
            try await server.call("update_task", ["id": id, "title": .string(title)])
        }
        await #expect(throws: ToolFailure.self) {
            try await server.call("create_task", ["title": .string(title)])
        }

        #expect(try await server.task(id)["title"] as? String == "Keep me")
        #expect(try await server.list("find_tasks").count == 1)
    }

    // MARK: - Updates

    @Test func onlyProvidedFieldsChange() async throws {
        let id = try await server.createTask(["title": "Old", "details": "Same", "due_date": "2027-03-12"])

        try await server.call("update_task", ["id": id, "title": "New", "estimated_minutes": 25])

        let task = try await server.task(id)
        #expect(task["title"] as? String == "New")
        #expect(task["details"] as? String == "Same")
        #expect(task["due_date"] as? String == "2027-03-12")
        #expect(task["estimated_minutes"] as? Int == 25)
    }

    @Test func nothingChangesWhenOneFieldIsInvalid() async throws {
        let id = try await server.createTask(["title": "Old"])

        await #expect(throws: ToolFailure.self) {
            try await server.call("update_task", ["id": id, "title": "New", "due_date": "tomorrow"])
        }

        #expect(try await server.task(id)["title"] as? String == "Old")
    }

    @Test(
        arguments: [
            ["title": 5], ["details": true], ["url": ["a"]], ["due_date": 20_270_312], ["estimated_minutes": "soon"],
            ["estimated_minutes": -5], ["estimated_minutes": 2.5],
        ] as [[String: Value]])
    func invalidUpdatesAreRejected(arguments: [String: Value]) async throws {
        let id = try await server.createTask()

        await #expect(throws: ToolFailure.self) {
            try await server.call("update_task", arguments.merging(["id": id]) { given, _ in given })
        }
    }

    // MARK: - Due dates

    @Test func dueDateIsReturnedAsGiven() async throws {
        let id = try await server.createTask(["due_date": "2027-03-10"])
        let dueDate = try #require(try await server.task(id)["due_date"] as? String)
        #expect(dueDate == "2027-03-10")

        try await server.call("update_task", ["id": id, "due_date": .string(dueDate)])
        #expect(try await server.task(id)["due_date"] as? String == "2027-03-10")
    }

    @Test func emptyDueDateClearsIt() async throws {
        let id = try await server.createTask(["due_date": "2027-03-10"])
        try await server.call("update_task", ["id": id, "due_date": ""])
        #expect(try await server.task(id)["due_date"] == nil)
    }

    @Test(arguments: ["27-03-10", "2027-3-1", "2027-02-30", "10.03.2027", "2027-03-10T00:00:00Z"])
    func malformedDatesAreRejected(date: String) async throws {
        await #expect(throws: ToolFailure.self) {
            try await server.call("create_task", ["title": "Task", "due_date": .string(date)])
        }
    }

    @Test func dueWithinDaysCountsFromToday() async throws {
        for (title, date) in [
            ("yesterday", "2027-03-09"), ("today", "2027-03-10"), ("tomorrow", "2027-03-11"), ("later", "2027-03-12"),
        ] {
            _ = try await server.createTask(["title": .string(title), "due_date": .string(date)])
        }
        _ = try await server.createTask(["title": "undated"])

        #expect(try await server.titles(["due_within_days": 0]) == ["today"])
        #expect(try await server.titles(["due_within_days": 1]) == ["today", "tomorrow"])
    }

    // MARK: - States

    @Test(arguments: ["open", "priority", "pendingResponse"])
    func statesHaveTheSameNameInAndOut(state: String) async throws {
        let id = try await server.createTask(["state": .string(state)])

        #expect(try await server.task(id)["state"] as? String == state)
        #expect(try await server.list("find_tasks", ["state": .string(state)]).count == 1)
    }

    @Test func statisticsUseTheStateNamesOfTheSchema() async throws {
        _ = try await server.createTask(["state": "pendingResponse"])

        let counts = try #require(try await server.object("get_statistics")["counts"] as? [String: Int])

        #expect(
            counts == ["open": 0, "priority": 0, "pendingResponse": 1, "closed": 0, "dead": 0, "total": 1])
    }

    @Test(arguments: ["closed", "dead", "done"])
    func tasksCannotBeCreatedInOtherStates(state: String) async throws {
        await #expect(throws: ToolFailure.self) {
            try await server.call("create_task", ["title": "Task", "state": .string(state)])
        }
    }

    // MARK: - Filters

    @Test(
        arguments: [
            ["tags": "work"], ["tags": [1]], ["state": 1], ["query": 1], ["due_within_days": "soon"],
            ["due_within_days": -1],
        ] as [[String: Value]])
    func invalidFiltersAreRejected(arguments: [String: Value]) async throws {
        await #expect(throws: ToolFailure.self) {
            try await server.call("find_tasks", arguments)
        }
    }

    // MARK: - Contract

    @Test func toolsThatOverwriteDataSaySo() {
        let destructive = allTools.filter { $0.annotations.destructiveHint == true }.map(\.name)
        #expect(Set(destructive) == ["update_task", "manage_tags", "delete_task"])
    }
}
