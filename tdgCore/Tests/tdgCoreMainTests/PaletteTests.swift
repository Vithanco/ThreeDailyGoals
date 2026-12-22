import SwiftUI
import Testing

@testable import tdgCoreMain
@testable import tdgCoreWidget

@MainActor
@Suite
struct PaletteTests {

    @Test
    func onlyTodaysGoalsHaveAColour() {
        let others = TaskItemState.allCases.filter { $0 != .priority }
        #expect(Set(others.map(\.color)).count == 1)
        #expect(!others.map(\.color).contains(TaskItemState.priority.color))
    }

    #if os(macOS)
        private func height(ofTagBoxWith tags: [String]) -> CGFloat {
            let box = TagFilterView(tags: tags, selectedTags: .constant([]))
            return NSHostingController(rootView: box).sizeThatFits(in: CGSize(width: 400, height: 600)).height
        }

        @Test
        func tagBoxIsOnlyAsTallAsItsTags() {
            #expect(height(ofTagBoxWith: ["home", "work"]) < 50)
        }

        @Test
        func tagBoxStopsGrowingAtItsLimit() {
            #expect(height(ofTagBoxWith: (1...80).map { "some-tag-\($0)" }) == 100)
        }
    #endif
}
