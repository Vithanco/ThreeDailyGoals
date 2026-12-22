//
//  EnergyEffortMatrixStep.swift
//  Three Daily Goals
//
//  Created by Claude Code on 2025-12-02.
//

import Foundation
import SwiftUI
import tdgCoreMain
import tdgCoreWidget

@MainActor
public struct EnergyEffortMatrixStep: @MainActor CompassCheckStep {
    public let id: String = "EnergyEffortMatrix"
    public let name: String = "What does it take?"
    public let description: String = "Sort new tasks by energy and size"

    public var isSilent: Bool {
        return false
    }

    @ViewBuilder
    public func view(compassCheckManager: CompassCheckManager) -> AnyView {
        AnyView(CompassCheckEnergyEffortMatrix())
    }

    public func act(dataManager: DataManager, timeProvider: TimeProvider, preferences: CloudPreferences) {
        // No automatic actions - categorization happens in the view
    }

    public func isApplicable(dataManager: DataManager, timeProvider: TimeProvider) -> Bool {
        // Only show if there are active tasks without complete Energy-Effort tags that are old enough
        let now = timeProvider.now
        return dataManager.allTasks.contains { $0.isReadyForEnergyEffortSorting(now: now) }
    }
}
