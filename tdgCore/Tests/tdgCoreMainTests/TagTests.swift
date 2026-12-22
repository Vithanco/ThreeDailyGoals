import Testing

@testable import tdgCoreMain

@Suite
@MainActor
struct TagTests {
    private func task(_ tags: String...) -> TaskItem {
        let task = TaskItem(title: "Task")
        task.updateTags(tags, createComments: false)
        return task
    }

    @Test func aCommaSeparatesTags() {
        #expect(task("Home, sweet home", " Garden ").tags == ["home", "sweet home", "garden"])
    }

    @Test func addingTextWithACommaAddsEachTagOnce() {
        let task = task("garden")
        task.addTag("a, b,,garden,A")

        #expect(task.tags == ["garden", "a", "b"])
    }

    @Test(arguments: [",", "", "  "])
    func addingNothingChangesNothing(text: String) {
        let task = task("garden")
        task.addTag(text)

        #expect(task.tags == ["garden"])
    }

    @Test func removingATagIgnoresCaseAndSpaces() {
        let task = task("garden", "home")
        task.removeTag(" Garden ")

        #expect(task.tags == ["home"])
    }
}
