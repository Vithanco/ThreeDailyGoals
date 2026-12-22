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

    var body: some View {
        if usesColumnLayout {
            Button(action: {
                uiState.select(which: item.state, item: item)
            }) {
                TaskAsLine(item: item, isOpenInDetails: uiState.selectedItem == item)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityAddTraits(uiState.selectedItem == item ? .isSelected : [])
            .accessibilityIdentifier("linkToTask" + item.title)
        } else {
            NavigationLink(value: CompactDestination.task(item)) {
                TaskAsLine(item: item)
            }
            .accessibilityIdentifier(item.id.description)
        }
    }
}
