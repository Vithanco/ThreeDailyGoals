//
//  CompactMainView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 10/02/2024.
//

import SwiftUI
import tdgCoreMain

struct CompactMainView: View {
    @Environment(UIStateManager.self) private var uiState

    var body: some View {
        @Bindable var uiState = uiState
        return NavigationStack(path: $uiState.compactPath) {
            LeftSideView().background(Color.background)
                .navigationDestination(for: CompactDestination.self) { destination in
                    switch destination {
                    case .search:
                        VStack(spacing: 0) {
                            SearchFieldView()
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                            SearchResultsView()
                        }
                        .background(Color.background)
                        .navigationTitle("Search")
                    case .list(let state):
                        ListView(whichList: state)
                            .standardToolbar()
                    case .task(let item):
                        TaskItemView(item: item)
                    }
                }
                .mainToolbar()
                .standardToolbar()
        }.frame(maxWidth: .infinity)

    }
}
//#Preview {
//    CompactMainView()
//        .environment(dummyViewModel())
//}
