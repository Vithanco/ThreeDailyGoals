//
//  CompassCheckEnergyEffortMatrix.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckEnergyEffortMatrix: View {
    @Environment(DataManager.self) private var dataManager
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper
    @State private var sorted: [UUID: EnergyEffortQuadrant] = [:]
    @State private var skipped: Set<UUID> = []

    private var remainingTasks: [TaskItem] {
        let now = timeProviderWrapper.timeProvider.now
        return dataManager.allTasks
            .filter {
                sorted[$0.uuid] == nil && !skipped.contains($0.uuid) && $0.isReadyForEnergyEffortSorting(now: now)
            }
    }

    public var body: some View {
        let remaining = remainingTasks
        let next = remaining.min { $0.created != $1.created ? $0.created < $1.created : $0.id < $1.id }
        let handled = sorted.count + skipped.count

        CompassCheckStepLayout(
            title: "What does it take?", hint: "Sort each task by energy and size, so you can pick what fits your day."
        ) {
            if let task = next {
                TaskToSort(task: task, position: handled + 1, total: handled + remaining.count) {
                    withAnimation { _ = skipped.insert(task.uuid) }
                }
            } else {
                AllSorted(skipped: skipped.count)
            }
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    tile(.highEnergyBigTask, shortcut: "1", next: next)
                    tile(.lowEnergyBigTask, shortcut: "2", next: next)
                }
                GridRow {
                    tile(.highEnergySmallTask, shortcut: "3", next: next)
                    tile(.lowEnergySmallTask, shortcut: "4", next: next)
                }
            }
        }
    }

    private func tile(_ quadrant: EnergyEffortQuadrant, shortcut: KeyEquivalent, next: TaskItem?) -> some View {
        QuadrantTile(quadrant: quadrant, taskCount: sorted.values.count { $0 == quadrant }) {
            if let next { sort(next, into: quadrant) }
        }
        .keyboardShortcut(shortcut, modifiers: [])
        .disabled(next == nil)
        .dropDestination(for: String.self) { items, _ in
            for task in items.compactMap({ dataManager.findTask(withUuidString: $0) }) {
                sort(task, into: quadrant)
            }
            return true
        }
    }

    private func sort(_ task: TaskItem, into quadrant: EnergyEffortQuadrant) {
        withAnimation { sorted[task.uuid] = quadrant }
        task.applyEnergyEffortQuadrant(quadrant)
        dataManager.save()
    }
}

private struct SortingCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .background(Color.cardFill, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.cardBorder, lineWidth: 1))
    }
}

private struct TaskToSort: View {
    let task: TaskItem
    let position: Int
    let total: Int
    let onSkip: () -> Void

    var body: some View {
        SortingCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.title3.weight(.semibold))
                    Text("\(position) of \(total)")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Color.secondary)
                }
                Spacer(minLength: 8)
                Button(action: onSkip) {
                    Text("Skip")
                        .foregroundStyle(Color.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("s", modifiers: [])
                .help("Leave this task unsorted for now")
            }
        }
        .taskShortcuts(for: task)
        .draggable(task.id)
    }
}

private struct AllSorted: View {
    let skipped: Int

    var body: some View {
        SortingCard {
            VStack(alignment: .leading, spacing: 4) {
                Text("All done here")
                    .font(.title3.weight(.semibold))
                if skipped > 0 {
                    Text("^[\(skipped) skipped task](inflect: true) will come back next time")
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
            }
        }
    }
}

struct QuadrantTile: View {
    let quadrant: EnergyEffortQuadrant
    let taskCount: Int
    let onTap: () -> Void
    @Environment(\.hasShortHeight) private var hasShortHeight

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top) {
                    Image(systemName: quadrant.icon)
                        .font(.title2)
                        .foregroundStyle(Color.neutralIcon)
                        // VoiceOver reads the Easy Wins checkmark as "selected"
                        .accessibilityHidden(true)
                    Spacer()
                    if taskCount > 0 {
                        Text(taskCount, format: .number)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 8)
                Text(quadrant.name)
                    .fontWeight(.semibold)
                Text(quadrant.description)
                    .font(.caption)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Color.primary)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: hasShortHeight ? 84 : 116, maxHeight: .infinity, alignment: .leading)
            .background(Color.neutralFill, in: .rect(cornerRadius: 10))
            .contentShape(.rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .help(quadrant.description)
    }
}

#Preview {
    let app = setupApp(isTesting: true)
    CompassCheckEnergyEffortMatrix()
        .environment(app.dataManager)
        .environment(app.uiState)
        .environment(app.timeProviderWrapper)
        .environment(app.preferences)
}
