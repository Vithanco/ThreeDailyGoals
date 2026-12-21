#if os(macOS)
    import SwiftUI
    import tdgCoreMain

    struct AIClientsPreferencesView: View {
        private let setup = MCPClientSetup()

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label("AI clients", systemImage: imgAIClients)
                        .font(.title2)
                        .bold()
                        .foregroundStyle(Color.priority)
                        .frame(maxWidth: .infinity)

                    Text(
                        "Connect an AI client such as Claude to your tasks. It can then find, create, edit and delete them for you."
                    )

                    if let setup {
                        SetupSnippetView(
                            title: "Claude Code",
                            instructions: "Run this command in Terminal, then start a new session.",
                            snippet: setup.claudeCodeCommand,
                            shortcut: KeyboardShortcut("c", modifiers: [.command, .shift]))
                        SetupSnippetView(
                            title: "Claude desktop app",
                            instructions:
                                "In Claude's settings, open Developer and choose Edit Config. Add this to the file, then restart Claude. If the file already lists servers, add only the three-daily-goals entry to them.",
                            snippet: setup.configuration,
                            shortcut: KeyboardShortcut("c", modifiers: [.command, .option]))
                    } else {
                        Text("This copy of the app can't connect AI clients. Reinstalling it should help.")
                            .foregroundStyle(.secondary)
                    }

                    GroupBox("Good to know") {
                        Text(
                            "What a client reads is sent to its AI provider, so only connect clients you trust. You can't undo a client's changes in Three Daily Goals."
                        )
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(5)
                    }
                }
                .padding(20)
            }
        }
    }

    private struct SetupSnippetView: View {
        let title: LocalizedStringKey
        let instructions: LocalizedStringKey
        let snippet: String
        let shortcut: KeyboardShortcut
        @State private var isCopied = false

        var body: some View {
            GroupBox(title) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(instructions)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text(snippet)
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                    Button(isCopied ? "Copied" : "Copy", systemImage: imgCopy) {
                        NSPasteboard.general.clearContents()
                        isCopied = NSPasteboard.general.setString(snippet, forType: .string)
                    }
                    .keyboardShortcut(shortcut)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(5)
            }
        }
    }

    #Preview {
        AIClientsPreferencesView()
            .frame(width: 450, height: 600)
    }
#endif
