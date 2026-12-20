import Foundation
import tdgCoreMain
import tdgCoreWidget

func formatTimestamp(_ date: Date) -> String {
    date.ISO8601Format(.iso8601)
}

@MainActor
struct TaskSerializer {
    let shortIdPrefix: String
    let dueDateFormat: DueDateFormat

    func summary(_ task: TaskItem) -> [String: Any] {
        var dict: [String: Any] = [
            "id": task.uuid.uuidString,
            "short_id": ShortIdHelper.shortId(from: task.uuid, prefix: shortIdPrefix),
            "title": task.title,
            "state": task.state.apiName,
            "tags": task.tags,
            "created": formatTimestamp(task.created),
            "changed": formatTimestamp(task.changed),
        ]
        dict["due_date"] = task.dueDate.map(dueDateFormat.string)
        return dict
    }

    func detail(_ task: TaskItem) -> [String: Any] {
        var dict = summary(task)
        dict["details"] = task.details
        dict["url"] = task.url.isEmpty ? nil : task.url
        dict["estimated_minutes"] = task.estimatedMinutes
        dict["closed"] = task.closed.map(formatTimestamp)
        dict["event_id"] = task.eventId
        dict["comments"] = task.comments?.sorted { $0.created < $1.created }.map(comment)
        if let attachments = task.attachments, !attachments.isEmpty {
            dict["attachments"] = attachments.map(attachment)
        }
        return dict
    }

    private func comment(_ comment: Comment) -> [String: Any] {
        var dict: [String: Any] = [
            "text": comment.text,
            "created": formatTimestamp(comment.created),
        ]
        dict["icon"] = comment.icon
        dict["state"] = comment.state?.apiName
        return dict
    }

    private func attachment(_ attachment: Attachment) -> [String: Any] {
        var dict: [String: Any] = [
            "filename": attachment.filename,
            "byte_size": attachment.byteSize,
            "created_at": formatTimestamp(attachment.createdAt),
            "is_purged": attachment.isPurged,
        ]
        dict["caption"] = attachment.caption
        return dict
    }
}
