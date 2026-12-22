//
//  LinkToList.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 19/12/2023.
//

import SwiftData
import SwiftUI
import tdgCoreMain

private struct ListLabel: View {
    let whichList: TaskItemState
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    init(whichList: TaskItemState) {
        self.whichList = whichList
    }

    @Query private var allTasks: [TaskItem]

    private var tasks: [TaskItem] {
        allTasks.filter { $0.state == whichList }
    }

    var name: Text {
        return whichList.section.asText
    }

    private var visibleCount: Int? {
        whichList.showCount && !tasks.isEmpty ? tasks.count : nil
    }

    private var listIcon: String {
        return whichList.imageName
    }

    // Only the column layout shows a selected list
    private var isSelected: Bool {
        return usesColumnLayout && uiState.whichList == whichList
    }

    var body: some View {
        SingleView {
            if usesColumnLayout {
                HStack(spacing: ColumnRow.spacing) {
                    Image(systemName: listIcon)
                        .foregroundStyle(whichList.color)
                        .frame(width: ColumnRow.iconWidth)
                    Text(whichList.section.text)
                        .fontWeight(isSelected ? .semibold : .regular)
                    Spacer()
                    if let visibleCount {
                        Text(visibleCount, format: .number)
                            .monospacedDigit()
                            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                    }
                }
                .columnRow(fill: isSelected ? .neutralFill : .clear)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: listIcon)
                        .font(.body.weight(.medium))
                        .foregroundStyle(whichList.color)
                        .frame(width: 28, height: 28)

                    name
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.primary)

                    Spacer()

                    if let visibleCount {
                        Text(visibleCount, format: .number)
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(Color.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.cardFill, in: .rect(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.cardBorder, lineWidth: 1)
                )
                .contentShape(.rect(cornerRadius: 12))
            }
        }
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityIdentifier(whichList.getLinkedListAccessibilityIdentifier)
        .dropDestination(for: String.self) { items, location in
            for item in items.compactMap({ dataManager.findTask(withUuidString: $0) }) {
                dataManager.move(task: item, to: whichList)
            }
            return true
        }
        .frame(maxWidth: .infinity)
    }
}

struct LinkToList: View {
    @State var whichList: TaskItemState
    @Environment(UIStateManager.self) private var uiState
    @Environment(DataManager.self) private var dataManager
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    var body: some View {
        SingleView {
            if usesColumnLayout {
                Button(action: {
                    uiState.select(which: whichList, item: dataManager.list(which: whichList).first(where: uiState.listFilter.matches))
                }) {
                    ListLabel(whichList: whichList)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(uiState.whichList == whichList ? .isSelected : [])
            } else {
                NavigationLink(value: CompactDestination.list(whichList)) {
                    ListLabel(whichList: whichList)
                }
            }
        }
    }
}

#Preview {
    let appComp = setupApp(isTesting: true)
    LinkToList(whichList: .open)
        .environment(appComp.uiState)
        .environment(appComp.dataManager)
        .environment(appComp.preferences)
}
