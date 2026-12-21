//
//  Toolbar.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 19/12/2023.
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct MainToolbarContent: ToolbarContent {
    @Environment(UIStateManager.self) private var uiState
    @Environment(DataManager.self) private var dataManager

    public var body: some ToolbarContent {
        ToolbarItem {
            Button(action: { uiState.showPreferences() }) {
                Label("Preferences", systemImage: imgPreferences).accessibilityIdentifier("showPreferencesButton").help(
                    "Show Preferences Dialog")
            }
        }
        ToolbarItem {
            uiState.exportButton
        }
        ToolbarItem {
            uiState.importButton
        }
        ToolbarItem {
            ShowStatisticsButton(uiState: uiState, dataManager: dataManager)
        }
    }
}

public struct StandardToolbarContent: ToolbarContent {
    @Environment(DataManager.self) private var dataManager
    @Environment(CompassCheckManager.self) private var compassCheckManager

    public var body: some ToolbarContent {
        ToolbarItem {
            SearchToolbarButton()
        }
        ToolbarItem {
            dataManager.undoButton
        }
        ToolbarItem {
            dataManager.redoButton
        }
        ToolbarItem {
            compassCheckManager.compassCheckButton
        }
    }
}

struct SearchToolbarButton: View {
    @Environment(UIStateManager.self) private var uiState

    var body: some View {
        Button(action: {
            if uiState.isSearching {
                uiState.stopSearch()
            } else {
                uiState.startSearch()
            }
        }) {
            Label("Search", systemImage: imgSearch)
                .help(uiState.isSearching ? "Close search" : "Search tasks")
        }
        .accessibilityIdentifier("searchButton")
    }
}

public struct ItemToolbarContent: ToolbarContent {
    @Environment(DataManager.self) private var dataManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    let item: TaskItem
    @State private var showTouchAlert = false
    @State private var touchDescription = ""

    public var body: some ToolbarContent {
        #if os(iOS)
            ToolbarItem {
                dataManager.undoButton
            }
            ToolbarItem {
                dataManager.redoButton
            }
            if !usesColumnLayout {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.body.weight(.bold))
                        .foregroundStyle(Color.accent)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 4)
                        .background(Color.accent.opacity(0.10))
                        .clipShape(.rect(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.accent.opacity(0.45), lineWidth: 1.5)
                        )
                }
            }
        #endif
        if item.canBeClosed {
            ToolbarItem {
                dataManager.closeButton(item: item)
            }
        }
        if item.canBeMovedToOpen {
            ToolbarItem {
                dataManager.openButton(item: item)
            }
        }
        if item.canBeMovedToPendingResponse {
            ToolbarItem {
                dataManager.waitForResponseButton(item: item)
            }
        }
        if item.canBeTouched {
            ToolbarItem {
                dataManager.touchWithDescriptionButton(
                    item: item, presentAlert: $showTouchAlert, description: $touchDescription)
            }
        }
    }
}

struct StandardToolbarModifier: ViewModifier {
    let include: Bool

    func body(content: Content) -> some View {
        return
            content
            .toolbar {
                if include {
                    StandardToolbarContent()
                }
            }
    }
}

struct ItemToolbarModifier: ViewModifier {
    let item: TaskItem
    let include: Bool

    func body(content: Content) -> some View {
        return
            content
            .toolbar {
                if include {
                    ItemToolbarContent(item: item)
                }
            }
    }
}

struct MainToolbarModifier: ViewModifier {
    let include: Bool

    func body(content: Content) -> some View {
        return
            content
            .toolbar {
                if include {
                    MainToolbarContent()
                }
            }
    }
}

extension View {

    /// include parameter was necessary in order to prevent flooding of the same toolbar on all views when shown on an iPad
    func standardToolbar(include: Bool = true) -> some View {
        return self.modifier(StandardToolbarModifier(include: include))
    }

    func itemToolbar(item: TaskItem, include: Bool = true) -> some View {
        return self.modifier(ItemToolbarModifier(item: item, include: include))
    }

    func mainToolbar(include: Bool = true) -> some View {
        return self.modifier(MainToolbarModifier(include: include))
    }

}
