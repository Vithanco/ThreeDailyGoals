import Foundation
import Testing
import tdgCoreWidget

@testable import tdgCoreMain

@Suite
@MainActor
struct TaskFilterTests {
    private func task(_ tags: String...) -> TaskItem {
        let task = TaskItem(title: tags.joined(separator: " "))
        task.updateTags(tags, createComments: false)
        return task
    }

    @Test func emptyFilterMatchesEverything() {
        #expect(TaskFilter().matches(task()))
        #expect(TaskFilter().matches(task("work", "low-energy", "small-task")))
    }

    @Test func quadrantNeedsBothOfItsTags() {
        let easyWins = TaskFilter(quadrants: [.lowEnergySmallTask])

        #expect(easyWins.matches(task("low-energy", "small-task")))
        #expect(!easyWins.matches(task("low-energy", "big-task")))
        #expect(!easyWins.matches(task("high-energy", "small-task")))
        #expect(!easyWins.matches(task("low-energy")))
        #expect(!easyWins.matches(task()))
    }

    @Test func severalQuadrantsWidenTheFilter() {
        let lowEnergy = TaskFilter(quadrants: [.lowEnergySmallTask, .lowEnergyBigTask])

        #expect(lowEnergy.matches(task("low-energy", "small-task")))
        #expect(lowEnergy.matches(task("low-energy", "big-task")))
        #expect(!lowEnergy.matches(task("high-energy", "big-task")))
    }

    @Test func severalTagsWidenTheFilter() {
        let filter = TaskFilter(tags: ["work", "home"])

        #expect(filter.matches(task("work")))
        #expect(filter.matches(task("home")))
        #expect(!filter.matches(task("finance")))
    }

    @Test func quadrantsAndTagsNarrowEachOther() {
        let filter = TaskFilter(tags: ["home"], quadrants: [.lowEnergySmallTask])

        #expect(filter.matches(task("home", "low-energy", "small-task")))
        #expect(!filter.matches(task("work", "low-energy", "small-task")))
        #expect(!filter.matches(task("home", "high-energy", "small-task")))
    }

    @Test func matchesTagsIgnoresQuadrants() {
        let filter = TaskFilter(tags: ["home"], quadrants: [.lowEnergySmallTask])

        #expect(filter.matchesTags(of: task("home")))
        #expect(!filter.matchesTags(of: task("work", "low-energy", "small-task")))
    }

    @Test func toggleSelectsAndDeselects() {
        var filter = TaskFilter()
        filter.toggle(.highEnergyBigTask)
        #expect(filter.quadrants == [.highEnergyBigTask])
        filter.toggle(.highEnergyBigTask)
        #expect(filter.quadrants.isEmpty)
    }

    @Test func selectableTagsLeaveOutTheEnergyTags() {
        let tasks = [task("work", "high-energy", "big-task"), task("home", "work", "low-energy", "small-task")]

        #expect(TaskFilter.selectableTags(in: tasks) == ["home", "work"])
    }

    @Test func onlyActiveUnsortedOlderTasksAreReadyForSorting() {
        let now = Date.now
        func created(_ hoursAgo: Int, state: TaskItemState = .open, _ tags: String...) -> TaskItem {
            let task = TaskItem(title: "Task")
            task.updateTags(tags, createComments: false)
            task.state = state
            task.created = now.addingTimeInterval(-Double(hoursAgo) * Seconds.oneHour)
            return task
        }
        let old = hoursBeforeReadyForClassification + 1

        #expect(created(old).isReadyForEnergyEffortSorting(now: now))
        #expect(created(old, "low-energy").isReadyForEnergyEffortSorting(now: now))
        #expect(!created(old, "low-energy", "small-task").isReadyForEnergyEffortSorting(now: now))
        #expect(!created(1).isReadyForEnergyEffortSorting(now: now))
        #expect(!created(old, state: .closed).isReadyForEnergyEffortSorting(now: now))
    }
}
