//
//  ColumnRow.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

/// Mirrors .tdg-row in docs/design; change the design system first.
enum ColumnRow {
    static let iconWidth: CGFloat = 20
    static let spacing: CGFloat = 10
    static let padding: CGFloat = 10
    static let verticalInset: CGFloat = 1
    static let nameInset = padding + iconWidth + spacing

    #if os(macOS)
        static let minHeight: CGFloat = 32
    #else
        static let minHeight: CGFloat = 44
    #endif
}

extension View {
    func columnRow(fill: Color = .clear) -> some View {
        self
            .font(.body)
            .padding(.horizontal, ColumnRow.padding)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: ColumnRow.minHeight, alignment: .leading)
            .background(fill, in: .rect(cornerRadius: 6))
            .contentShape(.rect(cornerRadius: 6))
    }
}
