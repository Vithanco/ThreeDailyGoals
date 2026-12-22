//
//  CompassCheckNextPriorities.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckNextPriorities: View {
    @Environment(DataManager.self) private var dataManager
    @State private var isAddingTask = false
    @State private var isWide = false

    nonisolated private static let twoColumnWidth: CGFloat = 620

    public var body: some View {
        CompassCheckStepLayout(
            title: "What matters next?", hint: "Three goals are plenty. Everything else can flow by.",
            maxWidth: isWide ? 860 : 520
        ) {
            let goals = GoalSlots(goals: dataManager.list(which: .priority))
            let openTasks = OpenTasks(tasks: dataManager.list(which: .open), isAddingTask: $isAddingTask)
            if isWide {
                HStack(alignment: .top, spacing: 32) {
                    openTasks
                    goals.frame(width: 300)
                }
            } else {
                goals
                openTasks
            }

        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width >= Self.twoColumnWidth
        } action: { isWide = $0 }
        .quickAddTask(isPresented: $isAddingTask)
    }
}

private struct SectionTitle<Detail: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let detail: () -> Detail

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            detail()
        }
        .frame(maxWidth: .infinity, minHeight: ColumnRow.minHeight, alignment: .leading)
    }
}

private struct GoalSlots: View {
    let goals: [TaskItem]
    @Environment(DataManager.self) private var dataManager

    private static let recommendedGoals = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(title: "Today's Goals") {
                Text("\(goals.count) of \(Self.recommendedGoals)")
                    .foregroundStyle(Color.secondary)
            }
            CompassCheckList(isGoals: true) {
                ForEach(goals) { task in
                    CompassCheckGoalRow(task: task) {
                        CompassCheckIconButton(title: "Take \(task.title) off Today's Goals", icon: imgRemove) {
                            withAnimation { dataManager.move(task: task, to: .open) }
                        }
                    }
                    .taskShortcuts(for: task)
                    .draggable(task.id)
                }
                ForEach(0..<max(0, Self.recommendedGoals - goals.count), id: \.self) { _ in
                    HStack(spacing: ColumnRow.spacing) {
                        Circle()
                            .strokeBorder(Color.neutralIcon, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                            .frame(width: 18, height: 18)
                            .frame(width: ColumnRow.iconWidth)
                            .accessibilityHidden(true)
                        Text("Pick a goal")
                            .foregroundStyle(Color.secondary)
                    }
                    .compassCheckRow()
                }
            }
            .taskDropDestination(state: .priority)
        }
    }
}

private struct OpenTasks: View {
    let tasks: [TaskItem]
    @Binding var isAddingTask: Bool
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(title: "Open") {
                Spacer()
                Button("New Task", systemImage: imgAdd) { isAddingTask = true }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.secondary)
                    .frame(minHeight: ColumnRow.minHeight)
                    .keyboardShortcut("n", modifiers: [.command, .shift])
                    .help("Add a new task to the open tasks")
            }
            if tasks.isEmpty {
                Text("Nothing else is open.")
                    .foregroundStyle(Color.secondary)
                    .compassCheckRow()
            }
            ForEach(TaskItemState.open.subHeaders) { header in
                let group = header.filter(items: tasks, timeProvider: timeProviderWrapper.timeProvider)
                if !group.isEmpty {
                    ListHeaderText(header: header)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                    CompassCheckList {
                        ForEach(group) { OpenTaskRow(task: $0) }
                    }
                }
            }
        }
        .contentShape(.rect)
        .taskDropDestination(state: .open)
    }
}

private struct OpenTaskRow: View {
    let task: TaskItem
    @Environment(DataManager.self) private var dataManager

    var body: some View {
        let quadrant = EnergyEffortQuadrant.from(task: task)

        HStack(spacing: ColumnRow.spacing) {
            EnergyEffortGrid(quadrant: quadrant)
                .opacity(quadrant == nil ? 0.5 : 1)
                .accessibilityHidden(true)
            Text(task.title)
                .padding(.vertical, 4)
            Spacer(minLength: 8)
            CompassCheckDueText(task: task)
            CompassCheckGoalButton(task: task, isGoal: false) {
                withAnimation { dataManager.move(task: task, to: .priority) }
            }
        }
        .compassCheckRow()
        .taskShortcuts(for: task)
        .draggable(task.id)
    }
}

private struct QuickAddTask: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(DataManager.self) private var dataManager
    @State private var title = ""

    func body(content: Content) -> some View {
        content.alert("New Task", isPresented: $isPresented) {
            TextField("Title", text: $title)
            Button("Cancel", role: .cancel) { title = "" }
            Button("Add") {
                let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    dataManager.addItem(title: trimmed)
                }
                title = ""
            }
        }
    }
}

extension View {
    fileprivate func quickAddTask(isPresented: Binding<Bool>) -> some View {
        modifier(QuickAddTask(isPresented: isPresented))
    }
}
