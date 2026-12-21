import MCP
import tdgCoreMain

public let allTools: [Tool] = [
    findTasksTool,
    getTaskTool,
    getStatisticsTool,
    getCompassCheckStatusTool,
    getPreferencesTool,
    listTagsTool,
    createTaskTool,
    updateTaskTool,
    manageTagsTool,
    addCommentTool,
    deleteTaskTool,
]

let findTasksTool = Tool(
    name: "find_tasks",
    description:
        "Search and filter tasks. Returns a summary list (id, short_id, title, state, tags, due_date, changed, created). All filters are AND-combined. With no parameters, returns all tasks.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "query": .object([
                "type": .string("string"),
                "description": .string("Full-text search across title, details, and tags (case-insensitive)"),
            ]),
            "state": .object([
                "type": .string("string"),
                "description": .string("Filter by task state"),
                "enum": stateNames(TaskItemState.allCases),
            ]),
            "tags": .object([
                "type": .string("array"),
                "items": .object(["type": .string("string")]),
                "description": .string("Filter by tags. Tasks must have ALL specified tags."),
            ]),
            "due_within_days": .object([
                "type": .string("integer"),
                "description": .string(
                    "Only return tasks due from today (0) up to this many days ahead. Overdue tasks are not included."),
                "minimum": .int(ToolLimits.dueWithinDays.lowerBound),
                "maximum": .int(ToolLimits.dueWithinDays.upperBound),
            ]),
        ]),
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let getTaskTool = Tool(
    name: "get_task",
    description:
        "Get full details of a single task including comments (audit trail), attachment metadata, details, URL, and estimated minutes.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "id": .object([
                "type": .string("string"),
                "description": .string("The task ID — full UUID, short ID (e.g. TDG-A1B2C3D4), or bare 8-char hex"),
            ])
        ]),
        "required": .array([.string("id")]),
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let getStatisticsTool = Tool(
    name: "get_statistics",
    description:
        "Get task counts grouped by state (open, priority, pendingResponse, closed, dead). Optionally filter by a specific tag to see how many tasks with that tag are in each state.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "tag": .object([
                "type": .string("string"),
                "description": .string("If provided, only count tasks that have this tag"),
            ])
        ]),
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let getCompassCheckStatusTool = Tool(
    name: "get_compass_check_status",
    description:
        "Get the Compass Check daily review status: current streak, longest streak, last check date, and whether the check was done today (last_check is null if there never was one). The app provides this data, so it may be stale if the app has not run recently on this Mac.",
    inputSchema: .object([
        "type": .string("object")
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let getPreferencesTool = Tool(
    name: "get_preferences",
    description:
        "Get app preferences: task expiry days, compass check scheduled time (HH:MM, local time), whether notifications are enabled, and short ID prefix. The app provides this data, so it may be stale if the app has not run recently on this Mac.",
    inputSchema: .object([
        "type": .string("object")
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let listTagsTool = Tool(
    name: "list_tags",
    description:
        "List the tags of active tasks (open + priority + pendingResponse) with the number of tasks using each tag.",
    inputSchema: .object([
        "type": .string("object")
    ]),
    annotations: .init(readOnlyHint: true, openWorldHint: false)
)

let createTaskTool = Tool(
    name: "create_task",
    description:
        "Create a new task. Returns the created task summary. State is restricted to open (default), priority, or pendingResponse.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "title": .object([
                "type": .string("string"),
                "description": .string("The task title (required)"),
            ]),
            "details": .object([
                "type": .string("string"),
                "description": .string("Task description/details"),
            ]),
            "tags": .object([
                "type": .string("array"),
                "items": .object(["type": .string("string")]),
                "description": .string("Tags to assign to the task"),
            ]),
            "due_date": .object([
                "type": .string("string"),
                "description": .string("Due date in YYYY-MM-DD format"),
            ]),
            "state": .object([
                "type": .string("string"),
                "description": .string("Initial state (default: open)"),
                "enum": stateNames(TaskItemState.creatable),
            ]),
        ]),
        "required": .array([.string("title")]),
    ]),
    annotations: .init(destructiveHint: false, idempotentHint: false, openWorldHint: false)
)

