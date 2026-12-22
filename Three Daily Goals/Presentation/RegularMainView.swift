//
//  RegularMainView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 10/02/2024.
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct RegularMainView: View {
    @Environment(CloudPreferences.self) private var preferences
    @Environment(UIStateManager.self) private var uiState

    var body: some View {
        @Bindable var uiState = uiState

        return NavigationSplitView(columnVisibility: $uiState.columnVisibility) {
            LeftSideView().frame(maxHeight: .infinity)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
                .mainToolbar()
        } content: {
            SingleView {
                if uiState.isSearching {
                    VStack(spacing: 0) {
                        SearchFieldView()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        SearchResultsView()
                    }
                    .background(Color.background)
                } else {
                    ListView(whichList: uiState.whichList, showsTitle: false)
                        .id(uiState.whichList)
                        .background(Color.background)
                }
            }.background(Color.background)
                .navigationSplitViewColumnWidth(min: 400, ideal: 500)
                .navigationTitle(uiState.isSearching ? "Search" : uiState.whichList.section.text)
                .standardToolbar()
        } detail: {
            if let detail = uiState.selectedItem {
                TaskItemView(item: detail)
                    .id(detail.uuid)
                    .frame(minWidth: 400)
            } else {
                Text("Select a task")
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 400)
                    #if os(macOS)
                        // Without an item of its own here, the details' part of the toolbar takes over New Task
                        .toolbar {
                            ToolbarItem { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
                                .sharedBackgroundVisibility(.hidden)
                        }
                    #endif
            }
        }.navigationSplitViewStyle(.balanced)
            .onChange(of: uiState.selectedItem?.state) {
                uiState.clearSelectionOutsideShownLists()
            }
    }
}

//#Preview {
//    RegularMainView()
//        .environment(dummyViewModel())
//}
