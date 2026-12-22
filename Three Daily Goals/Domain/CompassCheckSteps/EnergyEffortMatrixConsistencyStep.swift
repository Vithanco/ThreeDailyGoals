//
//  EnergyEffortMatrixConsistencyStep.swift
//  Three Daily Goals
//
//  Created by Claude Code on 2025-12-02.
//

import Foundation
import SwiftUI
import tdgCoreMain

@MainActor
public struct EnergyEffortMatrixConsistencyStep: @MainActor CompassCheckStep {
    public let id: String = "EnergyEffortMatrixConsistency"
    public let name: String = "Fix energy tags"
    public let description: String = "A task can't need both high and low energy"

    /// This is a silent step - it executes automatically without user interaction
    public var isSilent: Bool {
        return true
    }

    @ViewBuilder
    public func view(compassCheckManager: CompassCheckManager) -> AnyView {
        // Silent steps don't need a view, but we provide a minimal one for protocol compliance
        AnyView(
            Text("Checking Energy-Effort Matrix tag consistency...")
                .foregroundColor(.secondary)
        )
    }

    public func act(dataManager: DataManager, timeProvider: TimeProvider, preferences: CloudPreferences) {
        for task in dataManager.allTasks where task.isActive {
            let tags = Set(task.tags)
            let conflicting = EnergyEffortQuadrant.opposites.filter { tags.isSuperset(of: $0) }.flatMap { $0 }
            if !conflicting.isEmpty {
                task.tags.removeAll { conflicting.contains($0) }
            }
        }
    }

    public func isApplicable(dataManager: DataManager, timeProvider: TimeProvider) -> Bool {
        // This step is always applicable - it can always check for tag conflicts
        return true
    }
}
