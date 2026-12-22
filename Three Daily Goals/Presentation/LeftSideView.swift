//
//  LeftSideView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 19/12/2023.
//

import SwiftData
import SwiftUI
import tdgCoreMain

struct LeftSideView: View {
    @Environment(DataManager.self) private var dataManager
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    @Query(sort: \TaskItem.changed) private var allTasks: [TaskItem]
    @State private var goalsHeight: CGFloat?
    private var minGoalsHeight: CGFloat { usesColumnLayout ? 72 : 145 }

    private var priorityTasks: [TaskItem] {
        allTasks.filter { $0.state == .priority }
    }

    var body: some View {
        let goals = priorityTasks

        VStack(spacing: 0) {
            // Streak view for both iOS and macOS (moved above Today's Goals)
            if usesColumnLayout {
                SidebarStreakView()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            } else {
                FullStreakView().frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }

            #if os(iOS)
                if usesColumnLayout {
                    HStack {
                        Spacer()
                        Circle().frame(width: 10).foregroundStyle(Color.priority).help(
                            "Drop Target, as iOS has an issue. Will be hopefully removed with next version of iOS."
                        )
                        Spacer()
                    }
                    .dropDestination(for: String.self) { items, location in
                        Task { @MainActor in
                            for item in items.compactMap({ dataManager.findTask(withUuidString: $0) }) {
                                dataManager.move(task: item, to: .open)
                            }
                        }
                        return true
                    }
                }
            #endif

            SimpleListView(
                iconColor: .priority,
                itemList: goals,
                headers: TaskItemState.priority.subHeaders,
                showHeaders: false,
                section: TaskItemState.priority.section,
                id: TaskItemState.priority.getListAccessibilityIdentifier,
                emptyText: LocalizedStringKey(TodaysGoalsHint.empty),
                hint: usesColumnLayout ? TodaysGoalsHint.text(forGoals: goals.count) : nil,
                onContentHeightChange: { goalsHeight = $0 }
            )
            .frame(minHeight: minGoalsHeight, maxHeight: goalsHeight.map { max($0, minGoalsHeight) } ?? .infinity)
            .background(Color.listBgPriority)
            .clipShape(.rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.listBorderPriority, lineWidth: 1))
            .padding(.horizontal, usesColumnLayout ? 12 : 8)
            .layoutPriority(1)
            .dropDestination(for: String.self) { items, _ in
                Task { @MainActor in
                    withAnimation {
                        for itemId in items {
                            if let item = dataManager.findTask(withUuidString: itemId) {
                                dataManager.move(task: item, to: .priority)
                            }
                        }
                    }
                }
                return true
            }

            if usesColumnLayout {
                VStack(spacing: 2) {
                    listLinks
                }
                .padding(12)
                Spacer(minLength: 0)
            } else {
                Spacer()
                VStack(spacing: 8) {
                    Text("Lists")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    listLinks
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var listLinks: some View {
        LinkToList(whichList: .open)
        LinkToList(whichList: .pendingResponse)
        LinkToList(whichList: .closed)
        LinkToList(whichList: .dead)
    }
}

//#Preview {
//    LeftSideView()
//}
