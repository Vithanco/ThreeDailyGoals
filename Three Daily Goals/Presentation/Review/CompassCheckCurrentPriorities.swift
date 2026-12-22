//
//  CompassCheckCurrentPriorities.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckCurrentPriorities: View {
    @Environment(DataManager.self) private var dataManager
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    /// Before noon the goals are still those of the day before
    private var question: LocalizedStringKey {
        let timeProvider = timeProviderWrapper.timeProvider
        return timeProvider.hour(of: timeProvider.now) < 12 ? "How did yesterday go?" : "How did today go?"
    }

    public var body: some View {
        CompassCheckStepLayout(
            title: question, hint: "Check off what you finished. The rest goes back to Open, no guilt."
        ) {
            CompassCheckReviewList(tasks: dataManager.list(which: .priority), isGoals: true) { _ in
            } trailing: { task in
                CompassCheckDueText(task: task)
            }
        }
    }
}
