import Foundation
import MCP
import SwiftData
import tdgCoreMain
import tdgCoreWidget

@MainActor
public struct MCPToolRouter {
    let container: ModelContainer
    let timeProvider: TimeProvider
    let loadPreferences: @MainActor () -> CloudPreferences?
    let onPriorityChange: @MainActor () -> Void

    /// `loadPreferences` runs for every call, because the app can change them while the server is running.
    public init(
        container: ModelContainer, timeProvider: TimeProvider,
        loadPreferences: @escaping @MainActor () -> CloudPreferences?,
        onPriorityChange: @escaping @MainActor () -> Void
    ) {
        self.container = container
        self.timeProvider = timeProvider
        self.loadPreferences = loadPreferences
        self.onPriorityChange = onPriorityChange
    }

    public func handle(name: String, arguments: [String: Value]?) async throws -> CallTool.Result {
        do {
            let result = try run(name, ToolArguments(arguments))
            let json = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
            return CallTool.Result(content: [
                .text(text: String(decoding: json, as: UTF8.self), annotations: nil, _meta: nil)
            ])
        } catch let error as ToolError {
            return CallTool.Result(
                content: [.text(text: "Error: \(error.message)", annotations: nil, _meta: nil)], isError: true)
        }
    }

    private func run(_ name: String, _ arguments: ToolArguments) throws -> Any {
        switch name {
        case "find_tasks": return try findTasks(arguments)
        case "get_task": return try getTask(arguments)
        case "get_statistics": return try getStatistics(arguments)
        case "get_compass_check_status": return try getCompassCheckStatus()
        case "get_preferences": return try getPreferences()
        case "list_tags": return try listTags()
        case "create_task": return try createTask(arguments)
        case "update_task": return try updateTask(arguments)
        case "manage_tags": return try manageTags(arguments)
        case "add_comment": return try addComment(arguments)
        case "delete_task": return try deleteTask(arguments)
        default: throw ToolError("Unknown tool '\(name)'")
        }
    }

    // MARK: - Shared

    private func preferences() throws -> CloudPreferences {
        guard let preferences = loadPreferences() else {
            throw ToolError(
                "The preferences are not available. Open Three Daily Goals on this Mac once, then try again.")
        }
        return preferences
    }

    private var dueDateFormat: DueDateFormat {
        DueDateFormat(calendar: timeProvider.calendar)
    }

    private var serializer: TaskSerializer {
        TaskSerializer(
            shortIdPrefix: loadPreferences()?.shortIdPrefix ?? ShortIdHelper.defaultPrefix,
            dueDateFormat: dueDateFormat)
    }

    private func allTasks(in context: ModelContext) throws -> [TaskItem] {
        try context.fetch(FetchDescriptor<TaskItem>())
    }

    private func task(_ arguments: ToolArguments, in context: ModelContext) throws -> TaskItem {
        let id = try arguments.required("id")
        guard let parsed = ShortIdHelper.parseTaskId(id) else {
            throw ToolError("Invalid task ID format '\(id)'. Provide a full UUID or short ID (e.g. TDG-A1B2C3D4)")
        }

        let matches = try allTasks(in: context).filter { task in
            switch parsed {
            case .fullUUID(let uuid): return task.uuid == uuid
            case .shortHex(let hex): return task.uuid.uuidString.hasPrefix(hex)
            }
        }
        guard let task = matches.first else { throw ToolError("No task found with ID '\(id)'") }
        guard matches.count == 1 else {
            throw ToolError("ID '\(id)' matches \(matches.count) tasks. Use the full UUID to disambiguate.")
        }
        return task
    }

    // MARK: - Read

    private func findTasks(_ arguments: ToolArguments) throws -> Any {
        var tasks = try allTasks(in: ModelContext(container))

        if let state = try arguments.state() {
            tasks = tasks.filter { $0.state == state }
        }

        if let query = try arguments.string("query")?.lowercased(), !query.isEmpty {
            tasks = tasks.filter { task in
                ([task.title, task.details] + task.tags).contains { $0.lowercased().contains(query) }
            }
        }

        if let tags = try arguments.tags() {
            tasks = tasks.filter { Set(tags).isSubset(of: $0.tags) }
        }

        if let days = try arguments.int("due_within_days", in: ToolLimits.dueWithinDays) {
            let dueDays = timeProvider.getDate(inDays: 0)..<timeProvider.getDate(inDays: days + 1)
            tasks = tasks.filter { $0.dueDate.map(dueDays.contains) ?? false }
        }

        return tasks.sorted { $0.changed < $1.changed }.map(serializer.summary)
    }

    private func getTask(_ arguments: ToolArguments) throws -> Any {
        serializer.detail(try task(arguments, in: ModelContext(container)))
    }

    private func getStatistics(_ arguments: ToolArguments) throws -> Any {
        var tasks = try allTasks(in: ModelContext(container))
        let tag = try arguments.tag()
        if let tag {
            tasks = tasks.filter { $0.tags.contains(tag) }
        }

        var counts = ["total": tasks.count]
        for state in TaskItemState.allCases {
            counts[state.apiName] = tasks.count { $0.state == state }
        }

        var result: [String: Any] = ["counts": counts]
        result["filtered_by_tag"] = tag
        return result
    }

