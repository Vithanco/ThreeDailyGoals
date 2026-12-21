#if os(macOS)
    import Foundation

    /// What people need to connect an AI client to the MCP server inside the app.
    struct MCPClientSetup {
        private static let name = "three-daily-goals"

        let serverPath: String

        var claudeCodeCommand: String {
            let quotedPath = "'" + serverPath.replacing("'", with: #"'\''"#) + "'"
            return "claude mcp add --scope user \(Self.name) -- \(quotedPath)"
        }

        var configuration: String {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
            let data = try? encoder.encode(["mcpServers": [Self.name: ["command": serverPath]]])
            return data.map { String(decoding: $0, as: UTF8.self) } ?? ""
        }
    }

    extension MCPClientSetup {
        init?(bundle: Bundle = .main) {
            guard let url = bundle.url(forAuxiliaryExecutable: "tdg-mcp-server") else { return nil }
            self.init(serverPath: url.path(percentEncoded: false))
        }
    }
#endif
