//
//  CompassCheckPreferencesView.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain

extension CompassCheckManager {
    var stepsWithScreen: [any CompassCheckStep] { steps.filter { !$0.isSilent } }

    /// Without the Graveyard, which has its own place in the general settings
    var automaticSteps: [any CompassCheckStep] { steps.filter { $0.isSilent && !($0 is MoveToGraveyardStep) } }
}

struct CompassCheckPreferencesView: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager

    var body: some View {
        Form {
            CompassCheckTimeSection()
            Section {
                ForEach(compassCheckManager.stepsWithScreen, id: \.id) { step in
                    StepToggle(step: step)
                }
            } header: {
                Text("Steps")
            } footer: {
                SettingsFooter("Leave out what doesn't help you. You can always switch it on again.")
            }
            Section("Done for you") {
                ForEach(compassCheckManager.automaticSteps, id: \.id) { step in
                    StepToggle(step: step)
                }
            }
            CompassCheckHistorySection()
        }
        .formStyle(.grouped)
    }
}

private struct CompassCheckTimeSection: View {
    @Environment(CloudPreferences.self) private var preferences

    var body: some View {
        @Bindable var preferences = preferences

        Section {
            DatePicker("Time", selection: $preferences.compassCheckTime, displayedComponents: .hourAndMinute)
            Toggle("Open the check at this time", isOn: $preferences.autoCompassCheckEnabled)
            Toggle("Send a reminder", isOn: $preferences.notificationsEnabled)
        } header: {
            Text("When")
        } footer: {
            SettingsFooter("A check counts from noon to noon, so the evening before is as good as the morning.")
        }
    }
}

private struct CompassCheckHistorySection: View {
    @Environment(CloudPreferences.self) private var preferences

    var body: some View {
        Section("So far") {
            LabeledContent("Last check") {
                if preferences.hasDoneCompassCheck {
                    Text(preferences.lastCompassCheck, format: .dateTime.day().month().year().hour().minute())
                } else {
                    Text("Never")
                }
            }
            LabeledContent("Streak") {
                HStack(spacing: 6) {
                    if preferences.daysOfCompassCheck > 0 {
                        Image(systemName: imgStreakActive)
                            .foregroundStyle(Color.priority)
                            .accessibilityHidden(true)
                    }
                    Text(.streak(preferences.daysOfCompassCheck))
                }
            }
        }
    }
}

#Preview {
    let appComponents = setupApp(isTesting: true)
    CompassCheckPreferencesView()
        .environment(appComponents.preferences)
        .environment(appComponents.compassCheckManager)
}
