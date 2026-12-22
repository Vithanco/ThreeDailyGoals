//
//  PlainTaskFields.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreWidget

/// See "Window Layout" in docs/design/README.md; change the design system first.
struct PlainTaskFields<LinkActions: View, AttachmentMenu: View>: View {
    @Bindable var item: TaskItem
    let allTags: [String]
    let tagDraft: Binding<String>
    let onDeleteAttachment: (Attachment) -> Void
    let onOpenCalendar: () -> Void
    @ViewBuilder let linkActions: (URL) -> LinkActions
    @ViewBuilder let attachmentMenu: () -> AttachmentMenu

    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper
    @FocusState private var focus: Field?
    @State private var isAddingLink = false
    @State private var isEditingTags = false
    @State private var isAddingComment = false

    private enum Field {
        case title, link, tag
    }

    private var title: Binding<String> {
        Binding(
            get: { item.isTitleEmpty ? "" : item.title },
            set: { newValue in
                let line = newValue.replacing("\n", with: "")
                let title = line.isEmpty ? emptyTaskTitle : line
                if title != item.title { item.title = title }
            }
        )
    }

    private var details: Binding<String> {
        Binding(
            get: { item.isDetailsEmpty ? "" : item.details },
            set: { newValue in
                let details = newValue.isEmpty ? emptyTaskDetails : newValue
                if details != item.details { item.details = details }
            }
        )
    }

    private var showsLink: Bool { isAddingLink || !item.url.isEmpty }

    private var isDueSoon: Bool {
        item.isOpenOrPriority && item.isDueSoon(timeProvider: timeProviderWrapper.timeProvider)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("What do you need to do?", text: title, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.title2.weight(.semibold))
                .focused($focus, equals: .title)
                .accessibilityIdentifier("titleField")

            GrowingTextEditor(prompt: "Add details", text: details)

            Divider()
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 24, verticalSpacing: 12) {
                GridRow {
                    label("Due")
                    dueDate
                }
                GridRow {
                    label("Energy")
                    EnergyEffortQuadrantSelector(task: item, showsName: true)
                }
                GridRow {
                    label("Tags")
                    tags
                }
                if showsLink {
                    GridRow {
                        label("Link")
                        link
                    }
                }
                if item.eventId != nil {
                    GridRow {
                        label("Calendar")
                        Button("View in Calendar", action: onOpenCalendar)
                    }
                }
            }
            .padding(.vertical, 4)
            Divider()

            ForEach(item.attachments ?? []) { attachment in
                AttachmentRow(attachment: attachment, onDelete: { onDeleteAttachment(attachment) })
            }

            HStack(spacing: 8) {
                if !showsLink {
                    Button("Link", systemImage: imgAdd) {
                        isAddingLink = true
                        focus = .link
                    }
                    .keyboardShortcut("l", modifiers: [.command, .shift])
                    .help("Add a link to this task")
                    .accessibilityIdentifier("addLinkButton")
                }
                attachmentMenu().fixedSize()
                Button("Comment", systemImage: imgAdd) { isAddingComment = true }
                    .keyboardShortcut("k", modifiers: [.command, .shift])
                    .help("Add a comment to the history of this task")
                    .accessibilityIdentifier("addCommentButton")
            }
            .buttonStyle(.bordered)

