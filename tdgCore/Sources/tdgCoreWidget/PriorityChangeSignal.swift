import Foundation
import notify

/// Tells the app that the MCP server changed a priority. The widget reads priorities from iCloud,
/// where only the app can write them.
public struct PriorityChangeSignal: Sendable {
    private static let notification = "com.vithanco.three-daily-goals.priorities-changed"

    private let marker: URL

    public init(folder: URL) {
        marker = folder.appending(path: "priorities-changed")
    }

    public func send() {
        FileManager.default.createFile(atPath: marker.path, contents: nil)
        notify_post(Self.notification)
    }

    /// True once after a signal, even when it was sent while the app wasn't running.
    public func receive() -> Bool {
        (try? FileManager.default.removeItem(at: marker)) != nil
    }

    /// Calls the handler for signals sent from now on, for as long as the app runs.
    public static func observe(_ handler: @escaping @MainActor @Sendable () -> Void) {
        var token: Int32 = 0
        notify_register_dispatch(notification, &token, .main) { _ in
            MainActor.assumeIsolated(handler)
        }
    }
}
