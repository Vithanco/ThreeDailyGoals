//
//  TagManagement.swift
//  Three Daily Goals
//

import Foundation
import tdgCoreMain
import tdgCoreWidget

struct TagUsage: Identifiable, Hashable {
    let name: String
    let active: Int
    let finished: Int

    var id: String { name }
    var total: Int { active + finished }
    var isBuiltIn: Bool { standardTags.contains(name) }
}

struct TagChange: Equatable {
    let name: String
    let isMerge: Bool
}

extension [TaskItem] {
    var tagUsage: [TagUsage] {
        var counts: [String: (active: Int, finished: Int)] = [:]
        for tag in standardTags { counts[tag] = (0, 0) }
        for task in self {
            for tag in Set(task.tags) {
                if task.isActive {
                    counts[tag, default: (0, 0)].active += 1
                } else {
                    counts[tag, default: (0, 0)].finished += 1
                }
            }
        }
        return counts.map { TagUsage(name: $0.key, active: $0.value.active, finished: $0.value.finished) }
            .sorted(by: \.name)
    }
}

extension TagUsage {
    func change(to input: String, existingNames: Set<String>) -> TagChange? {
        guard !isBuiltIn, let newName = normalizedTag(input), newName != name else { return nil }
        return TagChange(name: newName, isMerge: existingNames.contains(newName))
    }
}
