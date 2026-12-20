import Foundation
import MCP
import SwiftData
import Testing
import tdgCoreMain
import tdgCoreWidget

@testable import tdgCoreMCP

struct ToolFailure: Error {
    let message: String
}

/// The tools on an empty in-memory database, at 15:30 local time on 10 March 2027.
@MainActor
struct MCPTestServer {
    static let now = Calendar.current.date(
        from: DateComponents(year: 2027, month: 3, day: 10, hour: 15, minute: 30))!

    let router: MCPToolRouter

    init(
        preferences: KeyValueStorage? = TestPreferences(), onPriorityChange: @escaping @MainActor () -> Void = {}
    ) throws {
        let timeProvider = MockTimeProvider(fixedNow: Self.now)
        router = MCPToolRouter(
            container: try sharedModelContainer(inMemory: true, withCloud: false).get(),
            timeProvider: timeProvider,
            loadPreferences: { preferences.map { CloudPreferences(store: $0, timeProvider: timeProvider) } },
            onPriorityChange: onPriorityChange)
    }

    @discardableResult
    func call(_ tool: String, _ arguments: [String: Value] = [:]) async throws -> String {
        let result = try await router.handle(name: tool, arguments: arguments)
        guard case .text(let text, _, _)? = result.content.first else {
            throw ToolFailure(message: "no text in the result")
        }
        if result.isError == true { throw ToolFailure(message: text) }
        return text
    }

    func object(_ tool: String, _ arguments: [String: Value] = [:]) async throws -> [String: Any] {
        try #require(try json(await call(tool, arguments)) as? [String: Any])
    }

    func list(_ tool: String, _ arguments: [String: Value] = [:]) async throws -> [[String: Any]] {
        try #require(try json(await call(tool, arguments)) as? [[String: Any]])
    }

    private func json(_ text: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(text.utf8))
    }

    /// Creates a task and returns its ID.
    func createTask(_ arguments: [String: Value] = [:]) async throws -> Value {
        let task = try await object("create_task", arguments.merging(["title": "Task"]) { given, _ in given })
        return .string(try #require(task["id"] as? String))
    }

    func task(_ id: Value) async throws -> [String: Any] {
        try await object("get_task", ["id": id])
    }

    func titles(_ arguments: [String: Value]) async throws -> Set<String> {
        Set(try await list("find_tasks", arguments).compactMap { $0["title"] as? String })
    }
}
