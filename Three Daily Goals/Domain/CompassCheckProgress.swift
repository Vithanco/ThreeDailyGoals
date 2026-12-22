//
//  CompassCheckProgress.swift
//  Three Daily Goals
//

import Foundation

struct CompassCheckProgress: Equatable {
    let segments: Int
    let completed: Int
    /// `nil` on the welcome and finish screens, which don't count as steps.
    let step: Int?
    let stepCount: Int
}

struct CompassCheckAgendaItem: Identifiable, Equatable {
    let stepId: String
    let title: LocalizedStringResource
    let icon: String
    let count: Int

    var id: String { stepId }
}
