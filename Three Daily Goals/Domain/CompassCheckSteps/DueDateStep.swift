//
//  DueDateStep.swift
//  Three Daily Goals
//
//  Created by AI Assistant on 2025-01-27.
//

import Foundation
import SwiftUI
import tdgCoreMain

public struct DueDateStep: @MainActor CompassCheckStep {
    public let id: String = "dueDate"
    public let name: String = "Due Date Check"
    public let description: String = "Makes tasks that are due soon today's goals, unless they can wait."
    public let isSilent: Bool = false

    @ViewBuilder
    public func view(compassCheckManager: CompassCheckManager) -> AnyView {
        AnyView(CompassCheckDueDate())
    }

    public func act(dataManager: DataManager, timeProvider: TimeProvider, preferences: CloudPreferences) {
        act(dataManager: dataManager, timeProvider: timeProvider, except: [])
    }

    func act(dataManager: DataManager, timeProvider: TimeProvider, except tasksThatCanWait: Set<UUID>) {
        for task in dataManager.tasksDueSoon(timeProvider: timeProvider) {
            if !tasksThatCanWait.contains(task.uuid) {
                dataManager.move(task: task, to: .priority)
            } else if task.state == .priority {
                dataManager.move(task: task, to: .open)
            }
        }
    }

    public func isApplicable(dataManager: DataManager, timeProvider: TimeProvider) -> Bool {
        return !dataManager.tasksDueSoon(timeProvider: timeProvider).isEmpty
    }
}
