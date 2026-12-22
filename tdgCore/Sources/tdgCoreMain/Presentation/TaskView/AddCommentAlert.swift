//
//  AddCommentAlert.swift
//  Three Daily Goals
//

import SwiftUI

private struct AddCommentAlert: ViewModifier {
    let item: TaskItem
    @Binding var isPresented: Bool
    @State private var newComment = ""

    func body(content: Content) -> some View {
        content.alert("Add Comment", isPresented: $isPresented) {
            TextField("Comment", text: $newComment)
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                let text = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                item.addComment(text: text)
                newComment = ""
            }
        } message: {
            Text("Add a comment to the history of this task")
        }
    }
}

extension View {
    func addCommentAlert(for item: TaskItem, isPresented: Binding<Bool>) -> some View {
        modifier(AddCommentAlert(item: item, isPresented: isPresented))
    }
}
