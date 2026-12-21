#if os(macOS)
    import Foundation
    import Testing

    @testable import Three_Daily_Goals

    struct TestMCPClientSetup {
        private let setup = MCPClientSetup(
            serverPath: "/Applications/Three Daily Goals.app/Contents/MacOS/tdg-mcp-server")

        @Test func appContainsTheServer() throws {
            let path = try #require(MCPClientSetup()).serverPath
            #expect(FileManager.default.isExecutableFile(atPath: path))
        }

        @Test func commandQuotesThePath() {
            #expect(
                setup.claudeCodeCommand
                    == "claude mcp add --scope user three-daily-goals -- '/Applications/Three Daily Goals.app/Contents/MacOS/tdg-mcp-server'"
            )
        }

        @Test func commandEscapesQuotesInThePath() {
            let setup = MCPClientSetup(serverPath: "/Users/me/Klaus's Apps/server")
            #expect(setup.claudeCodeCommand.hasSuffix(#"'/Users/me/Klaus'\''s Apps/server'"#))
        }

        @Test func configurationNamesTheServer() throws {
            let json = try #require(
                try JSONSerialization.jsonObject(with: Data(setup.configuration.utf8))
                    as? [String: [String: [String: String]]])
            #expect(json == ["mcpServers": ["three-daily-goals": ["command": setup.serverPath]]])
            #expect(setup.configuration.contains(setup.serverPath))
        }
    }
#endif
