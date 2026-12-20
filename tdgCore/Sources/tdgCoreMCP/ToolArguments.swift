import Foundation
import MCP
import tdgCoreMain
import tdgCoreWidget

/// A problem the client can fix. Its message is returned to the client.
struct ToolError: Error {
    let message: String

    init(_ message: String) {
        self.message = message
    }
}

/// Typed access to the arguments of a tool call. A value of the wrong type is an error,
/// because ignoring it would return misleading results or change data the client didn't mean to change.
struct ToolArguments {
    private let values: [String: Value]

    init(_ values: [String: Value]?) {
        self.values = (values ?? [:]).filter { !$0.value.isNull }
    }

    func string(_ key: String) throws -> String? {
        guard let value = values[key] else { return nil }
        guard case .string(let string) = value else { throw ToolError("'\(key)' must be a string") }
        return string
    }

    func required(_ key: String) throws -> String {
        guard let string = try string(key) else { throw ToolError("'\(key)' is required") }
        return string
    }

    func int(_ key: String, in range: ClosedRange<Int>) throws -> Int? {
        guard let value = values[key] else { return nil }
        let number: Int?
        switch value {
        case .int(let int): number = int
        case .double(let double): number = Int(exactly: double)
        default: number = nil
        }
        guard let number, range.contains(number) else {
            throw ToolError("'\(key)' must be a whole number from \(range.lowerBound) to \(range.upperBound)")
        }
        return number
    }

    /// The app deletes tasks that have neither a title nor any other content when it launches.
    func title() throws -> String? {
        guard let title = try string("title") else { return nil }
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, title != emptyTaskTitle else {
            throw ToolError("'title' must not be empty")
        }
        return title
    }

    func tags() throws -> [String]? {
        guard let value = values["tags"] else { return nil }
        guard case .array(let elements) = value else { throw ToolError("'tags' must be a list of strings") }
        return try elements.map { element in
            guard case .string(let string) = element else { throw ToolError("'tags' must be a list of strings") }
            return try normalizedTag(string)
        }
    }

    func tag() throws -> String? {
        try string("tag").map(normalizedTag)
    }

    func state(_ allowed: [TaskItemState] = TaskItemState.allCases) throws -> TaskItemState? {
        guard let name = try string("state") else { return nil }
        guard let state = allowed.first(where: { $0.apiName == name }) else {
            throw ToolError("Invalid state '\(name)'. Valid: \(allowed.map(\.apiName).joined(separator: ", "))")
        }
        return state
    }

    private func normalizedTag(_ tag: String) throws -> String {
        let normalized = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        // Tags are stored as comma-separated text
        guard !normalized.isEmpty, !normalized.contains(",") else {
            throw ToolError("Invalid tag '\(tag)'. Tags must not be empty or contain a comma")
        }
        return normalized
    }
}

extension TaskItemState {
    /// The name clients use. `description` is for people and differs for some states.
    var apiName: String {
        switch self {
        case .open: return "open"
        case .priority: return "priority"
        case .pendingResponse: return "pendingResponse"
        case .closed: return "closed"
        case .dead: return "dead"
        }
    }

    static let creatable: [TaskItemState] = [.open, .priority, .pendingResponse]
}

/// A due date without a time, in the user's time zone.
struct DueDateFormat {
    private let formatter: DateFormatter

    init(calendar: Calendar) {
        formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
    }

    func string(from date: Date) -> String {
        formatter.string(from: date)
    }

    func date(from string: String) throws -> Date {
        // DateFormatter alone also accepts shortened forms such as 27-3-1
        guard let date = formatter.date(from: string), self.string(from: date) == string else {
            throw ToolError("Invalid date '\(string)'. Expected YYYY-MM-DD")
        }
        return date
    }
}
