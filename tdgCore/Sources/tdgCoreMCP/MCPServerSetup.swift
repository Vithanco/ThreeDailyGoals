import Foundation
import MCP
import SwiftData
import os
import tdgCoreMain
import tdgCoreWidget

private let logger = Logger(
    subsystem: Bundle.safeSubsystem,
    category: "MCPServer"
)

@MainActor
public final class TDGMCPServer {
    private let server: Server
    private let router: MCPToolRouter

    /// `sharedFolder` is where the app leaves its preferences; nil keeps the server independent of the app.
    public init(container: ModelContainer, sharedFolder: URL?, timeProvider: TimeProvider = RealTimeProvider()) {
        self.server = Server(
            name: "Three Daily Goals",
            version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown",
            capabilities: .init(tools: .init(listChanged: false))
        )
        self.router = MCPToolRouter(
            container: container,
            timeProvider: timeProvider,
            loadPreferences: {
                sharedFolder.flatMap { PreferencesFile(folder: $0).read() }
                    .map { CloudPreferences(store: $0, timeProvider: timeProvider) }
            },
            onPriorityChange: { sharedFolder.map(PriorityChangeSignal.init)?.send() })
    }

    public func start() async throws {
        let router = self.router

        await server
            .withMethodHandler(ListTools.self) { _ in
                ListTools.Result(tools: allTools)
            }
            .withMethodHandler(CallTool.self) { params in
                try await router.handle(name: params.name, arguments: params.arguments)
            }

        let transport = StdioTransport()
        try await server.start(transport: transport)

        logger.info("Three Daily Goals MCP server started")

        await server.waitUntilCompleted()
    }
}
