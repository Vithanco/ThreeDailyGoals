//
//  TestSettings.swift
//  Three Daily GoalsTests
//

import Foundation
import Testing

@testable import Three_Daily_Goals
@testable import tdgCoreMain
@testable import tdgCoreWidget

@Suite
@MainActor
struct TestSettings {

    private func makeApp() -> AppComponents {
        setupApp(
            isTesting: true,
            loaderForTests: { timeProvider in
                var tasks: [TaskItem] = []
                tasks.add(title: "Goal", changedDate: timeProvider.now, state: .priority, tags: ["garden", "work"])
                tasks.add(title: "Open", changedDate: timeProvider.now, state: .open, tags: ["garden", "home"])
                tasks.add(title: "Waiting", changedDate: timeProvider.now, state: .pendingResponse, tags: ["home"])
                tasks.add(title: "Closed", changedDate: timeProvider.now, state: .closed, tags: ["garden"])
                tasks.add(title: "Old", changedDate: timeProvider.now, state: .dead, tags: ["garden"])
                return tasks
            })
    }

    private func usage(_ tag: String, in app: AppComponents) -> TagUsage? {
        app.dataManager.allTasks.tagUsage.first { $0.name == tag }
    }

    private func change(in app: AppComponents, from tag: String, to input: String) -> TagChange? {
        usage(tag, in: app)?.change(to: input, existingNames: app.dataManager.allTags)
    }

    private func tags(of title: String, in app: AppComponents) -> [String]? {
        app.dataManager.allTasks.first { $0.title == title }?.tags
    }

    @Test
    func tagUsageCountsActiveAndFinishedTasks() {
        let app = makeApp()

        #expect(usage("garden", in: app) == TagUsage(name: "garden", active: 2, finished: 2))
        #expect(usage("home", in: app) == TagUsage(name: "home", active: 2, finished: 0))
    }

    @Test
    func tagUsageListsUnusedBuiltInTags() {
        let app = makeApp()

        #expect(usage("private", in: app) == TagUsage(name: "private", active: 0, finished: 0))
        #expect(usage("private", in: app)?.isBuiltIn == true)
        #expect(usage("garden", in: app)?.isBuiltIn == false)
    }

    @Test
    func tagUsageIsSortedByName() {
        let names = makeApp().dataManager.allTasks.tagUsage.map(\.name)

        #expect(names.count == standardTags.count + 2)
        #expect(names == names.sorted())
    }

    @Test
    func aNewNameRenamesTheTag() {
        let app = makeApp()
        #expect(change(in: app, from: "garden", to: " Outside ") == TagChange(name: "outside", isMerge: false))

        app.dataManager.exchangeTag(from: "garden", to: "outside")

        #expect(usage("garden", in: app) == nil)
        #expect(usage("outside", in: app) == TagUsage(name: "outside", active: 2, finished: 2))
    }

    @Test
    func anExistingNameMergesBothTags() {
        let app = makeApp()
        #expect(change(in: app, from: "garden", to: "Home") == TagChange(name: "home", isMerge: true))

        app.dataManager.exchangeTag(from: "garden", to: "home")

        #expect(tags(of: "Open", in: app) == ["home"])
        #expect(usage("home", in: app) == TagUsage(name: "home", active: 3, finished: 2))
    }

    @Test
    func aTagCanMergeIntoAnUnusedBuiltInTag() {
        let change = change(in: makeApp(), from: "garden", to: "private")

        #expect(change == TagChange(name: "private", isMerge: true))
    }

    @Test(arguments: ["", "  ", "garden", "GARDEN ", "home, sweet home"])
    func someNamesCannotBeUsed(name: String) {
        #expect(change(in: makeApp(), from: "garden", to: name) == nil)
    }

    @Test(arguments: standardTags)
    func builtInTagsKeepTheirName(tag: String) {
        #expect(change(in: makeApp(), from: tag, to: "something") == nil)
    }

    @Test
    func everyStepCanBeSwitchedInExactlyOnePlace() {
        let manager = makeApp().compassCheckManager
        let all = CompassCheckManager.DEFAULT_STEPS.map(\.id)
        let shown = manager.stepsWithScreen.map(\.id) + manager.automaticSteps.map(\.id) + [MoveToGraveyardStep().id]

        #expect(shown.count == all.count)
        #expect(Set(shown) == Set(all))
        #expect(manager.automaticSteps.map(\.id) == ["EnergyEffortMatrixConsistency", "movePrioritiesToOpen"])
    }
}
