//
//  InformStep.swift
//  Three Daily Goals
//
//  Created by AI Assistant on 2025-01-27.
//

import Foundation
import SwiftUI
import tdgCoreMain

public struct InformStep: @MainActor CompassCheckStep {
    public let id: String = "inform"
    public let name: String = "Welcome"
    public let description: String = "What is waiting for you today"
    public let isSilent: Bool = false

    @ViewBuilder
    public func view(compassCheckManager: CompassCheckManager) -> AnyView {
        AnyView(CompassCheckInformView())
    }

    public func act(dataManager: DataManager, timeProvider: TimeProvider, preferences: CloudPreferences) {
        // No specific actions needed for inform step
    }

    public func isApplicable(dataManager: DataManager, timeProvider: TimeProvider) -> Bool {
        // Inform step is always applicable - it's the starting point
        return true
    }
}
