import Foundation
import MCP
import SwiftData
import Testing
import UniformTypeIdentifiers
import tdgCoreMain

@testable import tdgCoreMCP

@MainActor
struct StateCommentDeleteTests {
    let server: MCPTestServer

    init() throws {
        server = try MCPTestServer()
    }

    private func history(_ id: Value) async throws -> [String] {
        let comments = try #require(try await server.task(id)["comments"] as? [[String: Any]])
        return comments.compactMap { $0["text"] as? String }
    }

    private func createTask(in state: String) async throws -> Value {
        let id = try await server.createTask()
        try await server.call("update_task", ["id": id, "state": .string(state)])
        return id
    }

    // MARK: - States

    @Test(arguments: ["priority", "pendingResponse", "closed", "dead"])
    func tasksCanMoveToEveryStateAndBack(state: String) async throws {
        let id = try await createTask(in: state)
        #expect(try await server.task(id)["state"] as? String == state)
        #expect(try await history(id).count == 1)

        try await server.call("update_task", ["id": id, "state": "open"])
        #expect(try await server.task(id)["state"] as? String == "open")
        #expect(try await history(id).count == 2)
    }

    @Test func onlyClosedTasksHaveAClosedDate() async throws {
        let id = try await createTask(in: "closed")
        #expect(try await server.task(id)["closed"] != nil)

        try await server.call("update_task", ["id": id, "state": "open"])
        #expect(try await server.task(id)["closed"] == nil)
    }

    @Test func theSameStateIsNotLogged() async throws {
        let id = try await server.createTask()
        try await server.call("update_task", ["id": id, "state": "open"])
        #expect(try await history(id).isEmpty)
    }

    @Test(arguments: ["done", "Closed", ""])
    func nothingChangesWhenTheStateIsInvalid(state: String) async throws {
        let id = try await server.createTask(["title": "Old"])

        await #expect(throws: ToolFailure.self) {
            try await server.call("update_task", ["id": id, "title": "New", "state": .string(state)])
        }

        #expect(try await server.task(id)["title"] as? String == "Old")
    }

    // MARK: - Comments

    @Test func commentsAreTrimmedAndCountAsActivity() async throws {
        let id = try await server.createTask()
        let changed = try await server.task(id)["changed"] as? String

        try await server.call("add_comment", ["id": id, "text": "  Called the bank \n"])

        #expect(try await history(id) == ["Called the bank"])
        #expect(try await server.task(id)["changed"] as? String != changed)
    }

    @Test(arguments: [[:], ["text": ""], ["text": " \n "], ["text": 5]] as [[String: Value]])
    func blankCommentsAreRejected(arguments: [String: Value]) async throws {
        let id = try await server.createTask()

        await #expect(throws: ToolFailure.self) {
            try await server.call("add_comment", arguments.merging(["id": id]) { given, _ in given })
        }

        #expect(try await history(id).isEmpty)
    }

    // MARK: - Deletion

    @Test(arguments: ["closed", "dead"])
    func deletingRemovesTheTaskWithItsHistoryAndAttachments(state: String) async throws {
        let id = try await createTask(in: state)
        let context = ModelContext(server.router.container)
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
        try Data("Notes".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let task = try #require(try context.fetch(FetchDescriptor<TaskItem>()).first)
        _ = try addAttachment(fileURL: file, type: .plainText, to: task, in: context)
        #expect(try context.fetchCount(FetchDescriptor<tdgCoreMain.Attachment>()) == 1)

        let result = try await server.object("delete_task", ["id": id])

        #expect(result["title"] as? String == "Task")
        let remaining = ModelContext(server.router.container)
        #expect(try remaining.fetchCount(FetchDescriptor<TaskItem>()) == 0)
        #expect(try remaining.fetchCount(FetchDescriptor<tdgCoreMain.Comment>()) == 0)
        #expect(try remaining.fetchCount(FetchDescriptor<tdgCoreMain.Attachment>()) == 0)
    }

    @Test func otherTasksSurviveADeletion() async throws {
        _ = try await server.createTask(["title": "Keep me"])
        let id = try await createTask(in: "closed")

        try await server.call("delete_task", ["id": id])

        #expect(try await server.titles([:]) == ["Keep me"])
    }

    @Test(arguments: ["open", "priority", "pendingResponse"])
    func activeTasksCannotBeDeleted(state: String) async throws {
        let id = try await createTask(in: state)

        await #expect(throws: ToolFailure.self) {
            try await server.call("delete_task", ["id": id])
        }

        #expect(try await server.task(id)["state"] as? String == state)
    }

    // MARK: - Shared

    @Test(arguments: ["delete_task", "add_comment"])
    func unknownTasksAreReported(tool: String) async throws {
        let failure = await #expect(throws: ToolFailure.self) {
            try await server.call(tool, ["id": .string(UUID().uuidString), "text": "Hello"])
        }
        #expect(failure?.message.contains("No task found") == true)
    }

    @Test func enteringAndLeavingPriorityIsAnnounced() async throws {
        var announcements = 0
        let server = try MCPTestServer(onPriorityChange: { announcements += 1 })
        let id = try await server.createTask()

        try await server.call("update_task", ["id": id, "state": "priority"])
        #expect(announcements == 1)
        try await server.call("update_task", ["id": id, "state": "closed"])
        #expect(announcements == 2)
        try await server.call("update_task", ["id": id, "state": "open"])
        #expect(announcements == 2)
    }
}
