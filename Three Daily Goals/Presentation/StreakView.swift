//
//  StreakView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 08/02/2024.
//

import SwiftUI
import TipKit
import tdgCoreMain

struct StreakView: View {
    @Environment(CloudPreferences.self) private var preferences

    var body: some View {
        HStack(spacing: 6) {
            if preferences.isStreakActive {
                Text("\(preferences.daysOfCompassCheck)")
                    .font(.body.weight(.semibold))
                Image(systemName: preferences.isStreakBroken ? imgStreakBroken : imgStreakActive)
                    .foregroundStyle(preferences.daysOfCompassCheck > 0 ? Color.priority : Color.secondary)
                    .font(.body.weight(.medium))
                    .frame(width: 24, height: 24)
                Text("Today:")
                    .font(.body.weight(.medium))
            } else {
                Text("Compass Check Today:")
                    .font(.body.weight(.medium))
            }

            Image(systemName: preferences.didCompassCheckToday ? imgCompassCheckDone : imgCompassCheckPending)
                .foregroundStyle(preferences.didCompassCheckToday ? Color.closed : Color.open)
                .font(.body.weight(.medium))
                .frame(width: 24, height: 24)
        }
        .popoverTip(StreakTip())
    }
}

struct FullStreakView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.hasShortHeight) private var hasShortHeight

    // Adaptive background color for streak view
    private var streakBackground: Color {
        colorScheme == .dark ? Color.neutral800 : Color.neutral50
    }

    // Adaptive border color for streak view
    private var streakBorder: Color {
        colorScheme == .dark ? Color.neutral700 : Color.neutral200
    }

    var body: some View {
        GroupBox {
            // Short screens get one row, so that all of Today's Goals stay visible below
            if hasShortHeight {
                HStack(spacing: 8) {
                    StreakView()
                    Spacer(minLength: 0)
                    StartCompassCheckButton(iconOnly: true)
                    NewTaskButton(iconOnly: true)
                }
            } else {
                VStack(spacing: 8) {
                    StreakView()
                    StartCompassCheckButton(iconOnly: false)
                    NewTaskButton(iconOnly: false)
                }
            }
        }
        .background(streakBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(streakBorder, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.02), radius: 1, x: 0, y: 1)
    }
}

private struct StartCompassCheckButton: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager
    let iconOnly: Bool

    var body: some View {
        Button(action: { compassCheckManager.startCompassCheckNow() }) {
            StreakBoxButtonLabel(
                title: "Start Compass Check Now", systemImage: imgCompassCheck, color: Color.priority,
                iconOnly: iconOnly
            )
            .help("Start Compass Check now")
        }
        .buttonStyle(.plain)
    }
}

private struct NewTaskButton: View {
    @Environment(UIStateManager.self) private var uiState
    let iconOnly: Bool

    var body: some View {
        Button(action: { uiState.addNewItem() }) {
            StreakBoxButtonLabel(title: "New Task", systemImage: imgPlus, color: Color.open, iconOnly: iconOnly)
                .help("Add a new task")
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("addTaskButton")
    }
}

private struct StreakBoxButtonLabel: View {
    let title: String
    let systemImage: String
    let color: Color
    let iconOnly: Bool

    var body: some View {
        Group {
            if iconOnly {
                Label(title, systemImage: systemImage).labelStyle(.iconOnly)
            } else {
                Label(title, systemImage: systemImage).frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(.white)
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color)
        .clipShape(.rect(cornerRadius: 6))
    }
}

#Preview {
    StreakView()
        .environment(dummyPreferences())
}
