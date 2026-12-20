import MCP
import Testing

@testable import tdgCoreMCP

/// Input that used to take the whole server down.
@MainActor
struct CrashTests {
    let server: MCPTestServer

    init() throws {
        server = try MCPTestServer()
    }

    @Test(arguments: [.double(1e300), .double(.infinity), .int(.max)] as [Value])
    func hugeNumbersAreRejected(number: Value) async throws {
        await #expect(throws: ToolFailure.self) {
            try await server.call("find_tasks", ["due_within_days": number])
        }
    }

    /// Tags are stored as comma-separated text.
    @Test(arguments: ["", "  ", "a,b"])
    func tagsThatCannotBeStoredAreRejected(tag: String) async throws {
        let id = try await server.createTask()

        await #expect(throws: ToolFailure.self) {
            try await server.call("manage_tags", ["id": id, "action": "add", "tags": [.string(tag)]])
        }
        await #expect(throws: ToolFailure.self) {
            try await server.call("create_task", ["title": "Task", "tags": [.string(tag)]])
        }
    }
}