    private func getCompassCheckStatus() throws -> Any {
        let preferences = try preferences()
        return [
            "current_streak": preferences.daysOfCompassCheck,
            "longest_streak": preferences.longestStreak,
            "last_check": preferences.hasDoneCompassCheck ? formatTimestamp(preferences.lastCompassCheck) : NSNull(),
            "done_today": preferences.didCompassCheckToday,
            "streak_active": preferences.isStreakActive,
        ] as [String: Any]
    }

    private func getPreferences() throws -> Any {
        let preferences = try preferences()
        let time = preferences.compassCheckTimeComponents
        let twoDigits = IntegerFormatStyle<Int>.number.precision(.integerLength(2)).locale(
            Locale(identifier: "en_US_POSIX"))
        return [
            "expiry_after_days": preferences.expiryAfter,
            "compass_check_time":
                "\((time.hour ?? 0).formatted(twoDigits)):\((time.minute ?? 0).formatted(twoDigits))",
            "notifications_enabled": preferences.notificationsEnabled,
            "short_id_prefix": preferences.shortIdPrefix,
        ] as [String: Any]
    }

    private func listTags() throws -> Any {
        let activeTasks = try allTasks(in: ModelContext(container)).filter(\.isActive)
        let counts = Dictionary(activeTasks.flatMap(\.tags).map { ($0, 1) }, uniquingKeysWith: +)
        return
            counts
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .map { ["tag": $0.key, "active_count": $0.value] as [String: Any] }
    }

    // MARK: - Write

    private func edit(_ arguments: ToolArguments, _ change: (TaskItem) -> Void) throws -> Any {
        let context = ModelContext(container)
        let task = try task(arguments, in: context)
        let wasPriority = task.isPriority
        change(task)
        try context.save()
        if wasPriority || task.isPriority { onPriorityChange() }

        return serializer.summary(task)
    }

    private func createTask(_ arguments: ToolArguments) throws -> Any {
        guard let title = try arguments.title() else { throw ToolError("'title' is required") }
        let state = try arguments.state(TaskItemState.creatable) ?? .open
        let details = try arguments.string("details")
        let dueDate = try arguments.string("due_date").map(dueDateFormat.date)
        let tags = try arguments.tags()

        let context = ModelContext(container)
        let task = TaskItem(title: title, changedDate: timeProvider.now, state: state)
        if let details { task.setDetails(details) }
        if let dueDate { task.setDueDate(dueDate) }
        if let tags { task.updateTags(tags, createComments: false) }
        context.insert(task)
        try context.save()
        if task.isPriority { onPriorityChange() }

        return serializer.summary(task)
    }

    private func updateTask(_ arguments: ToolArguments) throws -> Any {
        let title = try arguments.title()
        let details = try arguments.string("details")
        let url = try arguments.string("url")
        let dueDateText = try arguments.string("due_date")
        let dueDate = try dueDateText.flatMap { $0.isEmpty ? nil : try dueDateFormat.date(from: $0) }
        let estimatedMinutes = try arguments.int("estimated_minutes", in: ToolLimits.estimatedMinutes)
        let state = try arguments.state()

        return try edit(arguments) { task in
            if let title { task.setTitle(title) }
            if let details { task.setDetails(details) }
            if let url { task.setUrl(url) }
            if dueDateText != nil { task.setDueDate(dueDate) }
            if let estimatedMinutes { task.setEstimatedMinutes(estimatedMinutes) }
            if let state { task.setState(state) }
        }
    }

    private func manageTags(_ arguments: ToolArguments) throws -> Any {
        let actionName = try arguments.required("action")
        guard let action = TagAction(rawValue: actionName) else {
            throw ToolError("Invalid action '\(actionName)'. Valid: \(TagAction.names.joined(separator: ", "))")
        }
        guard let tags = try arguments.tags() else { throw ToolError("'tags' is required") }

        return try edit(arguments) { task in
            switch action {
            case .add: task.updateTags(task.tags + tags)
            case .remove: task.updateTags(task.tags.filter { !tags.contains($0) })
            case .set: task.updateTags(tags)
            }
        }
    }

    private func addComment(_ arguments: ToolArguments) throws -> Any {
        let text = try arguments.required("text").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ToolError("'text' must not be empty") }

        return try edit(arguments) { $0.addComment(text: text) }
    }

    private func deleteTask(_ arguments: ToolArguments) throws -> Any {
        let context = ModelContext(container)
        let task = try task(arguments, in: context)
        guard task.canBeDeleted else {
            throw ToolError(
                "Only closed or dead tasks can be deleted. This task is '\(task.state.apiName)'.")
        }
        let summary = serializer.summary(task)
        context.delete(task)
        try context.save()

        return summary
    }
}

enum TagAction: String, CaseIterable {
    case add, remove, set

    static let names = allCases.map(\.rawValue)
}

enum ToolLimits {
    static let dueWithinDays = 0...36_500
    static let estimatedMinutes = 0...1_000_000
}
