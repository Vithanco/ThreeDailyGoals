//
//  TodaysGoalsHint.swift
//  Three Daily Goals
//

enum TodaysGoalsHint {
    static let empty = "Pick up to three in your Compass Check"

    static func text(forGoals count: Int) -> String? {
        switch count {
        case 0: empty
        case 1: "Room for two more"
        case 2: "Room for one more"
        default: nil
        }
    }
}
