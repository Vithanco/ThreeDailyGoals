//
//  UIStateManager.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 14/01/2025.
//

import Foundation
import SwiftUI
import TipKit
import tdgCoreMain
import tdgCoreWidget

/// Screens of the one-column layout's NavigationStack
enum CompactDestination: Hashable {
    case search
    case list(TaskItemState)
    case task(TaskItem)
}

@MainActor
@Observable
public final class UIStateManager: ItemSelector, DataIssueReporter {

    // MARK: - Navigation State

    /// Currently selected task item (for detail view)
    var selectedItem: TaskItem?

    var newItemProducer: NewItemProducer? = nil

    /// Currently selected list type
    var whichList: TaskItemState = .open

    /// Columns of the column layout; kept here so a rebuilt layout opens as the user left it
    var columnVisibility = NavigationSplitViewVisibility.all

    /// Half-typed tags by task, kept here so they survive the task editor being rebuilt
    private(set) var tagDrafts: [UUID: String] = [:]

    var searchResults: [TaskItem] = []

    /// Path of the one-column layout; the column layout uses `whichList` and `selectedItem` instead
    var compactPath: [CompactDestination] = [] {
        didSet {
            // Going back from the search screen ends the search, like its Done button
            if isSearching, oldValue.contains(.search), !compactPath.contains(.search) {
                isSearching = false
                searchText = ""
            }
        }
    }

    // MARK: - Dialog States

    /// Show compass check dialog
    var showCompassCheckDialog: Bool = false

    /// Show settings/preferences dialog
    var showSettingsDialog: Bool = false

    /// Show import dialog
    var showImportDialog: Bool = false

    /// Show export dialog
    var showExportDialog: Bool = false

    /// Show select during import dialog
    var showSelectDuringImportDialog: Bool = false

    // MARK: - Alert States

    /// Show missing compass check alert
    var showMissingCompassCheckAlert: Bool = false

    /// Show database error alert
    var showDatabaseErrorAlert: Bool = false

    /// Current database error
    var databaseError: DatabaseError?

    // MARK: - User Messages

    /// Show info message
    var showInfoMessage: Bool = false

    /// Info message text
    var infoMessage: String = "(invalid)"

    // MARK: - Search State

    /// Whether the search field is active
    var isSearching: Bool = false {
        didSet {
            if !isSearching { searchResults = [] }
        }
    }

    /// Current search query text
    var searchText: String = ""

    // MARK: - Selection State

    var listFilter = TaskFilter()

    // MARK: - Import/Export State

    /// Choices for import conflict resolution
    var selectDuringImport: [Choice] = []

    // MARK: - Actions

    /// Finish any active dialog
    func finishDialog() {
        showInfoMessage = false
    }

    /// Select a task item and optionally its list
    @MainActor
    func select(which: TaskItemState, item: TaskItem?) {
        Task { @MainActor in
            withAnimation {
                if which != .priority {
                    whichList = which
                }
                selectedItem = item
            }
        }
    }

    /// Clear all dialog states
    func clearAllDialogs() {
        showCompassCheckDialog = false
        showSettingsDialog = false
        showImportDialog = false
        showExportDialog = false
        showSelectDuringImportDialog = false
        showMissingCompassCheckAlert = false
        showDatabaseErrorAlert = false
        showInfoMessage = false
    }

    /// Show an info message
    func showInfo(_ message: String) {
        infoMessage = message
        showInfoMessage = true
    }

    /// Show a database error
    func showDatabaseError(_ error: DatabaseError) {
        databaseError = error
        showDatabaseErrorAlert = true
    }

    /// Report a database error (DataIssueReporter protocol)
    public func reportDatabaseError(_ error: DatabaseError) {
        showDatabaseError(error)
    }

    /// Report data loss to the user
    public func reportDataLoss(_ message: String, details: String?) {
        let fullMessage = details != nil ? "\(message)\n\nDetails: \(details!)" : message
        showInfo("⚠️ Data Loss Warning\n\n\(fullMessage)")
    }

    /// Report migration issues to the user
    public func reportMigrationIssue(_ message: String, details: String?) {
        let fullMessage = details != nil ? "\(message)\n\nDetails: \(details!)" : message
        showInfo("⚠️ Migration Issue\n\n\(fullMessage)")
    }

    /// Start searching
    func startSearch() {
        isSearching = true
        selectedItem = nil
        compactPath.append(.search)
    }

