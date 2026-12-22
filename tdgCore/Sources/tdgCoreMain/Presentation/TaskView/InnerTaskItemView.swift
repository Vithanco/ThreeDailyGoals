//
//  InnerTaskItemView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 05/08/2025.
//

import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import tdgCoreWidget

extension Array {
    public func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

public struct InnerTaskItemView: View {
    @Bindable var item: TaskItem
    let allTags: [String]
    @State private var localBuildTag: String
    private let tagDraft: Binding<String>?
    @State var showAttachmentImporter: Bool
    @Environment(\.modelContext) private var modelContext
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper
    let showAttachmentImport: Bool
    let isPlain: Bool
    @Environment(\.colorScheme) var colorScheme
    @FocusState private var isTitleFocused: Bool
    @State private var isEnhancing = false
    @State private var enhancer: WebPageEnhancer?

    // Photo picker state
    @State private var showPhotosPicker = false
    @State private var selectedPhotosItems: [PhotosPickerItem] = []
    #if os(iOS)
        @State private var showCamera = false
    #endif

    public init(
        item: TaskItem, allTags: [String], buildTag: String = "", tagDraft: Binding<String>? = nil,
        showAttachmentImporter: Bool = false, showAttachmentImport: Bool, isPlain: Bool = false
    ) {
        self.item = item
        self.allTags = allTags
        self._localBuildTag = State(initialValue: buildTag)
        self.tagDraft = tagDraft
        self.showAttachmentImporter = showAttachmentImporter
        self.showAttachmentImport = showAttachmentImport
        self.isPlain = isPlain
        _enhancer = State(initialValue: WebPageEnhancer())
    }

    /// A caller's draft outlives this view, e.g. when folding an iPhone rebuilds the layout
    private var buildTag: Binding<String> {
        tagDraft ?? $localBuildTag
    }

    @ViewBuilder
    private var attachmentButton: some View {
        let title: LocalizedStringKey = isPlain ? "Attachment" : "Add Attachment"
        let systemImage = isPlain ? imgAdd : imgAddAttachment
        #if os(iOS)
            PhotoAttachmentMenu(
                showPhotosPicker: $showPhotosPicker,
                showCamera: $showCamera,
                showFileImporter: $showAttachmentImporter,
                title: title,
                systemImage: systemImage
            )
        #else
            PhotoAttachmentMenu(
                showPhotosPicker: $showPhotosPicker,
                showFileImporter: $showAttachmentImporter,
                title: title,
                systemImage: systemImage
            )
        #endif
    }

    @ViewBuilder
    private func linkActions(_ link: URL) -> some View {
        Button(action: {
            Task {
                await enhanceURL(link)
            }
        }) {
            if isEnhancing {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: imgSparkles)
                    .imageScale(.medium)
                    .foregroundStyle(Color.neutralIcon)
            }
        }
        .help("Extract title and description from webpage")
        .accessibilityLabel("Extract title and description from webpage")
        .disabled(isEnhancing)

        Link("Open", destination: link)
    }

