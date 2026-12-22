//
//  TaskAsLine.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 24/12/2023.
//

import SwiftUI
import tdgCoreMain

struct TaskAsLine: View {
    @Environment(CloudPreferences.self) private var preferences
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    @Bindable var item: TaskItem
    var isOpenInDetails = false

    #if os(macOS)
        @State private var showPreview = false
        @State private var isHovered = false
        @State private var hoverTask: Task<Void, Never>?
        private static let hoverDelay: Duration = .seconds(2)
    #endif

    var text: some View {
        return Text(item.title.trimmingCharacters(in: .whitespacesAndNewlines))
        //  .strikethrough(item.isClosed, color: .closed)
    }

    var hasDue: Bool {
        return item.due != nil && item.isOpenOrPriority
    }

    private var rowFill: Color {
        if isOpenInDetails { return .openTaskFill }
        #if os(macOS)
            if isHovered || showPreview { return .neutralFill.opacity(0.4) }
        #endif
        return .clear
    }

    var body: some View {
        let quadrant = EnergyEffortQuadrant.from(task: item)

        HStack(spacing: usesColumnLayout ? ColumnRow.spacing : 8) {
            EnergyEffortGrid(quadrant: quadrant, emptyColor: isOpenInDetails ? .openTaskEmptySquare : .neutralFill)
                .opacity(quadrant == nil ? 0.5 : 1)

            text
            Spacer()
            if hasDue, let dueDate = item.due {
                let isUrgent = item.isDueSoon(timeProvider: timeProviderWrapper.timeProvider)
                Text(timeProviderWrapper.timeProvider.timeRemaining(for: dueDate))
                    .italic()
                    .foregroundStyle(isUrgent ? Color.dueSoon : Color.gray)
            }
        }
        .modifier(TaskLineShape(rowFill: rowFill, cardBorder: item.state == .priority ? .listBorderPriority : .cardBorder))
        .draggable(item.id) {
            // Provide a simple preview
            Text(item.title)
                .padding(8)
                .background(Color.neutralFill)
                .clipShape(.rect(cornerRadius: 8))
        }
        #if os(macOS)
        .contextMenu {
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
        .onHover { hovering in
            isHovered = hovering
            hoverTask?.cancel()
            hoverTask = nil
            if hovering {
                hoverTask = Task { @MainActor in
                    try? await Task.sleep(for: Self.hoverDelay)
                    guard !Task.isCancelled, isHovered else { return }
                    showPreview = true
                }
            } else {
                showPreview = false
            }
        }
        .popover(
            isPresented: $showPreview,
            attachmentAnchor: .point(.trailing),
            arrowEdge: .leading
        ) {
            TaskPreviewCard(item: item)
                .environment(preferences)
                .environment(dataManager)
                .environment(uiState)
                .environment(timeProviderWrapper)
        }
        #else
        .contextMenu {
            EmptyView()
        } preview: {
            TaskPreviewCard(item: item)
                .environment(preferences)
                .environment(dataManager)
                .environment(uiState)
                .environment(timeProviderWrapper)
        }
        .swipeActions(edge: .leading) {
            if item.canBeMovedToOpen {
                dataManager.openButton(item: item).tint(Color.neutral600)
            }
            if item.canBeMadePriority {
                dataManager.priorityButton(item: item).tint(Color.priority)
            }
        }
        .swipeActions(edge: .trailing) {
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
        #endif
    }
}

private struct TaskLineShape: ViewModifier {
    let rowFill: Color
    let cardBorder: Color
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    func body(content: Content) -> some View {
        if usesColumnLayout {
            content.columnRow(fill: rowFill)
        } else {
            content
                .padding(8)
                .background(Color.cardFill)
                .clipShape(.rect(cornerRadius: 10))
                .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(cardBorder, lineWidth: 1))
                .contentShape(Rectangle())
        }
    }
}

// MARK: - Preview

#Preview {
    let appComp = setupApp(isTesting: true)
    TaskAsLine(item: appComp.dataManager.allTasks.first!)
        .environment(appComp.uiState)
        .environment(appComp.dataManager)
        .environment(appComp.preferences)
}

