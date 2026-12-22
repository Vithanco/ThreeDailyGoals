//
//  TaskItemView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 16/12/2023.
//

import SwiftData
import SwiftUI
import tdgCoreMain

struct TaskItemView: View {
    @Environment(CloudPreferences.self) private var preferences
    @Environment(DataManager.self) private var dataManager
    @Environment(UIStateManager.self) private var uiState
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    @Bindable var item: TaskItem

    private var tagDraft: Binding<String> {
        Binding(
            get: { uiState.tagDraft(for: item) },
            set: { uiState.setTagDraft($0, for: item) }
        )
    }

    private var fields: some View {
        InnerTaskItemView(
            item: item,
            allTags: dataManager.activeTags.asArray,
            tagDraft: tagDraft,
            showAttachmentImport: true,
            isPlain: usesColumnLayout
        )
    }

    var body: some View {
        ScrollView {
            if usesColumnLayout {
                fields
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 32)
                .padding(.vertical, 20)
            } else {
                VStack(spacing: 20) {
                    fields
                    AllCommentsView(item: item)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
        .itemToolbar(item: item)
        .onAppear {
            Task { @MainActor in
                dataManager.updateUndoRedoStatus()
            }
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: TaskItem.self, configurations: config)

    let item = TaskItem(title: "Sample Task", state: .open)

    TaskItemView(item: item)
        .modelContainer(container)
}
