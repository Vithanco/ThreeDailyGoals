//
//  TagEditor.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain

struct TagEditor: View {
    let tag: TagUsage
    /// The tag's name after a change, or `nil` once it is deleted
    let onChange: (String?) -> Void

    var body: some View {
        Form {
            if tag.isBuiltIn {
                Section {
                    LabeledContent("Name", value: tag.name)
                } footer: {
                    SettingsFooter("This tag comes with the app, so it can't be renamed or deleted.")
                }
            } else {
                TagNameSection(tag: tag, onChange: onChange)
            }
            Section("Used by") {
                LabeledContent("Active tasks", value: tag.active, format: .number)
                LabeledContent("Closed or in the Graveyard", value: tag.finished, format: .number)
            }
            if !tag.isBuiltIn {
                DeleteTagButton(tag: tag, onDelete: { onChange(nil) })
            }
        }
        .formStyle(.grouped)
    }
}

private struct TagNameSection: View {
    @Environment(DataManager.self) private var dataManager
    let tag: TagUsage
    let onChange: (String?) -> Void
    @State private var name: String
    @State private var existingNames: Set<String> = []

    init(tag: TagUsage, onChange: @escaping (String?) -> Void) {
        self.tag = tag
        self.onChange = onChange
        _name = State(initialValue: tag.name)
    }

    var body: some View {
        let change = tag.change(to: name, existingNames: existingNames)

        Section {
            LabeledContent("Name") {
                TextField("Name", text: $name)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .autocorrectionDisabled()
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                    .onSubmit { apply(change) }
            }
            .onAppear { existingNames = dataManager.allTags }
            Button(change?.isMerge == true ? "Merge" : "Rename") { apply(change) }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(change == nil)
        } footer: {
            if let change, change.isMerge {
                SettingsFooter("“\(change.name)” already exists. Merging puts both on one tag.")
            }
        }
    }

    private func apply(_ change: TagChange?) {
        guard let change else { return }
        dataManager.exchangeTag(from: tag.name, to: change.name)
        onChange(change.name)
    }
}

private struct DeleteTagButton: View {
    @Environment(DataManager.self) private var dataManager
    let tag: TagUsage
    let onDelete: () -> Void
    @State private var isAsking = false

    var body: some View {
        Button("Delete tag…", role: .destructive) { isAsking = true }
            #if os(macOS)
                .foregroundStyle(.red)
            #endif
            .keyboardShortcut(.delete, modifiers: .command)
            .alert("Delete the tag “\(tag.name)”?", isPresented: $isAsking) {
                Button("Delete tag", role: .destructive) {
                    dataManager.delete(tag: tag.name)
                    onDelete()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("It comes off ^[\(tag.total) task](inflect: true). The tasks themselves stay.")
            }
    }
}
