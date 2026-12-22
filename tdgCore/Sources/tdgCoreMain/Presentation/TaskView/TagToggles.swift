//
//  TagToggles.swift
//  Three Daily Goals
//

import SwiftUI

struct TagToggles: View {
    @Bindable var item: TaskItem
    let tags: [String]

    var body: some View {
        FlowLayout(spacing: 8, runSpacing: 8) {
            ForEach(tags, id: \.self) { tag in
                let isOnTask = item.tags.contains(tag)
                TagView(text: tag, isSelected: isOnTask) {
                    if isOnTask {
                        item.tags.removeAll { $0 == tag }
                    } else {
                        item.tags.append(tag)
                    }
                }
                .accessibilityAddTraits(isOnTask ? .isSelected : [])
            }
        }
    }
}
