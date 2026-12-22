//
//  SettingsRows.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain

struct SettingsFooter: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            #if os(macOS)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
            #endif
    }
}

struct StepToggle: View {
    @Environment(CloudPreferences.self) private var preferences
    let step: any CompassCheckStep

    var body: some View {
        Toggle(
            isOn: Binding(
                get: { preferences.isCompassCheckStepEnabled(stepId: step.id) },
                set: { preferences.setCompassCheckStepEnabled(stepId: step.id, enabled: $0) }
            )
        ) {
            Text(step.name)
            Text(step.description)
        }
    }
}
