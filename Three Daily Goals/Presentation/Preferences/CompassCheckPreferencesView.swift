//
//  ReviewPreferences.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 01/02/2024.
//

import SwiftUI
import tdgCoreMain

public struct CompassCheckPreferencesView: View {
    @Environment(CloudPreferences.self) private var preferences
    @Environment(TimeProviderWrapper.self) private var timeProviderWrapper

    var lastCompassCheck: String {
        guard preferences.hasDoneCompassCheck else { return "Never" }
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        return dateFormatter.string(from: preferences.lastCompassCheck)
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header with icon
                HStack {
                    Image(systemName: imgCompassCheck)
                        .foregroundStyle(Color.priority)
                        .font(.title2)
                    Text("Compass Check Preferences")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.priority)
                }
                .padding(.bottom, 10)

                Text(
                    "Daily Compass Checks are at the heart of Three Daily Goals. Choose when you want to plan your Daily Compass Check. In the morning? Or the evening before?"
                )
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)
                .padding(EdgeInsets(top: 0, leading: 0, bottom: 5, trailing: 0))
                Text(
                    "Three Daily Goals is assuming that you should do a Compass Check to occur at least once between noon of one day and noon the next day."
                ).multilineTextAlignment(.center)

                // Status Information
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Last Compass Check was:")
                            Spacer()
                            Text(lastCompassCheck).foregroundStyle(Color.priority)
                        }

                        StreakView()

                        Text("Current Compass Check Interval").bold()
                        HStack {
                            Text("Started:")
                            Spacer()
                            Text(timeProviderWrapper.timeProvider.getCompassCheckInterval().start.timeAgoDisplay())
                        }
                        HStack {
                            Text("Ends:")
                            Spacer()
                            Text(timeProviderWrapper.timeProvider.getCompassCheckInterval().end.timeAgoDisplay())
                        }
                        HStack {
                            Text("Done for this period: ")
                            Spacer()
                            Text(preferences.didCompassCheckToday ? "yes" : "no")
                        }
                    }
                    .padding(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Automatic Compass Check Settings
                GroupBox("Automatic Compass Check") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Open Compass Check automatically")
                            Spacer()
                            Toggle(
                                "",
                                isOn: Binding(
                                    get: { preferences.autoCompassCheckEnabled },
                                    set: { preferences.autoCompassCheckEnabled = $0 }
                                )
                            )
                            .toggleStyle(.switch)
                            .scaleEffect(0.65)
                        }
                        .frame(maxWidth: .infinity)

                        Text("When enabled, the Compass Check dialog opens at the scheduled time. When disabled, you can still start a Compass Check manually.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)
                    }
                    .padding(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Notification Settings
                GroupBox("Notifications") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Enable Compass Check Notifications")
                            Spacer()
                            Toggle(
                                "",
                                isOn: Binding(
                                    get: { preferences.notificationsEnabled },
                                    set: { preferences.notificationsEnabled = $0 }
                                )
                            )
                            .toggleStyle(.switch)
                            .scaleEffect(0.65)
                        }
                        .frame(maxWidth: .infinity)

                        Text("Receive reminders to complete your daily Compass Check")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)

                        if preferences.notificationsEnabled {
                            Divider()
                                .padding(.vertical, 4)

                            HStack {
                                Text("Notification Time")
                                Spacer()
                                DatePicker(
                                    "",
                                    selection: Binding(
                                        get: { preferences.compassCheckTime },
                                        set: { preferences.compassCheckTime = $0 }
                                    ),
                                    displayedComponents: .hourAndMinute
                                )
                                .labelsHidden()
                            }
                            .frame(maxWidth: .infinity)

                            Text("Choose when to receive your daily reminder (default: 6:00 PM)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                        }
                    }
                    .padding(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, minHeight: 500, alignment: .leading)
            .padding(10)
        }
    }

}

#Preview {
    let appComponents = setupApp(isTesting: true)
    CompassCheckPreferencesView()
        .environment(appComponents.preferences)
}
