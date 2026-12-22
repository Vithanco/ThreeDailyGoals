//
//  TagView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 06/09/2025.
//

import SwiftUI
import tdgCoreWidget

public struct TagView: View {
    let text: String
    let isSelected: Bool
    let onTap: (() -> Void)?
    #if os(macOS)
        @State private var isHovered = false
    #endif

    public init(text: String, isSelected: Bool = false, onTap: (() -> Void)? = nil) {
        self.text = text
        self.isSelected = isSelected
        self.onTap = onTap
    }

    // Mirrors the tag chip in docs/design (.tdg-tag / .tdg-tag.selected); change the design system first.
    public var body: some View {
        Button(action: { onTap?() }) {
            Text(text)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isSelected ? Color.selectedFill : Color.neutralFill)
                )
                .foregroundStyle(isSelected ? Color.onSelected : Color.primary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .buttonStyle(.plain)
        #if os(macOS)
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .animation(.easeOut(duration: 0.12), value: isHovered)
            .onHover { isHovered = $0 }
        #endif
    }
}

#Preview {
    VStack(spacing: 8) {
        HStack(spacing: 4) {
            TagView(text: "work", isSelected: true)
            TagView(text: "private", isSelected: false)
            TagView(text: "health", isSelected: true)
        }

        HStack(spacing: 4) {
            TagView(text: "movie", isSelected: false)
            TagView(text: "obsidian", isSelected: true)
        }
    }
    .padding()
}
