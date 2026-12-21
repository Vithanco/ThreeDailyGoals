//
//  LinkToTask.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 18/12/2023.
//

import SwiftUI
import tdgCoreMain

struct LinkToTask: View {
    @Environment(UIStateManager.self) private var uiState
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    @Bindable var item: TaskItem
    let list: TaskItemState

    var body: some View {
        if usesColumnLayout {
            Button(action: {
                uiState.select(which: list, item: item)
            }) {
                TaskAsLine(item: item)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("linkToTask" + item.title)
        } else {
            NavigationLink(value: CompactDestination.task(item)) {
                TaskAsLine(item: item)
            }
            .accessibilityIdentifier(item.id.description)
        }
    }
}

//#Preview {
//
//    LinkToTask(item: model.dataManager.items.first ?? TaskItem(), list: .open)
//        .environment(UIStateManager.testManager())
//        .environment(DataManager.testManager())
//        .environment(dummyPreferences())
//}
