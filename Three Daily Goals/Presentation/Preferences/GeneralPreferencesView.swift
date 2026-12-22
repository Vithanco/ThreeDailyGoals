//
//  GeneralPreferencesView.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain

struct GeneralPreferencesView: View {
    var body: some View {
        Form {
            GeneralPreferencesSections()
        }
        .formStyle(.grouped)
    }
}

struct GeneralPreferencesSections: View {
    var body: some View {
        GraveyardSection()
        ShortIdSection()
    }
}

private struct GraveyardSection: View {
    @Environment(CloudPreferences.self) private var preferences
    private let step = MoveToGraveyardStep()

    var body: some View {
        @Bindable var preferences = preferences

        Section {
            StepToggle(step: step)
            LabeledContent("After") {
                HStack {
                    Text("^[\(preferences.expiryAfter) day](inflect: true)").monospacedDigit()
                    Stepper("After", value: $preferences.expiryAfter, in: 30...1040, step: 10)
                        .labelsHidden()
                }
            }
            .disabled(!preferences.isCompassCheckStepEnabled(stepId: step.id))
        } header: {
            Text("Graveyard")
        } footer: {
            SettingsFooter("This happens during your Compass Check.")
        }
    }
}

private struct ShortIdSection: View {
    @Environment(CloudPreferences.self) private var preferences
    @State private var prefix = ""

    private var example: String {
        let id = UUID(uuid: (0xA1, 0xB2, 0xC3, 0xD4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
        return ShortIdHelper.shortId(from: id, prefix: ShortIdHelper.validatePrefix(prefix))
    }

    var body: some View {
        Section {
            LabeledContent("Prefix") {
                TextField("Prefix", text: $prefix)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 100)
                    .autocorrectionDisabled()
                    #if os(iOS)
                        .textInputAutocapitalization(.characters)
                    #endif
            }
            LabeledContent("Example") {
                Text(example).monospaced()
            }
        } header: {
            Text("Short ID")
        } footer: {
            SettingsFooter(
                "A short name for each task, for commit messages and AI tools. Use 2 to 5 letters, and different ones at work and at home."
            )
        }
        .onAppear { prefix = preferences.shortIdPrefix }
        .onChange(of: prefix) { _, newValue in
            let validated = ShortIdHelper.validatePrefix(newValue)
            if validated != preferences.shortIdPrefix {
                preferences.shortIdPrefix = validated
            }
        }
    }
}

#Preview {
    let appComponents = setupApp(isTesting: true)
    GeneralPreferencesView()
        .environment(appComponents.preferences)
}