            PlainTaskHistory(item: item)
                .padding(.top, 12)
        }
        .onAppear {
            if item.isTitleEmpty { focus = .title }
            // A half-typed tag survives the layout being rebuilt, so its field has to come back too
            isEditingTags = !tagDraft.wrappedValue.isEmpty
        }
        .addCommentAlert(for: item, isPresented: $isAddingComment)
    }

    private func label(_ text: LocalizedStringKey) -> some View {
        Text(text).foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var dueDate: some View {
        if let due = item.due {
            HStack {
                DatePickerNullable(selected: $item.due, defaultDate: due)
                    .labelsHidden()
                    .fixedSize()
                if isDueSoon {
                    Text(timeProviderWrapper.timeProvider.timeRemaining(for: due))
                        .foregroundStyle(Color.dueSoon)
                }
            }
        } else {
            Button("Add a date") {
                item.due = timeProviderWrapper.timeProvider.getDate(inDays: 7)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.secondary)
            .keyboardShortcut("d", modifiers: [.command, .shift])
            .accessibilityIdentifier("addDueDateButton")
        }
    }

    private var tags: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isEditingTags {
                HStack {
                    TextField("New tag", text: tagDraft)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 200)
                        .focused($focus, equals: .tag)
                        .onSubmit(addTag)
                    Button("Done") {
                        addTag()
                        isEditingTags = false
                    }
                    .accessibilityIdentifier("doneEditingTagsButton")
                }
                TagToggles(item: item, tags: selectableTags)
            } else {
                let ownTags = TaskFilter.selectableTags(in: [item])
                FlowLayout(spacing: 8, runSpacing: 8) {
                    ForEach(ownTags, id: \.self) { tag in
                        TagView(text: tag, onTap: editTags)
                    }
                    Button(ownTags.isEmpty ? "Add tags" : "Edit", action: editTags)
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.secondary)
                        .keyboardShortcut("t", modifiers: [.command, .shift])
                        .help("Change the tags of this task")
                        .accessibilityLabel(ownTags.isEmpty ? "Add tags" : "Edit tags")
                        .accessibilityIdentifier("editTagsButton")
                }
            }
        }
    }

    private var link: some View {
        HStack {
            TextField("https://", text: $item.url)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .link)
            if !item.url.isEmpty, let url = URL(string: item.url) {
                linkActions(url)
            }
        }
    }

    private var selectableTags: [String] {
        Set(allTags).union(item.tags).subtracting(EnergyEffortQuadrant.allTags).sorted()
    }

    private func editTags() {
        isEditingTags = true
        focus = .tag
    }

    private func addTag() {
        let tag = tagDraft.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tag.isEmpty { item.addTag(tag) }
        tagDraft.wrappedValue = ""
    }
}

/// As tall as its text. A plain TextEditor would scroll inside the scrolling details,
/// and a vertical TextField submits on Return instead of starting a new line.
private struct GrowingTextEditor: View {
    let prompt: LocalizedStringKey
    @Binding var text: String

    #if os(macOS)
        private static let inset = EdgeInsets(top: 0, leading: 5, bottom: 0, trailing: 5)
    #else
        private static let inset = EdgeInsets(top: 8, leading: 5, bottom: 8, trailing: 5)
    #endif

    var body: some View {
        // The extra line keeps the text from jumping while a new line is typed
        Text(text + "\n")
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .topLeading)
            .hidden()
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text(prompt).foregroundStyle(.secondary).allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .padding(Self.inset)
            .overlay {
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .scrollDisabled(true)
                    .accessibilityLabel("Details")
                    .accessibilityIdentifier("detailsField")
            }
            // Lines the text up with the title above
            .padding(.leading, -Self.inset.leading)
            .padding(.trailing, -Self.inset.trailing)
            .font(.body)
    }
}

private struct PlainTaskHistory: View {
    let item: TaskItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach((item.comments ?? []).sorted()) { comment in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: comment.icon ?? imgStateChange)
                        .foregroundStyle(Color.neutralIcon)
                        .opacity(comment.icon == nil ? 0 : 1)
                        .frame(width: 20)
                        .accessibilityHidden(true)
                    Text(comment.text)
                    Spacer()
                    Text(comment.created, format: stdOnlyDateFormat)
                        .foregroundStyle(.secondary)
                }
            }
            Text(
                "Updated \(item.changed.formatted(date: .abbreviated, time: .shortened)), created \(item.created.formatted(date: .abbreviated, time: .omitted))"
            )
            .foregroundStyle(.secondary)
        }
        .font(.callout)
    }
}
