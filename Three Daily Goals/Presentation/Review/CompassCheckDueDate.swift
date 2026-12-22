//
//  CompassCheckDueDate.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckDueDate: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager

    public var body: some View {
        CompassCheckStepLayout(
            title: "These are due soon", hint: "They become today's goals. Tap the star if one can wait."
        ) {
            CompassCheckReviewList(tasks: compassCheckManager.dueDateSoon) { _ in
            } trailing: { task in
                CompassCheckDueText(task: task)
                CompassCheckGoalButton(task: task, isGoal: compassCheckManager.becomesGoal(task)) {
                    compassCheckManager.toggleBecomesGoal(task)
                }
            }
        }
    }
}
