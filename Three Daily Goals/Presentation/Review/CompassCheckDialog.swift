//
//  CompassCheckDialog.swift
//  Three Daily Goals
//

import SwiftUI
import tdgCoreMain
import tdgCoreWidget

public struct CompassCheckDialog: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager

    public var body: some View {
        VStack(spacing: 0) {
            CompassCheckTopBar()
            ScrollView {
                Group {
                    if compassCheckManager.isFinished {
                        CompassCheckFinishView()
                    } else {
                        compassCheckManager.getCurrentStepView()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .swipeActionsWhereAvailable()
            // A new identity per step, so that each one starts scrolled to the top
            .id(compassCheckManager.isFinished ? "finished" : compassCheckManager.currentStep.id)
            CompassCheckBottomBar()
        }
    }
}

private struct CompassCheckTopBar: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager

    var body: some View {
        let progress = compassCheckManager.progress

        HStack(spacing: 10) {
            if let step = progress.step {
                CompassDial(segments: progress.segments, completed: progress.completed, size: 28)
                Text("Step \(step) of \(progress.stepCount)")
                    .monospacedDigit()
            } else {
                Text("Compass Check")
            }
            Spacer()
            if !compassCheckManager.isFinished {
                Button(action: compassCheckManager.cancelCompassCheck) {
                    Text("Later")
                        .frame(minHeight: ColumnRow.minHeight)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .help("Close the Compass Check and continue later")
            }
        }
        .font(.subheadline)
        .foregroundStyle(Color.secondary)
        .frame(minHeight: 52)
        .padding(.horizontal, 20)
    }
}

private struct CompassCheckBottomBar: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    var body: some View {
        VStack(spacing: 0) {
            if usesColumnLayout {
                Divider()
            }
            HStack(spacing: 12) {
                if compassCheckManager.canGoBack, !compassCheckManager.isFinished {
                    Button(action: compassCheckManager.goBackOneStep) {
                        Text("Back")
                            .padding(.horizontal, 12)
                            .frame(minHeight: CompassCheckMainButton.minHeight(inColumns: usesColumnLayout))
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut("[", modifiers: .command)
                }
                if usesColumnLayout {
                    Spacer()
                }
                CompassCheckMainButton()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }
}

private struct CompassCheckMainButton: View {
    @Environment(CompassCheckManager.self) private var compassCheckManager
    @Environment(\.usesColumnLayout) private var usesColumnLayout

    static func minHeight(inColumns: Bool) -> CGFloat {
        inColumns ? ColumnRow.minHeight : 50
    }

    private var title: LocalizedStringKey {
        if compassCheckManager.isFinished { return "Done" }
        let isWelcome = compassCheckManager.progress.step == nil
        return isWelcome ? "Start" : LocalizedStringKey(compassCheckManager.moveStateForwardText)
    }

    private func advance() {
        if compassCheckManager.isFinished {
            compassCheckManager.closeFinishedCheck()
        } else {
            compassCheckManager.moveStateForward()
        }
    }

    var body: some View {
        let isFinished = compassCheckManager.isFinished
        let shape = RoundedRectangle(cornerRadius: usesColumnLayout ? 6 : 12)

        Button(action: advance) {
            Text(title)
                .fontWeight(.semibold)
                .foregroundStyle(isFinished ? Color.primary : Color.onPriority)
                .padding(.horizontal, 12)
                .frame(
                    minWidth: 120, maxWidth: usesColumnLayout ? 120 : .infinity,
                    minHeight: Self.minHeight(inColumns: usesColumnLayout)
                )
                .background(isFinished ? Color.clear : Color.priority, in: shape)
                .overlay(shape.strokeBorder(isFinished ? Color.neutralIcon : .clear, lineWidth: 1))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.defaultAction)
        .accessibilityIdentifier("compassCheckNextButton")
    }
}

#Preview {
    let app = setupApp(isTesting: true)
    CompassCheckDialog()
        .environment(app.preferences)
        .environment(app.compassCheckManager)
        .environment(app.dataManager)
        .environment(app.uiState)
        .environment(app.timeProviderWrapper)
}
