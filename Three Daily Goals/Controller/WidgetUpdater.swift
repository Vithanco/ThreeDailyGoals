import Foundation
import tdgCoreMain

@MainActor
public protocol WidgetUpdater {
    func updatePriorities(prioTasks: [TaskItem])
    func reloadWidgets()
}