    @ViewBuilder
    private var fields: some View {
        if isPlain {
            PlainTaskFields(
                item: item,
                allTags: allTags,
                tagDraft: buildTag,
                onDeleteAttachment: deleteAttachment,
                onOpenCalendar: openCalendar,
                linkActions: linkActions,
                attachmentMenu: { attachmentButton }
            )
        } else {
            card
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header section
            HStack {
                item.state.section.asText

                Text("Task").font(.title)

                // Energy-Effort Matrix quadrant selector
                EnergyEffortQuadrantSelector(task: item)
                    .padding(.leading, 8)

                Spacer()
            }
            .padding(.bottom, 8)

            // Main content section with proper spacing
            VStack(alignment: .leading, spacing: 12) {
                // Title field
                LabeledContent {
                    TextField("titleField", text: $item.title)
                        .accessibilityIdentifier("titleField")
                        .bold()
                        .frame(idealHeight: 13)
                        .textFieldStyle(.roundedBorder)
                        .focused($isTitleFocused)
                } label: {
                    Text("Title:").bold().foregroundStyle(Color.secondary)
                }

                // Details field
                VStack(alignment: .leading, spacing: 4) {
                    Text("Details:").bold().foregroundStyle(Color.secondary)
                    TextEditor(text: $item.details)
                        .frame(minHeight: 90, maxHeight: 450)  // 3x to 15x height (30 * 3 = 90, 30 * 15 = 450)
                        .padding(8)
                        .background(Color(.secondarySystemFill))
                        .cornerRadius(8)
                        .allowsHitTesting(true)
                }

                // URL field
                LabeledContent {
                    HStack {
                        TextField("URL", text: $item.url, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .frame(idealHeight: 30)
                            .frame(minHeight: 30)

                        if let link = URL(string: item.url), !item.url.isEmpty {
                            linkActions(link)
                        }
                    }
                } label: {
                    Text("URL:").bold().foregroundStyle(Color.secondary)
                }

                // Due date field
                LabeledContent {
                    DatePickerNullable(
                        selected: $item.due, defaultDate: timeProviderWrapper.timeProvider.getDate(inDays: 7))
                } label: {
                    Text("Due Date:").bold().foregroundStyle(Color.secondary)
                }

                // Calendar event link (if scheduled)
                if item.eventId != nil {
                    LabeledContent {
                        Button(action: openCalendar) {
                            HStack {
                                Image(systemName: imgCalendarBadgePlus)
                                    .foregroundStyle(Color.neutralIcon)
                                Text("View in Calendar")
                            }
                        }
                        .buttonStyle(.bordered)
                    } label: {
                        Text("Calendar:").bold().foregroundStyle(Color.secondary)
                    }
                }
            }

            // Attachments section
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Attachments")
                            .font(.caption.weight(.semibold))
                            .textCase(.uppercase)
                            .foregroundStyle(Color.neutral500)
                        Spacer()
                        if showAttachmentImport {
                            attachmentButton
                        }
                    }

                    let atts = item.attachments ?? []
                    if atts.isEmpty {
                        Text("No attachments yet").foregroundStyle(.secondary)
                            .accessibilityIdentifier("noAttachmentsMessage")
                    } else {
                        ForEach(atts) { att in
                            AttachmentRow(
                                attachment: att,
                                onDelete: showAttachmentImport
                                    ? {
                                        deleteAttachment(att)
                                    } : nil
                            )
                        }
                    }
                }
            }
            .accessibilityIdentifier("attachmentsGroupBox")

