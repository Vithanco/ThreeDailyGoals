import Foundation
import Testing

@testable import tdgCoreMain

@Suite
@MainActor
struct OrderTests {
    @Test func commentsSortNewestFirst() {
        let task = TaskItem(title: "Task")
        task.addComment(text: "older")
        task.addComment(text: "newer")
        for comment in task.comments ?? [] {
            comment.created = Date(timeIntervalSince1970: comment.text == "newer" ? 2 : 1)
        }

        #expect((task.comments ?? []).sorted().map(\.text) == ["newer", "older"])
    }

    @Test func quadrantsAreListedAsInTheMatrix() {
        #expect(
            EnergyEffortQuadrant.allCases == [
                .highEnergyBigTask, .lowEnergyBigTask,
                .highEnergySmallTask, .lowEnergySmallTask,
            ])
    }
}
