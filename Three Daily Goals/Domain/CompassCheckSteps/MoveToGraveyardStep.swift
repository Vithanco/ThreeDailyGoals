//
//  MoveToGraveyardStep.swift
//  Three Daily Goals
//
//  Created by AI Assistant on 2025-01-27.
//

import Foundation
import SwiftUI
import tdgCoreMain

@MainActor
public struct MoveToGraveyardStep: @MainActor CompassCheckStep {
    public let id: String = "moveToGraveyard"
    public let name: String = "Let old tasks go"
    public let description: String = "Tasks you haven't touched move to the Graveyard"

    /// This is a silent step - it executes automatically without user interaction
    public var isSilent: Bool {
        return true
    }

    @ViewBuilder
    public func view(compassCheckManager: CompassCheckManager) -> AnyView {
        // Silent steps don't need a view, but we provide a minimal one for protocol compliance
        AnyView(
            Text("Moving unused tasks to graveyard...")
                .foregroundStyle(.secondary)
        )
    }

    public func act(dataManager: DataManager, timeProvider: TimeProvider, preferences: CloudPreferences) {
        _ = buryOldTasks(dataManager: dataManager, preferences: preferences)
    }

    func buryOldTasks(dataManager: DataManager, preferences: CloudPreferences) -> Int {
        dataManager.killOldTasks(expireAfter: preferences.expiryAfter, preferences: preferences)
    }

    public func isApplicable(dataManager: DataManager, timeProvider: TimeProvider) -> Bool {
        // This step is always applicable - it can always check for old tasks
        return true
    }
}