            // Labels section
            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tags")
                        .font(.caption.weight(.semibold))
                        .textCase(.uppercase)
                        .foregroundStyle(Color.neutral500)
                    HStack {
                        Text("Add new Label:")
                        TextField("Tag Me", text: buildTag)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit({
                                item.addTag(buildTag.wrappedValue)
                            })
                    }
                    ScrollView {
                        TagToggles(item: item, tags: allTags.sorted())
                    }
                    .frame(maxHeight: 120)
                }
            }
        }
        .onAppear {
            isTitleFocused = true
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.cardFill)
                .shadow(
                    color: colorScheme == .dark ? .black.opacity(0.3) : .black.opacity(0.08),
                    radius: colorScheme == .dark ? 8 : 6,
                    x: 0,
                    y: colorScheme == .dark ? 4 : 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.cardBorder, lineWidth: 1)
        )
    }

    public var body: some View {
        fields
        .fileImporter(
            isPresented: $showAttachmentImporter,
            allowedContentTypes: [.item],  // anything
            allowsMultipleSelection: true
        ) { result in
            guard case .success(let urls) = result else { return }

            for url in urls {
                // Start accessing the security-scoped resource
                let accessing = url.startAccessingSecurityScopedResource()
                defer {
                    if accessing {
                        url.stopAccessingSecurityScopedResource()
                    }
                }

                do {
                    let type =
                        try url.resourceValues(forKeys: [.contentTypeKey]).contentType
                        ?? UTType(filenameExtension: url.pathExtension) ?? .data
                    let attachment = try addAttachment(
                        fileURL: url,
                        type: type,
                        to: item,
                        sortIndex: (item.attachments ?? []).count,
                        in: modelContext
                    )
                    // Add a comment about the attachment
                    item.addComment(text: "Added attachment: \(attachment.filename)", icon: imgAttachment)
                } catch {
                    // TODO: surface an error toast if you have one
                    print("Add attachment failed:", error)
                }
            }
        }
        .photosPicker(
            isPresented: $showPhotosPicker,
            selection: $selectedPhotosItems,
            matching: .images,
            photoLibrary: .shared()
        )
        .onChange(of: selectedPhotosItems) { oldValue, newValue in
            Task {
                await handlePhotosSelection(newValue)
                selectedPhotosItems = []  // Reset after processing
            }
        }
        #if os(iOS)
            .sheet(isPresented: $showCamera) {
                CameraPickerView { image in
                    handleCapturedImage(image)
                }
                .ignoresSafeArea()
            }
        #endif
    }

    private func deleteAttachment(_ attachment: Attachment) {
        let filename = attachment.filename

        // Remove the attachment from the task
        item.attachments?.removeAll { $0.id == attachment.id }

        // Purge attachment data to free storage before deleting
        try? attachment.purge(in: modelContext)

        // Delete the attachment from the model context
        modelContext.delete(attachment)

        // Add a comment about the deletion
        item.addComment(text: "Removed attachment: \(filename)", icon: imgAttachment)

        // Save the changes
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete attachment: \(error)")
        }
    }

    private func enhanceURL(_ url: URL) async {
        guard let enhancer = enhancer else { return }

        isEnhancing = true

        // Use AI if available, otherwise just basic metadata
        let useAI = enhancer.hasAI
        let (formattedTitle, description) = await enhancer.enhance(
            url: url,
            currentTitle: item.title,
            useAI: useAI
        )

        // Update title if empty or default
        if item.isTitleEmpty || item.title.lowercased() == "read" {
            item.title = formattedTitle
        }

        // Add description to details
        if let desc = description {
            if item.isDetailsEmpty {
                item.details = desc
            } else {
                // Append below existing text
                item.details += "\n\n" + desc
            }
        }

        isEnhancing = false
    }

    // MARK: - Photo Handling

    private func handlePhotosSelection(_ items: [PhotosPickerItem]) async {
        for (index, item) in items.enumerated() {
            do {
                guard let data = try await item.loadImageData() else { continue }

                // Create a temporary file to save the image
                let tempDir = FileManager.default.temporaryDirectory
                let filename = "photo_\(Date().timeIntervalSince1970)_\(index).jpg"
                let tempURL = tempDir.appendingPathComponent(filename)

                try data.write(to: tempURL)

                // Add as attachment
                let attachment = try addAttachment(
                    fileURL: tempURL,
                    type: .jpeg,
                    to: self.item,
                    sortIndex: (self.item.attachments ?? []).count,
                    in: modelContext
                )

                // Add a comment about the attachment
                self.item.addComment(text: "Added photo: \(attachment.filename)", icon: imgAttachment)

                // Clean up temp file
                try? FileManager.default.removeItem(at: tempURL)
            } catch {
                print("Failed to add photo: \(error)")
            }
        }
    }

    #if os(iOS)
        private func handleCapturedImage(_ image: UIImage) {
            guard let data = image.jpegData(compressionQuality: 0.8) else {
                print("Failed to convert captured image to JPEG")
                return
            }

            // Create a temporary file to save the image
            let tempDir = FileManager.default.temporaryDirectory
            let filename = "camera_\(Date().timeIntervalSince1970).jpg"
            let tempURL = tempDir.appendingPathComponent(filename)

            do {
                try data.write(to: tempURL)

                // Add as attachment
                let attachment = try addAttachment(
                    fileURL: tempURL,
                    type: .jpeg,
                    to: item,
                    sortIndex: (item.attachments ?? []).count,
                    in: modelContext
                )

                // Add a comment about the attachment
                item.addComment(text: "Added photo from camera: \(attachment.filename)", icon: imgAttachment)

                // Clean up temp file
                try? FileManager.default.removeItem(at: tempURL)
            } catch {
                print("Failed to add captured photo: \(error)")
            }
        }
    #endif

    // MARK: - Calendar Integration

    private func openCalendar() {
        #if os(iOS)
            // On iOS, use the calshow URL scheme to open Calendar app
            // Open to today's date - we can't open to a specific event without the date
            let now = Date()
            let interval = now.timeIntervalSinceReferenceDate
            if let url = URL(string: "calshow:\(interval)") {
                UIApplication.shared.open(url)
            }
        #elseif os(macOS)
            // On macOS, open the Calendar app
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
        #endif
    }
}

// MARK: - Energy-Effort Matrix Quadrant Selector

/// Interactive quadrant selector for the task detail view
/// Shows current quadrant and allows clicking to change it
struct EnergyEffortQuadrantSelector: View {
    @Bindable var task: TaskItem
    var showsName = false
    @State private var showQuadrantPicker = false

