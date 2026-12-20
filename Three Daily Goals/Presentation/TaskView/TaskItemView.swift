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
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var item: TaskItem

    private var tagDraft: Binding<String> {
        Binding(
            get: { uiState.tagDraft(for: item) },
            set: { uiState.setTagDraft($0, for: item) }
        )
    }

    var body: some View {
        ScrollView {
            Group {
                #if os(iOS)
                    // iOS: Stacked vertical layout for narrow screens
                    VStack(spacing: 20) {
                        // Main task content with enhanced card styling
                        InnerTaskItemView(
                            item: item,
                            allTags: dataManager.activeTags.asArray,
                            tagDraft: tagDraft,
                            showAttachmentImport: true
                        )

                        // History section
                        AllCommentsView(item: item)
                    }
                #else
                    // macOS: Responsive layout using ViewThatFits
                    ViewThatFits {
                        // Try side-by-side layout first
                        HStack(alignment: .top, spacing: 20) {
                            // Main task content with enhanced card styling
                            InnerTaskItemView(
                                item: item,
                                allTags: dataManager.activeTags.asArray,
                                tagDraft: tagDraft,
                                showAttachmentImport: true
                            )
                            .frame(maxWidth: .infinity)

                            // History section
                            AllCommentsView(item: item)
                                .frame(maxWidth: .infinity)
                        }

                        // Fallback to stacked layout if side-by-side doesn't fit
                        VStack(spacing: 20) {
                            // Main task content with enhanced card styling
                            InnerTaskItemView(
                                item: item,
                                allTags: dataManager.allTags.asArray,
                                tagDraft: tagDraft,
                                showAttachmentImport: true
                            )
                            .frame(maxWidth: .infinity)

                            // History section
                            AllCommentsView(item: item)
                                .frame(maxWidth: .infinity)
                        }
                        .frame(maxWidth: .infinity)
                    }
                #endif
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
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
