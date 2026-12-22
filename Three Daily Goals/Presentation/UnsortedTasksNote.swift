//
//  UnsortedTasksNote.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct UnsortedTasksNote: View {
    let tasks: [TaskItem]
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    @State private var isSorting = false

    private var canSort: Bool {
        let now = timeProviderWrapper.timeProvider.now
        return tasks.contains { $0.isReadyForEnergyEffortSorting(now: now) }
    }

    var body: some View {
        HStack {
            Text("^[\(tasks.count) task](inflect: true) not sorted yet")
                .foregroundStyle(.secondary)
            Spacer()
            if canSort {
                Button("Sort Now") { isSorting = true }
                    .keyboardShortcut("s", modifiers: [.command, .option])
                    .help("Sort tasks by energy and effort")
                    .accessibilityIdentifier("sortTasksByEnergy")
            }
        }
        .font(.footnote)
        .padding(.horizontal, usesColumnLayout ? ColumnRow.padding : 8)
        .sheet(isPresented: $isSorting) {
            EnergySortingSheet()
        }
    }
}

private struct EnergySortingSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                EnergyEffortMatrixView()
                    .padding(.vertical)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        #if os(macOS)
            .frame(minWidth: 480, minHeight: 600)
        #endif
    }
}
