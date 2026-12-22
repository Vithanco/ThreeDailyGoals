//
//  CompassCheckStepLayout.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct CompassCheckStepLayout<Content: View>: View {
    let title: LocalizedStringKey
    let hint: LocalizedStringKey
    var maxWidth: CGFloat = 520
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(hint)
                    .foregroundStyle(Color.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            content()
        }
        .frame(maxWidth: maxWidth)
    }
}

struct CompassCheckHero: View {
    let segments: Int
    let completed: Int
    let title: LocalizedStringKey
    let hint: LocalizedStringKey
    @Environment(CloudPreferences.self) private var preferences
    @Environment(\.hasShortHeight) private var hasShortHeight

    var body: some View {
        VStack(spacing: 6) {
            CompassDial(segments: segments, completed: completed, size: hasShortHeight ? 88 : 128)
                .padding(.bottom, 14)
            Text(title)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            Text(hint)
                .foregroundStyle(Color.secondary)
            if preferences.daysOfCompassCheck > 0 {
                Label {
                    Text(.daysInARow(preferences.daysOfCompassCheck))
                } icon: {
                    Image(systemName: imgStreakActive).foregroundStyle(Color.priority)
                }
                .fontWeight(.semibold)
                .padding(.top, 8)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
