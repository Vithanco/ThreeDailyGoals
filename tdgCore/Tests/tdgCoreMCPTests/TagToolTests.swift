import MCP
import Testing

@testable import tdgCoreMCP

@MainActor
struct TagToolTests {
    let server: MCPTestServer

    init() throws {
        server = try MCPTestServer()
    }

    private func tags(_ id: Value) async throws -> [String] {
        try #require(try await server.task(id)["tags"] as? [String])
    }

    @Test(arguments: ["add", "remove", "set"])
    func tagsThatAreNotTextLeaveTheTaskAlone(action: String) async throws {
        let id = try await server.createTask(["tags": ["work"]])

        await #expect(throws: ToolFailure.self) {
            try await server.call("manage_tags", ["id": id, "action": .string(action), "tags": [1, 2]])
        }

        #expect(try await tags(id) == ["work"])
    }

    @Test func tagsAreTrimmedAndCaseInsensitive() async throws {
        let id = try await server.createTask(["tags": ["work", "home"]])

        #expect(try await server.list("find_tasks", ["tags": [" Work "]]).count == 1)
        try await server.call("manage_tags", ["id": id, "action": "remove", "tags": [" Work "]])

        #expect(try await tags(id) == ["home"])
    }

    @Test func tagsCanBeAddedAndReplaced() async throws {
        let id = try await server.createTask(["tags": ["work"]])

        try await server.call("manage_tags", ["id": id, "action": "add", "tags": ["home"]])
        #expect(try await tags(id) == ["work", "home"])

        try await server.call("manage_tags", ["id": id, "action": "set", "tags": []])
        #expect(try await tags(id).isEmpty)
    }
}