    /// Stop searching and clear query
    func stopSearch() {
        isSearching = false
        searchText = ""
        compactPath = []
    }

    /// Show preferences dialog
    func showPreferences() {
        showSettingsDialog = true
    }

    /// Select a task item (platform-specific)
    @MainActor
    public func select(_ newItem: TaskItem) {
        if newItem == selectedItem {
            return
        }
        if let oldItem = selectedItem {
            // Check if oldItem is still in the context (not deleted)
            // If modelContext is nil, the item has been deleted
            if oldItem.modelContext != nil && oldItem.isUnchanged {
                newItemProducer?.removeItem(oldItem)
            }
            selectedItem = nil
        }
        #if os(macOS)
            select(which: newItem.state, item: newItem)
        #endif
        #if os(iOS)
            if newItem.state != .priority {
                whichList = newItem.state
            }
            selectedItem = newItem
            isSearching = false
            searchText = ""
            compactPath = [.task(newItem)]
        #endif
    }

    /// Fetching the existing tasks is only worth it while any are shown; this runs on every store change
    public func dropTasks(notIn existing: @autoclosure () -> Set<UUID>) {
        guard selectedItem != nil || !compactPath.isEmpty || !searchResults.isEmpty else { return }
        let existing = existing()
        func isDeleted(_ item: TaskItem) -> Bool { !existing.contains(item.uuid) }

        if let item = selectedItem, isDeleted(item) {
            selectedItem = nil
        }
        let path = compactPath.filter { if case .task(let item) = $0 { !isDeleted(item) } else { true } }
        if path != compactPath {
            compactPath = path
        }
        let results = searchResults.filter { !isDeleted($0) }
        if results.count != searchResults.count {
            searchResults = results
        }
    }

    /// The column layout shows lists and details side by side; a task that left its list, e.g. by closing it,
    /// shouldn't stay open next to a list it isn't in.
    func clearSelectionOutsideShownLists() {
        guard !isSearching, let item = selectedItem, item.state != .priority, item.state != whichList else { return }
        selectedItem = nil
    }

    // MARK: - Layout Switching

    /// Folding a foldable iPhone switches layouts; this keeps the user on the list and task they were looking at.
    func adoptRegularLayout() {
        let lastTask = compactPath.last { if case .task = $0 { true } else { false } }
        let lastList = compactPath.last { if case .list = $0 { true } else { false } }

        if case .list(let list) = lastList {
            whichList = list
        } else if case .task(let item) = lastTask, item.state != .priority {
            whichList = item.state
        }
        if case .task(let item) = lastTask {
            selectedItem = item
        } else {
            selectedItem = nil
        }
        // On a narrow column layout the sidebar would slide over the task
        columnVisibility = selectedItem == nil ? .all : .doubleColumn
    }

    func adoptCompactLayout() {
        var path: [CompactDestination] = []
        if isSearching {
            path.append(.search)
        } else if let selectedItem, selectedItem.state == whichList {
            path.append(.list(whichList))
        }
        if let selectedItem {
            path.append(.task(selectedItem))
        }
        compactPath = path
    }

    func tagDraft(for item: TaskItem) -> String {
        tagDrafts[item.uuid] ?? ""
    }

    func setTagDraft(_ text: String, for item: TaskItem) {
        tagDrafts[item.uuid] = text.isEmpty ? nil : text
    }

    /// Show the new item dialog
    func addNewItem() {
        if let newItem = newItemProducer?.produceNewItem() {
            select(newItem)
        }
    }

    // MARK: - Command Buttons

    /// Add new item button for app commands
    var addNewItemButton: some View {
        Button(action: { [self] in
            addNewItem()
        }) {
            Label("Add New Task", systemImage: imgAddItem)
                .help("Add a new task")
        }
        .accessibilityIdentifier("addTaskButton")
        .popoverTip(AddFirstGoalTip())
    }

    /// Export button for app commands
    var exportButton: some View {
        Button(action: { [self] in
            showExportDialog = true
        }) {
            Label("Export Tasks", systemImage: imgExport)
                .help("Export tasks to JSON")
        }
    }

    /// Import button for app commands
    var importButton: some View {
        Button(action: { [self] in
            showImportDialog = true
        }) {
            Label("Import Tasks", systemImage: imgImport)
                .help("Import tasks from JSON")
        }
    }

}
