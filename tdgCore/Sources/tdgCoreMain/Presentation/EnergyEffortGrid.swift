//
//  EnergyEffortGrid.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreWidget

public struct EnergyEffortGrid: View {
    let quadrant: EnergyEffortQuadrant?
    let emptyColor: Color

    public init(quadrant: EnergyEffortQuadrant?, emptyColor: Color = .neutralFill) {
        self.quadrant = quadrant
        self.emptyColor = emptyColor
    }

    public var body: some View {
        VStack(spacing: 1) {
            row([.highEnergyBigTask, .lowEnergyBigTask])
            row([.highEnergySmallTask, .lowEnergySmallTask])
        }
        .frame(width: 20, height: 20)
    }

    private func row(_ quadrants: [EnergyEffortQuadrant]) -> some View {
        HStack(spacing: 1) {
            ForEach(quadrants) {
                Rectangle()
                    .fill($0 == quadrant ? .neutralIcon : emptyColor)
                    .frame(width: 9, height: 9)
            }
        }
    }
}
