#if os(macOS)
    import SwiftUI
    import tdgCoreMain

    struct AIClientsPreferencesView: View {
        private let setup = MCPClientSetup()
        @State private var client = AIClient.claudeCode

        var body: some View {
            Form {
                Section {
                    Text("Let an AI client find, create, edit and delete your tasks.")
                    Text(
                        "What it reads goes to its AI provider, and you can't undo its changes here. Only connect clients you trust."
                    )
                    .foregroundStyle(.secondary)
                }
                if let setup {
                    Section {
                        Picker("Client", selection: $client) {
                            ForEach(AIClient.allCases) { Text($0.name).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        ForEach(client.steps.enumerated(), id: \.offset) { index, step in
                            Text("\(index + 1). \(step)")
                        }
                        SetupSnippet(text: client.snippet(from: setup)).id(client)
                    }
                } else {
                    Text("This copy of the app can't connect AI clients. Reinstalling it should help.")
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
        }
    }

    private enum AIClient: CaseIterable, Identifiable {
        case claudeCode, claudeDesktop

        var id: Self { self }

        var name: String {
            switch self {
            case .claudeCode: "Claude Code"
            case .claudeDesktop: "Claude desktop app"
            }
        }

        var steps: [String] {
            switch self {
            case .claudeCode:
                ["Copy this command and run it in Terminal.", "Start a new Claude Code session."]
            case .claudeDesktop:
                [
                    "In Claude's settings, open Developer and choose Edit Config.",
                    "Add this to the file. If it already lists servers, add only the three-daily-goals entry.",
                    "Restart Claude.",
                ]
            }
        }

        func snippet(from setup: MCPClientSetup) -> String {
            switch self {
            case .claudeCode: setup.claudeCodeCommand
            case .claudeDesktop: setup.configuration
            }
        }
    }

    private struct SetupSnippet: View {
        let text: String
        @State private var isCopied = false

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(text)
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                Button(isCopied ? "Copied" : "Copy", systemImage: imgCopy) {
                    NSPasteboard.general.clearContents()
                    isCopied = NSPasteboard.general.setString(text, forType: .string)
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
            }
        }
    }

    #Preview {
        AIClientsPreferencesView()
            .frame(width: 520, height: 520)
    }
#endif
