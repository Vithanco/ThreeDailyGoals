//
//  TagFilterView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 06/09/2025.
//

import SwiftUI

public struct TagFilterView: View {
    let tags: [String]
    @Binding var selectedTags: [String]
    let isPlain: Bool
    @Environment(\.colorScheme) private var colorScheme

    public init(tags: [String], selectedTags: Binding<[String]>, isPlain: Bool = false) {
        self.tags = tags
        self._selectedTags = selectedTags
        self.isPlain = isPlain
    }

    // Adaptive background color for tag container
    private var tagContainerBackground: Color {
        colorScheme == .dark ? Color.neutral700 : Color.neutral300
    }

    public var body: some View {
        if isPlain {
            chips.padding(.horizontal, 10).clipped()
        } else {
            boxedChips
        }
    }

    private var chips: some View {
        CappedHeight(limit: 100) {
            // A scroll view takes all the height it gets, so it is only used when the tags need it
            ViewThatFits(in: .vertical) {
                TagFilterChips(tags: tags, selectedTags: $selectedTags)
                ScrollView(.vertical, showsIndicators: false) {
                    TagFilterChips(tags: tags, selectedTags: $selectedTags)
                }
            }
        }
    }

    private var boxedChips: some View {
        chips
        .padding(.horizontal, 8)
        // Scrolled chips would otherwise show in the bottom safe area, outside the box
        .clipShape(.rect(cornerRadius: 12))
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(tagContainerBackground.opacity(0.3))
                .shadow(
                    color: colorScheme == .dark ? Color.neutral800.opacity(0.3) : Color.neutral600.opacity(0.2),
                    radius: 4,
                    x: 0,
                    y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(tagContainerBackground.opacity(0.6), lineWidth: 1)
        )
    }
}

/// Unlike `.frame(maxHeight:)`, which stretches to the limit, this stays as tall as its content
private struct CappedHeight: Layout {
    let limit: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(capped(proposal)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }

    private func capped(_ proposal: ProposedViewSize) -> ProposedViewSize {
        ProposedViewSize(width: proposal.width, height: min(proposal.height ?? limit, limit))
    }
}

private struct TagFilterChips: View {
    let tags: [String]
    @Binding var selectedTags: [String]

    var body: some View {
        FlowLayout(spacing: 8, runSpacing: 8) {
            ForEach(tags.sorted(), id: \.self) { text in
                let isSelected = selectedTags.contains(text)
                TagView(
                    text: text,
                    isSelected: isSelected,
                    onTap: {
                        if let index = selectedTags.firstIndex(of: text) {
                            selectedTags.remove(at: index)
                        } else {
                            selectedTags.append(text)
                        }
                    }
                )
            }
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    @Previewable @State var selectedTags = ["work", "private"]
    let sampleTags = ["work", "private", "health", "movie", "obsidian", "3dg", "anna-lea", "vithanco"]

    TagFilterView(
        tags: sampleTags,
        selectedTags: $selectedTags
    )
    .padding()
}
