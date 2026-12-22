//
//  AllCommentsView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 13/02/2024.
//

import SwiftUI

public struct AllCommentsView: View {
    @Bindable var item: TaskItem

    @State private var presentAlert = false

    public init(item: TaskItem) {
        self.item = item
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with Add Comment button
            HStack {
                Text("History:").bold().foregroundStyle(Color.secondary)
                Spacer()
                Button(action: { presentAlert = true }) {
                    Label("Add Comment", systemImage: imgCommentsAdd).help(
                        "Add some comment to the history of this task")
                }.accessibilityIdentifier("addCommentButton")
            }

            // Enhanced Last Updated section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: imgClockArrowCirclepath)
                        .foregroundStyle(Color.neutralIcon)
                        .font(.system(size: 14, weight: .medium))
                    Text("Last Updated")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                }
                Text(item.changed.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 22)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.neutralIcon.opacity(0.05))
            .cornerRadius(8)

            // Comments section
            if let comments = item.comments, !comments.isEmpty {
                ForEach(comments.sorted()) { comment in
                    CommentView(comment: comment)
                }
            } else {
                Text("No history yet").foregroundStyle(.secondary).italic()
            }

            // Enhanced Created section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: imgCalendarBadgePlus)
                        .foregroundStyle(Color.neutralIcon)
                        .font(.system(size: 14, weight: .medium))
                    Text("Created")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                }
                Text(item.created.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 22)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.neutralIcon.opacity(0.05))
            .cornerRadius(8)
        }
        .addCommentAlert(for: item, isPresented: $presentAlert)
    }
}

#Preview {
    AllCommentsView(item: TaskItem().addComment(text: "hello").addComment(text: "World"))
}
