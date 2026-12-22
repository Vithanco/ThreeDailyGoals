//
//  PreferencesView.swift
//  Three Daily Goals
//

import SwiftData
import SwiftUI
import tdgCoreMain
import tdgCoreWidget

#if os(macOS)
    struct PreferencesView: View {
        var body: some View {
            TabView {
                Tab("General", systemImage: imgPreferences) {
                    GeneralPreferencesView().frame(height: 360)
                }
                Tab("Compass Check", systemImage: imgCompassCheck) {
                    CompassCheckPreferencesView().frame(height: 640)
                }
                Tab("Tags", systemImage: imgTag) {
                    TagsPreferencesView().frame(height: 460)
                }
                Tab("AI clients", systemImage: imgAIClients) {
                    AIClientsPreferencesView().frame(height: 520)
                }
                #if DEBUG
                    Tab("Debug", systemImage: imgWrenchAndScrewdriver) {
                        DebugPreferencesView().frame(height: 240)
                    }
                #endif
            }
            .frame(width: 560)
        }
    }
#else
    private enum PreferencesPage: Hashable {
        case compassCheck, tags, debug
    }

    struct PreferencesSheet: View {
        @Environment(\.dismiss) private var dismiss
        @Environment(CloudPreferences.self) private var preferences
        @State private var path = NavigationPath()

        var body: some View {
            NavigationStack(path: $path) {
                Form {
                    Section {
                        NavigationLink(value: PreferencesPage.compassCheck) {
                            LabeledContent {
                                Text(preferences.compassCheckTime, style: .time)
                            } label: {
                                SettingsLabel(title: "Compass Check", icon: imgCompassCheck)
                            }
                        }
                        NavigationLink(value: PreferencesPage.tags) {
                            LabeledContent {
                                TagCount()
                            } label: {
                                SettingsLabel(title: "Tags", icon: imgTag)
                            }
                        }
                    }
                    GeneralPreferencesSections()
                    #if DEBUG
                        NavigationLink(value: PreferencesPage.debug) {
                            SettingsLabel(title: "Debug", icon: imgWrenchAndScrewdriver)
                        }
                    #endif
                }
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .keyboardShortcut(.cancelAction)
                            .accessibilityIdentifier("closePreferencesButton")
                    }
                }
                .navigationDestination(for: PreferencesPage.self) { page in
                    Group {
                        switch page {
                        case .compassCheck: CompassCheckPreferencesView().navigationTitle("Compass Check")
                        case .tags: TagsPreferencesView().navigationTitle("Tags")
                        case .debug: DebugPreferencesView().navigationTitle("Debug")
                        }
                    }
                    .navigationBarTitleDisplayMode(.inline)
                }
                .navigationDestination(for: TagUsage.self) { tag in
                    TagEditor(tag: tag) { _ in path.removeLast() }
                        .navigationTitle(tag.name)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
    }

    private struct TagCount: View {
        @Query private var tasks: [TaskItem]

        var body: some View {
            Text(tasks.tagUsage.count, format: .number)
        }
    }

    private struct SettingsLabel: View {
        let title: LocalizedStringKey
        let icon: String

        var body: some View {
            Label {
                Text(title)
            } icon: {
                Image(systemName: icon).foregroundStyle(Color.neutralIcon)
            }
        }
    }
#endif

#Preview {
    let appComponents = setupApp(isTesting: true)
    Group {
        #if os(macOS)
            PreferencesView()
        #else
            PreferencesSheet()
        #endif
    }
    .modelContainer(appComponents.modelContainer)
    .environment(appComponents.preferences)
    .environment(appComponents.dataManager)
    .environment(appComponents.compassCheckManager)
}
