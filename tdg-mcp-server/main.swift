//
//  main.swift
//  tdg-mcp-server
//
//  Created by Klaus Kneupner on 19/03/2026.
//

import Foundation
import SwiftData
import tdgCoreMCP
import tdgCoreMain

@MainActor
func run() async throws {
    #if DEBUG
        if CommandLine.arguments.contains("enable-testing") {
            let container = try sharedModelContainer(inMemory: true, withCloud: false).get()
            let context = ModelContext(container)
            createDefaultTestData(timeProvider: RealTimeProvider()).forEach(context.insert)
            try context.save()
            try await TDGMCPServer(container: container, sharedFolder: nil).start()
            return
        }
    #endif

    switch sharedModelContainer(inMemory: false, withCloud: false) {
    case .success(let container):
        try await TDGMCPServer(container: container, sharedFolder: AppGroup.folder).start()
    case .failure(let error):
        fputs("Error: Failed to create model container: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

try await run()
