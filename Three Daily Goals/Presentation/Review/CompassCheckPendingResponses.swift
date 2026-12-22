//
//  CompassCheckPendingResponses.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckPendingResponses: View {
    @Environment(DataManager.self) private var dataManager
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    private func lastUpdated(_ task: TaskItem) -> LocalizedStringKey {
        let timeProvider = timeProviderWrapper.timeProvider
        guard task.changed < timeProvider.getDate(hoursPrior: 1) else { return "Last updated just now" }
        return "Last updated \(timeProvider.timeRemaining(for: task.changed))"
    }

    public var body: some View {
        CompassCheckStepLayout(
            title: "Still waiting?", hint: "Close what got an answer. Reopen what needs you again."
        ) {
            CompassCheckReviewList(tasks: dataManager.list(which: .pendingResponse)) { task in
                if task.state == .pendingResponse {
                    Text(lastUpdated(task))
                } else {
                    Text("Back in Open")
                }
            } trailing: { task in
                let isWaiting = task.state == .pendingResponse
                Button(isWaiting ? "Reopen" : "Undo") {
                    withAnimation {
                        dataManager.move(task: task, to: isWaiting ? .open : .pendingResponse)
                    }
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .frame(minHeight: ColumnRow.minHeight)
                .accessibilityLabel(isWaiting ? "Reopen \(task.title)" : "Undo reopening \(task.title)")
            }
        }
    }
}