    var body: some View {
        let quadrant = EnergyEffortQuadrant.from(task: task)

        Button(action: {
            showQuadrantPicker = true
        }) {
            HStack {
                EnergyEffortGrid(quadrant: quadrant)
                if showsName {
                    Text(quadrant?.name ?? "Not sorted yet")
                        .foregroundStyle(quadrant == nil ? Color.secondary : Color.primary)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("Click to set Energy-Effort Matrix quadrant")
        .popover(isPresented: $showQuadrantPicker) {
            QuadrantPickerView(task: task, isPresented: $showQuadrantPicker)
        }
    }
}

/// Popover view for selecting quadrant
private struct QuadrantPickerView: View {
    @Bindable var task: TaskItem
    @Binding var isPresented: Bool

    private let quadrantSize: CGFloat = 70

    var body: some View {
        VStack(spacing: 12) {
            Text("Select Energy-Effort Quadrant")
                .font(.headline)
                .padding(.top, 8)

            // Grid with distributed axis labels
            VStack(spacing: 4) {
                // Top label: Big Task
                VStack(spacing: 0) {
                    Text("Big")
                    Text("Task")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    // Left label: High Energy
                    VStack(spacing: 0) {
                        Text("High")
                        Text("Energy")
                    }
                    .font(.caption)
                    .frame(width: 50)
                    .foregroundStyle(.secondary)

                    // Interactive 2x2 grid (flipped: vertical=task size, horizontal=energy)
                    VStack(spacing: 2) {
                        // Top row: big tasks (high-energy -> low-energy)
                        HStack(spacing: 2) {
                            // Top-Left: highEnergyBigTask (high-energy, big-task) = Deep Work
                            QuadrantButton(
                                quadrant: .highEnergyBigTask,
                                size: quadrantSize,
                                task: task,
                                isPresented: $isPresented
                            )
                            // Top-Right: lowEnergyBigTask (low-energy, big-task) = Steady Progress
                            QuadrantButton(
                                quadrant: .lowEnergyBigTask,
                                size: quadrantSize,
                                task: task,
                                isPresented: $isPresented
                            )
                        }
                        // Bottom row: small tasks (high-energy -> low-energy)
                        HStack(spacing: 2) {
                            // Bottom-Left: highEnergySmallTask (high-energy, small-task) = Sprint Tasks
                            QuadrantButton(
                                quadrant: .highEnergySmallTask,
                                size: quadrantSize,
                                task: task,
                                isPresented: $isPresented
                            )
                            // Bottom-Right: lowEnergySmallTask (low-energy, small-task) = Easy Wins
                            QuadrantButton(
                                quadrant: .lowEnergySmallTask,
                                size: quadrantSize,
                                task: task,
                                isPresented: $isPresented
                            )
                        }
                    }

                    // Right label: Low Energy
                    VStack(spacing: 0) {
                        Text("Low")
                        Text("Energy")
                    }
                    .font(.caption)
                    .frame(width: 50)
                    .foregroundStyle(.secondary)
                }

                // Bottom label: Small Task
                VStack(spacing: 0) {
                    Text("Small")
                    Text("Task")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Divider()

            // Clear button
            Button(
                role: .destructive,
                action: {
                    task.clearEnergyEffortTags()
                    isPresented = false
                }
            ) {
                Label("Clear Matrix Tags", systemImage: "xmark.circle")
            }
            .padding(.bottom, 8)
        }
        .padding()
        .frame(minWidth: 280)
    }
}

/// Individual quadrant button in picker
private struct QuadrantButton: View {
    let quadrant: EnergyEffortQuadrant
    let size: CGFloat
    @Bindable var task: TaskItem
    @Binding var isPresented: Bool

    private var isSelected: Bool {
        EnergyEffortQuadrant.from(task: task) == quadrant
    }

    var body: some View {
        Button(action: {
            task.applyEnergyEffortQuadrant(quadrant)
            isPresented = false
        }) {
            VStack(spacing: 4) {
                Image(systemName: quadrant.icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.onSelected : Color.neutralIcon)
                    // VoiceOver reads the Easy Wins checkmark as "selected"
                    .accessibilityHidden(true)
                Text(quadrant.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isSelected ? Color.onSelected : Color.primary)
            }
            .frame(width: size, height: size)
            .background(isSelected ? Color.selectedFill : Color.neutralFill)
            .clipShape(.rect(cornerRadius: 4))
        }
        .buttonStyle(.plain)
        .help(quadrant.description)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
