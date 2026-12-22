//
//  EnergyFilterView.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

/// Mirrors .tdg-energy-filter in docs/design; change the design system first.
struct EnergyFilterView: View {
    let tasks: [TaskItem]
    @Binding var filter: TaskFilter
    @Environment(\.hasShortHeight) private var hasShortHeight
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    var body: some View {
        let spacing: CGFloat = usesColumnLayout ? 2 : 6
        let sorted = tasks.filter(filter.matchesTags).compactMap(EnergyEffortQuadrant.from)

        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: hasShortHeight ? 4 : 2),
            spacing: spacing
        ) {
            ForEach(EnergyEffortQuadrant.allCases.enumerated(), id: \.element) { index, quadrant in
                EnergyFilterButton(
                    quadrant: quadrant,
                    count: sorted.count { $0 == quadrant },
                    isSelected: filter.quadrants.contains(quadrant),
                    shortcut: KeyEquivalent(Character("\(index + 1)")),
                    action: { filter.toggle(quadrant) }
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Filter by energy and effort")
    }
}

private struct EnergyFilterButton: View {
    let quadrant: EnergyEffortQuadrant
    let count: Int
    let isSelected: Bool
    let shortcut: KeyEquivalent
    let action: () -> Void
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    @ViewBuilder
    private var nameAndCount: some View {
        Text(quadrant.name)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        Spacer(minLength: 0)
        Text(count, format: .number)
            .monospacedDigit()
    }

    var body: some View {
        Button(action: action) {
            if usesColumnLayout {
                HStack(spacing: ColumnRow.spacing) {
                    Image(systemName: quadrant.icon)
                        .foregroundStyle(isSelected ? Color.onSelected : Color.neutralIcon)
                        .frame(width: ColumnRow.iconWidth)
                        // VoiceOver reads the Easy Wins checkmark as "selected"
                        .accessibilityHidden(true)
                    nameAndCount
                }
                .foregroundStyle(isSelected ? Color.onSelected : Color.primary)
                .columnRow(fill: isSelected ? .selectedFill : .clear)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: quadrant.icon)
                        .foregroundStyle(isSelected ? Color.onSelected : Color.neutralIcon)
                        .frame(width: 26, height: 26)
                        .background(isSelected ? Color.clear : Color.neutralFill, in: .rect(cornerRadius: 6))
                        .accessibilityHidden(true)
                    nameAndCount.fontWeight(.medium)
                }
                .font(.footnote)
                .foregroundStyle(isSelected ? Color.onSelected : Color.primary)
                .padding(.leading, 4)
                .padding(.trailing, 8)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Color.selectedFill : .cardFill, in: .rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Color.selectedFill : .cardBorder, lineWidth: 1))
                .contentShape(.rect(cornerRadius: 8))
            }
        }
        .buttonStyle(.plain)
        .keyboardShortcut(shortcut, modifiers: [.command, .option])
        .help(quadrant.description)
        .accessibilityLabel(quadrant.name)
        .accessibilityValue(Text("^[\(count) task](inflect: true)"))
        .accessibilityHint(quadrant.description)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("energyFilter_\(quadrant.rawValue)")
    }
}

#Preview {
    @Previewable @State var filter = TaskFilter(quadrants: [.lowEnergySmallTask])
    let appComp = setupApp(isTesting: true)
    EnergyFilterView(tasks: appComp.dataManager.allTasks, filter: $filter)
        .padding()
}
