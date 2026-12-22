//
//  CompassDial.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

struct CompassDial: View {
    let segments: Int
    let completed: Int
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isSmall: Bool { size < 60 }
    private var lineWidth: CGFloat { size * (isSmall ? 0.09 : 0.05) }
    private var color: Color { completed >= segments ? .closed : .priority }
    private var turn: Double { Double(completed) / Double(max(segments, 1)) }

    var body: some View {
        ZStack {
            ForEach(0..<segments, id: \.self) { index in
                DialSegment(index: index, count: segments)
                    .stroke(index < completed ? color : .neutralFill, lineWidth: lineWidth)
            }
            .padding(lineWidth / 2)

            VStack(spacing: 0) {
                NeedleHalf().fill(color)
                NeedleHalf().fill(Color.neutralIcon).rotationEffect(.degrees(180))
            }
            .frame(width: size * (isSmall ? 0.28 : 0.18), height: size * (isSmall ? 0.72 : 0.64))
            .rotationEffect(.degrees(turn * 360))
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .smooth, value: completed)
        .accessibilityHidden(true)
    }
}

private struct DialSegment: Shape {
    let index: Int
    let count: Int

    func path(in rect: CGRect) -> Path {
        let width = 360 / Double(count)
        let start = Double(index) * width - 90
        let gap = min(8, width / 4)
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) / 2,
            startAngle: .degrees(start + gap / 2), endAngle: .degrees(start + width - gap / 2), clockwise: false)
        return path
    }
}

private struct NeedleHalf: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    HStack(spacing: 24) {
        CompassDial(segments: 7, completed: 0, size: 128)
        CompassDial(segments: 7, completed: 7, size: 128)
        CompassDial(segments: 7, completed: 3, size: 28)
    }
    .padding()
}
