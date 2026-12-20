//
//  PreferencesView.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 27/01/2024.
//

import SwiftUI
import tdgCoreMain

public struct PreferencesView: View {
    @State var time: Date = Date.now

    public var body: some View {
        //        VStack{
        TabView {
            GeneralPreferencesView()
                .tabItem {
                    Label("General", systemImage: imgGearshapeFill)
                }
            CompassCheckPreferencesView()
                .tabItem {
                    Label("Compass Check", systemImage: imgCompassCheck)
                }
            CompassCheckStepsPreferencesView()
                .tabItem {
                    Label("Compass Check Steps", systemImage: imgListBulletClipboard)
                }
            TagsPreferencesView()
                .tabItem {
                    Label("Tags", systemImage: imgTagCircleFill)
                }
            #if os(macOS)
                AIClientsPreferencesView()
                    .tabItem {
                        Label("AI clients", systemImage: imgAIClients)
                    }
            #endif
            #if DEBUG
                DebugPreferencesView()
                    .tabItem {
                        Label("Debug", systemImage: imgWrenchAndScrewdriver)
                    }
            #endif
        }
        .frame(minHeight: 600)
        //#if os(iOS)
        //            Spacer()
        //            Button("Close Preferences"){
        //                model.showSettingsDialog = false
        //            }.buttonStyle(.borderedProminent)
        //#endif
        //        }
    }
}

#Preview {
    let appComponents = setupApp(isTesting: true)
    PreferencesView()
        .environment(appComponents.preferences)
        .environment(appComponents.dataManager)
        .environment(appComponents.uiState)
        .environment(appComponents.compassCheckManager)
}
