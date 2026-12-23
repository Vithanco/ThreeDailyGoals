//
//  TagsPreferencesView.swift
//  Three Daily Goals
//

import SwiftData
import SwiftUI
import tdgCoreMain

#if os(macOS)
    struct TagsPreferencesView: View {
        @Query private var tasks: [TaskItem]

        var body: some View {
            TagBrowser(usage: tasks.tagUsage)
        }
    }

    /// Separate from the query, so that selecting a tag doesn't count all tags again
    private struct TagBrowser: View {
        let usage: [TagUsage]
        @State private var selectedName: String?

        var body: some View {
            HStack(spacing: 0) {
                List(selection: $selectedName) {
                    TagSections(usage: usage) { TagUsageRow(tag: $0) }
                }
                .listStyle(.sidebar)
                // The sidebar's grey would continue behind the settings tabs
                .scrollContentBackground(.hidden)
                .frame(width: 200)
                Divider()
                Group {
                    if let tag = usage.first(where: { $0.name == selectedName }) {
                        TagEditor(tag: tag) { selectedName = $0 }
                            .id(tag.name)
                    } else {
                        Text("Pick a tag to rename or delete it.")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
#else
    struct TagsPreferencesView: View {
        @Query private var tasks: [TaskItem]

        var body: some View {
            Form {
                TagSections(usage: tasks.tagUsage) { tag in
                    if tag.isBuiltIn {
                        TagUsageRow(tag: tag)
                    } else {
                        NavigationLink(value: tag) { TagUsageRow(tag: tag) }
                    }
                }
            }
        }
    }
#endif

private struct TagSections<Row: View>: View {
    let usage: [TagUsage]
    @ViewBuilder let row: (TagUsage) -> Row

    var body: some View {
        let own = usage.filter { !$0.isBuiltIn }

        if !own.isEmpty {
            Section("Your tags") {
                ForEach(own) { row($0).tag($0.name) }
            }
        }
        Section {
            ForEach(usage.filter(\.isBuiltIn)) { row($0).tag($0.name) }
        } header: {
            Text("Built in")
        } footer: {
            #if os(iOS)
                SettingsFooter("These come with the app, so they can't be changed.")
            #endif
        }
    }
}

private struct TagUsageRow: View {
    let tag: TagUsage

    var body: some View {
        LabeledContent(tag.name) {
            Text(tag.total, format: .number).monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(tag.name), ^[\(tag.total) task](inflect: true)"))
    }
}

#Preview {
    let appComponents = setupApp(isTesting: true)
    TagsPreferencesView()
        .modelContainer(appComponents.modelContainer)
        .environment(appComponents.preferences)
        .environment(appComponents.dataManager)
}
