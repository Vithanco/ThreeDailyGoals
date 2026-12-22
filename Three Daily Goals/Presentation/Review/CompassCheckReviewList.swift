//
//  CompassCheckReviewList.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

/// Closed tasks stay in place until the step ends, so that a slip can be undone.
struct CompassCheckReviewList<Subtitle: View, Trailing: View>: View {
    let tasks: [TaskItem]
    var isGoals = false
    @ViewBuilder let subtitle: (TaskItem) -> Subtitle
    @ViewBuilder let trailing: (TaskItem) -> Trailing
    @Environment(DataManager.self) private var dataManager
    @State private var entries: [Entry] = []

    /// Holds no `TaskItem`, as sync may delete it while the step is open.
    private struct Entry: Identifiable {
        let id: UUID
        let originalState: TaskItemState
    }

    var body: some View {
        let known = Dictionary(dataManager.allTasks.map { ($0.uuid, $0) }, uniquingKeysWith: { first, _ in first })

        CompassCheckList(isGoals: isGoals) {
            ForEach(entries) { entry in
                if let task = known[entry.id] {
                    HStack(spacing: ColumnRow.spacing) {
                        CompassCheckIconButton(
                            title: task.isActive ? "Close \(task.title)" : "Undo closing \(task.title)",
                            icon: task.isActive ? imgOpen : (task.isDead ? imgGraveyard : imgClosed),
                            color: task.state == .closed ? .closed : .neutralIcon
                        ) {
                            withAnimation {
                                dataManager.move(task: task, to: task.isActive ? .closed : entry.originalState)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .strikethrough(!task.isActive)
                                .foregroundStyle(task.isActive ? Color.primary : Color.secondary)
                            if task.isActive {
                                subtitle(task)
                                    .font(.caption)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        Spacer(minLength: 8)
                        if task.isActive {
                            trailing(task)
                        }
                    }
                    .compassCheckRow()
                    .taskShortcuts(for: task)
                }
            }
        }
        .onChange(of: tasks.map(\.uuid), initial: true) {
            let shown = Set(entries.map(\.id))
            entries += tasks.filter { !shown.contains($0.uuid) }.map { Entry(id: $0.uuid, originalState: $0.state) }
        }
    }
}
