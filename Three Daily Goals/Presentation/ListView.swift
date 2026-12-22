//
//  ListView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 19/12/2023.
//

import SwiftData
import SwiftUI
import tdgCoreMain

extension ListHeader {
    var asText: Text {
        Text("Last updated: \(name)").font(.callout)
    }
}

struct ListContainer: ViewModifier {
    let background: Color
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    func body(content: Content) -> some View {
        if usesColumnLayout {
            content.padding(.horizontal, 12)
        } else {
            content
                .background(background)
                .clipShape(.rect(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.cardBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.1 : 0.05), radius: 2, x: 0, y: 1)
        }
    }
}

struct ListView: View {
    @Environment(UIStateManager.self) private var uiState
    @Environment(DataManager.self) private var dataManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.hasShortHeight) private var hasShortHeight
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    let whichList: TaskItemState
    let enableNavigation: Bool
    let showsTitle: Bool

    @Query(sort: \TaskItem.changed) private var allTasks: [TaskItem]

    init(whichList: TaskItemState, enableNavigation: Bool = true, showsTitle: Bool = true) {
        self.whichList = whichList
        self.enableNavigation = enableNavigation
        self.showsTitle = showsTitle
    }

    private var tasks: [TaskItem] {
        let filtered = allTasks.filter { $0.state == whichList }

        // Sort by changed date, reverse for closed/dead
        if whichList == .closed || whichList == .dead {
            return filtered.sorted { $0.changed > $1.changed }
        }
        return filtered
    }

    var list: TaskItemState {
        return whichList
    }

    private var listBackground: Color {
        if whichList == .priority { return .listBgPriority }
        return colorScheme == .dark ? .neutral800.opacity(0.3) : .neutral100
    }

    /// A filter still on from another list has to stay visible, or it couldn't be turned off here
    private func showsEnergyFilter(for tasks: [TaskItem]) -> Bool {
        !uiState.listFilter.quadrants.isEmpty || tasks.contains { EnergyEffortQuadrant.from(task: $0) != nil }
    }

    private func hiddenUnsortedTasks(in tasks: [TaskItem]) -> [TaskItem] {
        guard !uiState.listFilter.quadrants.isEmpty else { return [] }
        return tasks.filter {
            $0.isActive && uiState.listFilter.matchesTags(of: $0) && EnergyEffortQuadrant.from(task: $0) == nil
        }
    }

    var body: some View {
        let tasks = tasks
        let tags = TaskFilter.selectableTags(in: tasks)
        let showsEnergyFilter = showsEnergyFilter(for: tasks)

        VStack(spacing: usesColumnLayout ? 0 : nil) {
            SimpleListView(
                iconColor: list.color,
                itemList: tasks.filter(uiState.listFilter.matches), headers: list.subHeaders, showHeaders: list != .priority,
                section: list.section,
                id: list.getListAccessibilityIdentifier,
                showsTitle: showsTitle,
                enableNavigation: enableNavigation
            )
            .frame(minHeight: 145, maxHeight: .infinity)
            .modifier(ListContainer(background: listBackground))
            .dropDestination(for: String.self) { items, _ in
                Task { @MainActor in
                    withAnimation {
                        for item in items.compactMap({ dataManager.findTask(withUuidString: $0) }) {
                            dataManager.move(task: item, to: list)
                        }
                    }
                }
                return true
            }
            if usesColumnLayout {
                if showsEnergyFilter || !tags.isEmpty {
                    VStack(spacing: 10) {
                        Divider()
                        filters(tasks: tasks, tags: tags, showsEnergyFilter: showsEnergyFilter)
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                }
            } else {
                Spacer()
                filters(tasks: tasks, tags: tags, showsEnergyFilter: showsEnergyFilter)
            }
        }
    }

    @ViewBuilder
    private func filters(tasks: [TaskItem], tags: [String], showsEnergyFilter: Bool) -> some View {
        @Bindable var uiState = uiState
        let unsortedTasks = hiddenUnsortedTasks(in: tasks)
        if !unsortedTasks.isEmpty {
            UnsortedTasksNote(tasks: unsortedTasks)
        }
        if showsEnergyFilter {
            EnergyFilterView(tasks: tasks, filter: $uiState.listFilter)
                .padding(.horizontal, usesColumnLayout ? 0 : 8)
        }
        if !tags.isEmpty {
            TagFilterView(tags: tags, selectedTags: $uiState.listFilter.tags, isPlain: usesColumnLayout)
                // One scrolling row, so the list keeps room for tasks
                .frame(maxHeight: hasShortHeight ? 36 : nil)
        }
    }
}

#Preview {
    let appComp = setupApp(isTesting: true)
    ListView(whichList: .dead)
        .environment(appComp.uiState)
        .environment(appComp.dataManager)
        .environment(appComp.preferences)
}
