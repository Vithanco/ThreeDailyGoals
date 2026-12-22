//
//  TaskFilter.swift
//  Three Daily Goals
//

import Foundation
import tdgCoreWidget

public struct TaskFilter: Equatable, Sendable {
    public var tags: [String]
    public var quadrants: Set<EnergyEffortQuadrant>

    public init(tags: [String] = [], quadrants: Set<EnergyEffortQuadrant> = []) {
        self.tags = tags
        self.quadrants = quadrants
    }

    public func matchesTags(of task: TaskItem) -> Bool {
        tags.isEmpty || task.tags.contains(where: tags.contains)
    }

    public func matches(_ task: TaskItem) -> Bool {
        guard matchesTags(of: task) else { return false }
        guard !quadrants.isEmpty else { return true }
        guard let quadrant = EnergyEffortQuadrant.from(task: task) else { return false }
        return quadrants.contains(quadrant)
    }

    public mutating func toggle(_ quadrant: EnergyEffortQuadrant) {
        quadrants.formSymmetricDifference([quadrant])
    }

    public static func selectableTags(in tasks: [TaskItem]) -> [String] {
        Set(tasks.flatMap(\.tags)).subtracting(EnergyEffortQuadrant.allTags).sorted()
    }
}

extension TaskItem {
    /// New tasks are left alone for a while, as many are done before sorting them pays off.
    public func isReadyForEnergyEffortSorting(now: Date) -> Bool {
        guard isActive, !hasCompleteEnergyEffortTags else { return false }
        let cutoff =
            Calendar.current.date(byAdding: .hour, value: -hoursBeforeReadyForClassification, to: now) ?? now
        return created < cutoff
    }
}
