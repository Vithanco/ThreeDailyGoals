import Foundation
import tdgCoreMain

@MainActor
public protocol ItemSelector {
    func select(_ item: TaskItem)
    func dropTasks(notIn existing: @autoclosure () -> Set<UUID>)
}