let updateTaskTool = Tool(
    name: "update_task",
    description:
        "Update an existing task's properties. Only provided fields are changed. Returns the updated task summary.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "id": .object([
                "type": .string("string"),
                "description": .string(
                    "The task ID — full UUID, short ID (e.g. TDG-A1B2C3D4), or bare 8-char hex (required)"),
            ]),
            "title": .object([
                "type": .string("string"),
                "description": .string("New title"),
            ]),
            "details": .object([
                "type": .string("string"),
                "description": .string("New description/details"),
            ]),
            "url": .object([
                "type": .string("string"),
                "description": .string("New URL"),
            ]),
            "due_date": .object([
                "type": .string("string"),
                "description": .string("New due date in YYYY-MM-DD format, or empty string to clear"),
            ]),
            "estimated_minutes": .object([
                "type": .string("integer"),
                "description": .string("Estimated effort in minutes"),
                "minimum": .int(ToolLimits.estimatedMinutes.lowerBound),
                "maximum": .int(ToolLimits.estimatedMinutes.upperBound),
            ]),
            "state": .object([
                "type": .string("string"),
                "description": .string(
                    "New state. 'priority' is today's focus (at most 3 tasks are recommended), 'closed' is done, 'dead' is no longer needed."
                ),
                "enum": stateNames(TaskItemState.allCases),
            ]),
        ]),
        "required": .array([.string("id")]),
    ]),
    annotations: .init(destructiveHint: true, idempotentHint: true, openWorldHint: false)
)

let manageTagsTool = Tool(
    name: "manage_tags",
    description:
        "Add, remove, or replace tags on a task. 'add' appends tags, 'remove' removes specific tags, 'set' replaces all tags. Returns the updated task summary.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "id": .object([
                "type": .string("string"),
                "description": .string(
                    "The task ID — full UUID, short ID (e.g. TDG-A1B2C3D4), or bare 8-char hex (required)"),
            ]),
            "action": .object([
                "type": .string("string"),
                "description": .string("Tag action: add, remove, or set"),
                "enum": .array(TagAction.names.map(Value.string)),
            ]),
            "tags": .object([
                "type": .string("array"),
                "items": .object(["type": .string("string")]),
                "description": .string("Tags to add, remove, or set"),
            ]),
        ]),
        "required": .array([.string("id"), .string("action"), .string("tags")]),
    ]),
    annotations: .init(destructiveHint: true, idempotentHint: true, openWorldHint: false)
)

let addCommentTool = Tool(
    name: "add_comment",
    description:
        "Add a comment to a task's history. This counts as activity on the task, so it expires later. Returns the updated task summary.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "id": .object([
                "type": .string("string"),
                "description": .string(
                    "The task ID — full UUID, short ID (e.g. TDG-A1B2C3D4), or bare 8-char hex (required)"),
            ]),
            "text": .object([
                "type": .string("string"),
                "description": .string("The comment (required)"),
            ]),
        ]),
        "required": .array([.string("id"), .string("text")]),
    ]),
    annotations: .init(destructiveHint: false, idempotentHint: false, openWorldHint: false)
)

let deleteTaskTool = Tool(
    name: "delete_task",
    description:
        "Permanently delete a task with its comments and attachments. This can't be undone. Only closed or dead tasks can be deleted; to keep a task that is done or no longer needed, change its state with update_task instead. Returns the summary of the deleted task.",
    inputSchema: .object([
        "type": .string("object"),
        "properties": .object([
            "id": .object([
                "type": .string("string"),
                "description": .string(
                    "The task ID — full UUID, short ID (e.g. TDG-A1B2C3D4), or bare 8-char hex (required)"),
            ])
        ]),
        "required": .array([.string("id")]),
    ]),
    annotations: .init(destructiveHint: true, idempotentHint: false, openWorldHint: false)
)

private func stateNames(_ states: [TaskItemState]) -> Value {
    .array(states.map { .string($0.apiName) })
}
