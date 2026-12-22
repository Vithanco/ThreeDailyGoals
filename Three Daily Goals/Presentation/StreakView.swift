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
                .foregroundStyle(preferences.didCompassCheckToday ? Color.closed : Color.neutralIcon)
                .font(.body.weight(.medium))
                .frame(width: 24, height: 24)
        }
        .popoverTip(StreakTip())
    }
}

struct FullStreakView: View {
    @Environment(\.hasShortHeight) private var hasShortHeight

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
        .background(Color.cardFill)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.cardBorder, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.02), radius: 1, x: 0, y: 1)
    }
}

extension LocalizedStringKey {
    static func daysInARow(_ days: Int) -> LocalizedStringKey {
        "^[\(days) day](inflect: true) in a row"
    }
}

struct SidebarStreakView: View {
    @Environment(CloudPreferences.self) private var preferences

    private var streakText: LocalizedStringKey {
        guard preferences.isStreakActive else { return "Compass Check" }
        let days = preferences.daysOfCompassCheck
        return days == 0 ? "No streak yet" : .daysInARow(days)
    }

    private var streakIcon: String {
        preferences.isStreakActive ? imgStreakActive : imgCompassCheck
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: ColumnRow.spacing) {
                Image(systemName: streakIcon)
                    .foregroundStyle(
                        preferences.isStreakActive && preferences.daysOfCompassCheck > 0
                            ? Color.priority : Color.neutralIcon
                    )
                    .frame(width: ColumnRow.iconWidth)
                    .accessibilityHidden(true)
                Text(streakText)
                Spacer()
                if preferences.didCompassCheckToday {
                    Label("Checked", systemImage: imgCompassCheckDone)
                        .labelStyle(CheckedLabelStyle())
                        .help("Today's Compass Check is done")
                }
            }
            .columnRow()
            .popoverTip(StreakTip())

            if !preferences.didCompassCheckToday {
                StartCompassCheckButton(title: "Start Compass Check", iconOnly: false)
                    #if os(macOS)
                        .popoverTip(CompassCheckTip())
                    #endif
            }
        }
    }
}

private struct CheckedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(Color.closed)
            configuration.title.foregroundStyle(Color.secondary)
        }
    }
}

private struct StartCompassCheckButton: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager
    @Environment(CloudPreferences.self) private var preferences
    var title = "Start Compass Check Now"
    let iconOnly: Bool

    var body: some View {
        Button(action: { compassCheckManager.startCompassCheckNow() }) {
            StreakBoxButtonLabel(
                title: title, systemImage: imgCompassCheck,
                isProminent: !preferences.didCompassCheckToday, iconOnly: iconOnly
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
            StreakBoxButtonLabel(title: "New Task", systemImage: imgPlus, isProminent: false, iconOnly: iconOnly)
                .help("Add a new task")
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("addTaskButton")
    }
}

private struct StreakBoxButtonLabel: View {
    let title: String
    let systemImage: String
    let isProminent: Bool
    let iconOnly: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var background: Color {
        if isProminent { return .priority }
        return colorScheme == .dark ? .neutral800 : .white
    }

    private var border: Color {
        if isProminent { return .clear }
        return colorScheme == .dark ? .neutral500 : .neutral600
    }

    var body: some View {
        Group {
            if iconOnly {
                Label(title, systemImage: systemImage).labelStyle(.iconOnly)
            } else {
                Label(title, systemImage: systemImage).frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(isProminent ? Color.onPriority : Color.primary)
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(background, in: .rect(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(border, lineWidth: 1))
        .contentShape(.rect(cornerRadius: 6))
    }
}

#Preview {
    StreakView()
        .environment(dummyPreferences())
}
