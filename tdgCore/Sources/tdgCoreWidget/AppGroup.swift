import Foundation

public enum AppGroup {
    public static let identifier = "group.com.vithanco.three-daily-goals"

    /// The folder shared by the app, its extensions and the MCP server.
    public static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}
