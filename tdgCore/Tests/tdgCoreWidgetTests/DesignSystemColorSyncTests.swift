import Foundation
import SwiftUI
import Testing

@testable import tdgCoreWidget

#if canImport(AppKit)
    import AppKit
#elseif canImport(UIKit)
    import UIKit
#endif

/// docs/design/colors_and_type.css is the source of truth for colours;
/// ColorRelated.swift must mirror it in both light and dark appearance.
@MainActor
@Suite
struct DesignSystemColorSyncTests {

    struct Token: Sendable, CustomTestStringConvertible {
        let cssName: String
        let color: Color
        var testDescription: String { "--\(cssName)" }
    }

    nonisolated static let tokens: [Token] = [
        Token(cssName: "color-accent", color: .accent),
        Token(cssName: "color-marketing-cream", color: .marketingCream),
        Token(cssName: "color-marketing-black", color: .marketingBlack),
        Token(cssName: "color-neutral-50", color: .neutral50),
        Token(cssName: "color-neutral-100", color: .neutral100),
        Token(cssName: "color-neutral-200", color: .neutral200),
        Token(cssName: "color-neutral-300", color: .neutral300),
        Token(cssName: "color-neutral-400", color: .neutral400),
        Token(cssName: "color-neutral-500", color: .neutral500),
        Token(cssName: "color-neutral-600", color: .neutral600),
        Token(cssName: "color-neutral-700", color: .neutral700),
        Token(cssName: "color-neutral-800", color: .neutral800),
        Token(cssName: "color-state-priority", color: .priority),
        Token(cssName: "color-state-open", color: .open),
        Token(cssName: "color-state-pending", color: .pendingResponse),
        Token(cssName: "color-state-closed", color: .closed),
        Token(cssName: "color-state-dead", color: .dead),
        Token(cssName: "color-state-due-soon", color: .dueSoon),
        Token(cssName: "color-list-bg-priority", color: .listBgPriority),
        Token(cssName: "color-list-bg-open", color: .listBgOpen),
        Token(cssName: "color-list-bg-pending", color: .listBgPending),
        Token(cssName: "color-list-bg-closed", color: .listBgClosed),
        Token(cssName: "color-list-bg-dead", color: .listBgDead),
        Token(cssName: "color-eem-deep-work", color: .eemDeepWork),
        Token(cssName: "color-eem-steady-progress", color: .eemSteadyProgress),
        Token(cssName: "color-eem-sprint-tasks", color: .eemSprintTasks),
        Token(cssName: "color-eem-easy-wins", color: .eemEasyWins),
    ]

    @Test(arguments: tokens)
    func lightAppearanceMatchesCSS(token: Token) throws {
        let css = try DesignSystemCSS.load()
        let expected = try #require(css.light[token.cssName], "--\(token.cssName) missing from colors_and_type.css")
        #expect(token.color.hexString(dark: false) == expected)
    }

    @Test(arguments: tokens)
    func darkAppearanceMatchesCSS(token: Token) throws {
        let css = try DesignSystemCSS.load()
        let expected = try #require(
            css.dark[token.cssName] ?? css.light[token.cssName],
            "--\(token.cssName) missing from colors_and_type.css")
        #expect(token.color.hexString(dark: true) == expected)
    }
}

private struct DesignSystemCSS {
    let light: [String: String]
    let dark: [String: String]

    static func load() throws -> DesignSystemCSS {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = repoRoot.appending(path: "docs/design/colors_and_type.css")
        return parse(try String(contentsOf: url, encoding: .utf8))
    }

    static func parse(_ css: String) -> DesignSystemCSS {
        guard let mediaStart = css.range(of: "@media (prefers-color-scheme: dark)"),
            let darkBlock = bracedBlock(in: css, from: mediaStart.upperBound)
        else {
            return DesignSystemCSS(light: hexVariables(in: css), dark: [:])
        }
        var lightCSS = css
        lightCSS.removeSubrange(mediaStart.lowerBound..<darkBlock.upperBound)
        return DesignSystemCSS(
            light: hexVariables(in: lightCSS),
            dark: hexVariables(in: String(css[darkBlock])))
    }

    private static func bracedBlock(in text: String, from start: String.Index) -> Range<String.Index>? {
        guard let open = text[start...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = open
        while index < text.endIndex {
            switch text[index] {
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return open..<text.index(after: index) }
            default: break
            }
            index = text.index(after: index)
        }
        return nil
    }

    private static func hexVariables(in text: String) -> [String: String] {
        let pattern = /--([a-z0-9-]+):\s*(#[0-9A-Fa-f]{6})\b/
        var result: [String: String] = [:]
        for match in text.matches(of: pattern) {
            result[String(match.1)] = String(match.2).uppercased()
        }
        return result
    }
}

extension Color {
    @MainActor
    fileprivate func hexString(dark: Bool) -> String? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        #if canImport(AppKit)
            let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            var resolved: NSColor?
            appearance?.performAsCurrentDrawingAppearance {
                resolved = NSColor(self).usingColorSpace(.sRGB)
            }
            guard let resolved else { return nil }
            resolved.getRed(&red, green: &green, blue: &blue, alpha: nil)
        #elseif canImport(UIKit)
            let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
            guard UIColor(self).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: nil)
            else { return nil }
        #endif
        return String(format: "#%02lX%02lX%02lX", lround(red * 255), lround(green * 255), lround(blue * 255))
    }
}
