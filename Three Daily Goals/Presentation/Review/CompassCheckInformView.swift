//
//  CompassCheckInformView.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckInformView: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager

    public var body: some View {
        let agenda = compassCheckManager.agenda

        VStack(spacing: 20) {
            CompassCheckHero(
                segments: compassCheckManager.progress.segments, completed: 0, title: "Ready for a look around?",
                hint: "A few minutes now, a clear day after.")
            if !agenda.isEmpty {
                CompassCheckList {
                    ForEach(agenda) { item in
                        HStack(spacing: ColumnRow.spacing) {
                            Image(systemName: item.icon)
                                .foregroundStyle(Color.neutralIcon)
                                .frame(width: ColumnRow.iconWidth)
                                .accessibilityHidden(true)
                            Text(item.title)
                            Spacer()
                            Text(item.count, format: .number)
                                .monospacedDigit()
                                .foregroundStyle(Color.secondary)
                        }
                        .compassCheckRow()
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .frame(maxWidth: 480)
    }
}
