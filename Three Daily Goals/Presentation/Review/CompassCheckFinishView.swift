//
//  CompassCheckFinishView.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct CompassCheckFinishView: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager
    @State private var hasArrived = false

    var body: some View {
        let segments = compassCheckManager.progress.segments
        let goals = compassCheckManager.priorityTasks

        VStack(spacing: 20) {
            CompassCheckHero(
                segments: segments, completed: hasArrived ? segments : segments - 1,
                title: "You know where you're heading", hint: "See you tomorrow.")
            CompassCheckList(isGoals: true) {
                if goals.isEmpty {
                    Text("No goals. A day off is fine too.")
                        .compassCheckRow()
                }
                ForEach(goals) { task in
                    CompassCheckGoalRow(task: task) {}
                }
            }
            if compassCheckManager.movedToGraveyard > 0 {
                Label(
                    "^[\(compassCheckManager.movedToGraveyard) untouched task](inflect: true) went to the Graveyard",
                    systemImage: imgGraveyard
                )
                .foregroundStyle(Color.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
            }
        }
        .frame(maxWidth: 480)
        .onAppear { hasArrived = true }
    }
}
