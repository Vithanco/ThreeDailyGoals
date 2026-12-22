//
//  TaskShortcuts.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain

struct TaskMenuActions: View {
    let item: TaskItem
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState

    var body: some View {
        if item.canBeMovedToOpen {
            dataManager.openButton(item: item)
        }
        if item.canBeMadePriority {
            dataManager.priorityButton(item: item)
        }
        if item.canBeMovedToPendingResponse {
            dataManager.waitForResponseButton(item: item)
        }
        if item.canBeClosed {
            dataManager.closeButton(item: item)
            dataManager.killButton(item: item)
        }
        if item.canBeDeleted {
            Divider()
            dataManager.deleteButton(item: item, uiState: uiState)
        }
    }
}

struct TaskLeadingSwipeActions: View {
    let item: TaskItem
    @Environment(DataManager.self) private var dataManager

    var body: some View {
        if item.canBeMovedToOpen {
            dataManager.openButton(item: item).tint(Color.neutral600)
        }
        if item.canBeMadePriority {
            dataManager.priorityButton(item: item).tint(Color.priority)
        }
    }
}

struct TaskTrailingSwipeActions: View {
    let item: TaskItem
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState

    var body: some View {
        if item.canBeMovedToPendingResponse {
            dataManager.waitForResponseButton(item: item).tint(Color.neutral600)
        }
        if item.canBeClosed {
            dataManager.killButton(item: item).tint(Color.neutral800)
            dataManager.closeButton(item: item).tint(Color.closed)
        }
        if item.canBeDeleted {
            dataManager.deleteButton(item: item, uiState: uiState)
        }
    }
}

struct TaskShortcuts: ViewModifier {
    let item: TaskItem
    var showsMenu = true
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState
    @Environment(CloudPreferences.self) private var preferences
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    func body(content: Content) -> some View {
        content
            .contextMenu {
                if showsMenu {
                    TaskMenuActions(item: item)
                }
            } preview: {
                TaskPreviewCard(item: item)
                    .environment(preferences)
                    .environment(dataManager)
                    .environment(uiState)
                    .environment(timeProviderWrapper)
            }
            #if os(iOS)
                .swipeActions(edge: .leading) { TaskLeadingSwipeActions(item: item) }
                .swipeActions(edge: .trailing) { TaskTrailingSwipeActions(item: item) }
            #endif
    }
}

private struct TaskDropDestination: ViewModifier {
    let state: TaskItemState
    @Environment(DataManager.self) private var dataManager

    func body(content: Content) -> some View {
        content.dropDestination(for: String.self) { items, _ in
            Task { @MainActor in
                withAnimation {
                    for item in items.compactMap({ dataManager.findTask(withUuidString: $0) }) {
                        dataManager.move(task: item, to: state)
                    }
                }
            }
            return true
        }
    }
}

extension View {
    func taskDropDestination(state: TaskItemState) -> some View {
        modifier(TaskDropDestination(state: state))
    }

    func taskShortcuts(for item: TaskItem) -> some View {
        modifier(TaskShortcuts(item: item))
    }

    @ViewBuilder
    func swipeActionsWhereAvailable() -> some View {
        if #available(iOS 27, macOS 27, *) {
            swipeActionsContainer()
        } else {
            self
        }
    }
}
