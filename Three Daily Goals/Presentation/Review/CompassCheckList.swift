//
//  CompassCheckList.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct CompassCheckList<Content: View>: View {
    var isGoals = false
    @ViewBuilder let content: () -> Content
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    private var isPlain: Bool { usesColumnLayout && !isGoals }

    private var fill: Color {
        if isGoals { return .listBgPriority }
        return isPlain ? .clear : .cardFill
    }

    private var border: Color {
        if isGoals { return .listBorderPriority }
        return isPlain ? .clear : .cardBorder
    }

    @ViewBuilder
    private var divider: some View {
        if isPlain {
            Divider()
        } else {
            Rectangle()
                .fill(border)
                .frame(height: 1)
        }
    }

    var body: some View {
        LazyVStack(spacing: 0) {
            Group(subviews: content()) { rows in
                ForEach(rows) { row in
                    // One view per row, or the stack couldn't build long lists lazily
                    VStack(spacing: 0) {
                        if row.id != rows.first?.id {
                            divider
                        }
                        row
                    }
                }
            }
        }
        .background(fill)
        .clipShape(.rect(cornerRadius: isPlain ? 0 : 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(border, lineWidth: 1))
    }
}

extension View {
    func compassCheckRow() -> some View {
        self
            .font(.body)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, minHeight: ColumnRow.minHeight + 4, alignment: .leading)
            .contentShape(.rect)
    }
}

struct CompassCheckGoalRow<Trailing: View>: View {
    let task: TaskItem
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: ColumnRow.spacing) {
            Image(systemName: imgPriority)
                .foregroundStyle(Color.priority)
                .frame(width: ColumnRow.iconWidth)
                .accessibilityHidden(true)
            Text(task.title)
                .padding(.vertical, 4)
            Spacer(minLength: 8)
            CompassCheckDueText(task: task)
            trailing()
        }
        .compassCheckRow()
    }
}

struct CompassCheckIconButton: View {
    let title: LocalizedStringKey
    let icon: String
    var color: Color = .neutralIcon
    let action: () -> Void

    #if os(macOS)
        private static let size: CGFloat = 28
    #else
        private static let size: CGFloat = 44
    #endif

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .labelStyle(.iconOnly)
                .foregroundStyle(color)
                .frame(width: Self.size, height: Self.size)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        // The icon, not its larger touch area, lines up with the edges of the row
        .padding(.horizontal, (ColumnRow.iconWidth - Self.size) / 2)
    }
}

struct CompassCheckGoalButton: View {
    let task: TaskItem
    let isGoal: Bool
    let action: () -> Void

    var body: some View {
        CompassCheckIconButton(
            title: isGoal ? "Take \(task.title) off Today's Goals" : "Make \(task.title) a goal",
            icon: isGoal ? imgPriority : imgMakePriority, color: isGoal ? .priority : .neutralIcon, action: action)
    }
}

struct CompassCheckDueText: View {
    let task: TaskItem
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    var body: some View {
        if let due = task.due {
            Text(timeProviderWrapper.timeProvider.timeRemaining(for: due))
                .font(.subheadline)
                .foregroundStyle(
                    task.isDueSoon(timeProvider: timeProviderWrapper.timeProvider) ? Color.dueSoon : .secondary)
        }
    }
}
