//
//  SimpleListView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 06/03/2024.
//

import SwiftUI
import tdgCoreMain

private struct ColumnListTitle: View {
    let section: TaskSection
    let iconColor: Color
    let id: String

    var body: some View {
        HStack(spacing: ColumnRow.spacing) {
            Image(systemName: section.image)
                .foregroundStyle(iconColor)
                .frame(width: ColumnRow.iconWidth)
                .accessibilityHidden(true)
            Text(section.text)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("ListView" + id)
        }
        .fontWeight(.semibold)
        .columnRow()
    }
}

private struct ColumnListHint: View {
    let text: String

    var body: some View {
        Text(text)
            .foregroundStyle(Color.secondary)
            .padding(.leading, ColumnRow.nameInset - ColumnRow.padding)
            .columnRow()
    }
}

struct SimpleListView: View {
    let iconColor: Color
    let itemList: [TaskItem]
    let headers: [ListHeader]
    let showHeaders: Bool
    let section: TaskSection
    let id: String
    var emptyText: LocalizedStringKey = "(No items found)"
    var hint: String?
    var showsTitle = true
    var enableNavigation = true
    var onContentHeightChange: ((CGFloat) -> Void)?
    @Environment(\.usesColumnLayout) private var usesColumnLayout
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    var body: some View {
        if usesColumnLayout {
            columnList
        } else {
            cardList
        }
    }

    @ViewBuilder
    private func columnRows(isMeasuring: Bool = false) -> some View {
        if showsTitle {
            ColumnListTitle(section: section, iconColor: iconColor, id: id)
        }
        if itemList.isEmpty, hint == nil {
            Text(emptyText)
                .foregroundStyle(Color.secondary)
                .columnRow()
        }
        ForEach(headers) { header in
            let tasks = header.filter(items: itemList, timeProvider: timeProviderWrapper.timeProvider)
            if showHeaders, !tasks.isEmpty {
                Text("Last updated: \(header.name)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.secondary)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, ColumnRow.padding)
                    .padding(.top, 12)
            }
            ForEach(tasks) { item in
                if enableNavigation, !isMeasuring {
                    LinkToTask(item: item)
                } else {
                    TaskAsLine(item: item)
                }
            }
        }
        if let hint {
            ColumnListHint(text: hint)
        }
    }

    private var columnList: some View {
        List {
            Group {
                columnRows()
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: ColumnRow.verticalInset, leading: 0, bottom: ColumnRow.verticalInset, trailing: 0))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        #if os(macOS)
            // Lists on the Mac indent their rows; without it, icons share an edge with the rows outside the list
            .padding(.horizontal, -8)
        #endif
        .background(alignment: .top) {
            if let onContentHeightChange {
                // Measured outside the list: it never reports less height than it got, so it couldn't shrink
                VStack(spacing: 2 * ColumnRow.verticalInset) {
                    columnRows(isMeasuring: true)
                }
                .padding(.vertical, ColumnRow.verticalInset)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self, of: \.size.height, action: onContentHeightChange)
                .hidden()
            }
        }
        .accessibilityIdentifier("scrollView_\(id)")
    }

    private var cardList: some View {
        List {
            Section(
                header: VStack(alignment: .leading) {
                    HStack(spacing: 8) {
                        Image(systemName: section.image)
                            .font(.body.weight(.medium))
                            .foregroundStyle(iconColor)
                            .frame(width: 20, height: 20)

                        section.asText
                            .foregroundStyle(Color.primary)
                            .font(.subheadline.weight(.semibold))
                            .accessibilityIdentifier("ListView" + id)

                        if !itemList.isEmpty {
                            Text("\(itemList.count)")
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(Color.secondary)
                        }
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            ) {
                if itemList.isEmpty {
                    Text(emptyText)
                        .foregroundStyle(Color.secondary)
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .padding(.vertical, 20)
                } else {
                    ForEach(headers) { header in
                        let partialList = header.filter(items: itemList, timeProvider: timeProviderWrapper.timeProvider)
                        if partialList.count > 0 {
                            if showHeaders {
                                HStack(spacing: 8) {
                                    Image(systemName: section.image)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(iconColor)
                                        .frame(width: 16, height: 16)

                                    header.asText
                                        .foregroundStyle(Color.primary)
                                        .font(.footnote.weight(.medium))
                                        .listRowSeparator(.hidden)
                                }
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                            ForEach(partialList) { item in
                                if enableNavigation {
                                    LinkToTask(item: item)
                                        .listRowSeparator(.hidden)
                                        .listRowBackground(Color.clear)
                                        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                                } else {
                                    TaskAsLine(item: item)
                                        .listRowSeparator(.hidden)
                                        .listRowBackground(Color.clear)
                                        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                                }
                            }
                        }
                    }
                    if itemList.count > 10 {
                        HStack(spacing: 8) {
                            Image(systemName: section.image)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(iconColor)
                                .frame(width: 16, height: 16)
                            Text("\(itemList.count) tasks").font(.callout).foregroundStyle(Color.secondary)
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .listRowSeparator(.hidden)
        .background(Color.clear)
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentSize.height + $0.contentInsets.top + $0.contentInsets.bottom
        } action: { _, height in
            onContentHeightChange?(height)
        }
        .accessibilityIdentifier("scrollView_\(id)")
    }

}
//
//#Preview {
//    return SimpleListView(
//        itemList: dummy.dataManager.list(which: .dead),
//        headers: ListHeader.defaultListHeaders,
//        showHeaders: true,
//        section: secGraveyard,
//        id: "yeah"
//    )
//}
