import Foundation
import tdgCoreMain

@MainActor
public protocol WidgetUpdater {
    /// The widget can't open the database while it syncs, so it gets the priorities handed over
    func updatePriorities(prioTasks: [TaskItem])
    func reloadWidgets()
}
