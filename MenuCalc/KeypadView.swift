//
//  KeypadView.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import SwiftUI

struct KeypadView: View {
    private static let rows: [[KeyDefinition]] = [
        [
            .text("C", role: .utilityPrimary, action: .clear),
            .text("⌫", role: .utility, action: .backspace),
            .text("%", role: .utility, action: .percent),
            .symbol("divide", role: .operation, action: .token("÷"))
        ],
        [
            .text("7", role: .digit, action: .token("7")),
            .text("8", role: .digit, action: .token("8")),
            .text("9", role: .digit, action: .token("9")),
            .symbol("multiply", role: .operation, action: .token("×"))
        ],
        [
            .text("4", role: .digit, action: .token("4")),
            .text("5", role: .digit, action: .token("5")),
            .text("6", role: .digit, action: .token("6")),
            .symbol("minus", role: .operation, action: .token("−"))
        ],
        [
            .text("1", role: .digit, action: .token("1")),
            .text("2", role: .digit, action: .token("2")),
            .text("3", role: .digit, action: .token("3")),
            .symbol("plus", role: .operation, action: .token("+"))
        ],
        [
            .text("()", role: .utility, action: .toggleParentheses),
            .text("0", role: .digit, action: .token("0")),
            .text(",", role: .digit, action: .token(".")),
            .symbol("equal", role: .equals, action: .evaluate)
        ]
    ]

    let onToken: (String) -> Void
    let onBackspace: () -> Void
    let onClear: () -> Void
    let onToggleParentheses: () -> Void
    let onPercent: () -> Void
    let onEvaluate: () -> Void

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Array(Self.rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(row) { key in
                        keyView(for: key)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func keyView(for definition: KeyDefinition) -> some View {
        switch definition.content {
        case .text(let title):
            CalculatorKey(title, role: definition.role, action: action(for: definition.action))
        case .symbol(let systemName):
            CalculatorKey(symbol: systemName, role: definition.role, action: action(for: definition.action))
        }
    }

    private func action(for keyAction: KeyAction) -> () -> Void {
        switch keyAction {
        case .token(let token):
            return { onToken(token) }
        case .backspace:
            return onBackspace
        case .clear:
            return onClear
        case .toggleParentheses:
            return onToggleParentheses
        case .percent:
            return onPercent
        case .evaluate:
            return onEvaluate
        }
    }
}

private enum KeyGlyphContent {
    case text(String)
    case symbol(String)
}

private enum KeyAction {
    case token(String)
    case backspace
    case clear
    case toggleParentheses
    case percent
    case evaluate
}

private enum KeyRole {
    case utilityPrimary
    case utility
    case digit
    case operation
    case equals

    var idFragment: String {
        switch self {
        case .utilityPrimary:
            return "utilityPrimary"
        case .utility:
            return "utility"
        case .digit:
            return "digit"
        case .operation:
            return "operation"
        case .equals:
            return "equals"
        }
    }
}

private struct KeyDefinition: Identifiable {
    let id: String
    let content: KeyGlyphContent
    let role: KeyRole
    let action: KeyAction

    static func text(_ title: String, role: KeyRole, action: KeyAction) -> KeyDefinition {
        KeyDefinition(
            id: "text:\(title):\(role.idFragment)",
            content: .text(title),
            role: role,
            action: action
        )
    }

    static func symbol(_ systemName: String, role: KeyRole, action: KeyAction) -> KeyDefinition {
        KeyDefinition(
            id: "symbol:\(systemName):\(role.idFragment)",
            content: .symbol(systemName),
            role: role,
            action: action
        )
    }
}

private struct CalculatorKey: View {
    let content: KeyGlyphContent
    let role: KeyRole
    let action: () -> Void

    @State private var isHovered = false

    init(
        _ title: String,
        role: KeyRole,
        action: @escaping () -> Void
    ) {
        self.content = .text(title)
        self.role = role
        self.action = action
    }

    init(
        symbol systemName: String,
        role: KeyRole,
        action: @escaping () -> Void
    ) {
        self.content = .symbol(systemName)
        self.role = role
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            glyph
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .aspectRatio(1, contentMode: .fit)
        .buttonStyle(CalculatorKeyStyle(role: role, isHovered: isHovered))
        .onHover { hovering in
            isHovered = hovering
        }
    }

    @ViewBuilder
    private var glyph: some View {
        switch content {
        case .text(let title):
            Text(title)
                .font(textFont)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .offset(y: title == "," ? -1 : 0)
        case .symbol(let systemName):
            Image(systemName: systemName)
                .symbolRenderingMode(.monochrome)
                .font(symbolFont)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private var textFont: Font {
        switch role {
        case .digit:
            return .system(size: 34, weight: .regular, design: .rounded)
        case .utilityPrimary, .utility, .operation, .equals:
            return .system(size: 32, weight: .regular, design: .rounded)
        }
    }

    private var symbolFont: Font {
        switch role {
        case .equals:
            return .system(size: 37, weight: .medium, design: .rounded)
        case .operation:
            return .system(size: 34, weight: .medium, design: .rounded)
        case .utilityPrimary, .utility, .digit:
            return .system(size: 32, weight: .medium, design: .rounded)
        }
    }
}

private struct CalculatorKeyStyle: ButtonStyle {
    let role: KeyRole
    let isHovered: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foregroundStyle)
            .background(
                Circle()
                    .fill(backgroundStyle)
                    .overlay(alignment: .top) {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(topHighlightOpacity), Color.clear],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                            )
                            .padding(1)
                    }
            )
            .overlay(
                Circle().strokeBorder(borderStyle, lineWidth: borderWidth)
            )
            .shadow(color: shadowColor, radius: 6, x: 0, y: 3)
            .brightness(configuration.isPressed ? -0.08 : (isHovered ? 0.03 : 0))
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: isHovered)
    }

    private var foregroundStyle: AnyShapeStyle {
        switch role {
        case .equals, .operation:
            return AnyShapeStyle(Color.white)
        case .utilityPrimary, .utility:
            return AnyShapeStyle(Color.white)
        case .digit:
            return AnyShapeStyle(Color.white.opacity(0.92))
        }
    }

    private var backgroundStyle: AnyShapeStyle {
        let calculatorOrange = Color(red: 1.0, green: 0.68, blue: 0.23)
        switch role {
        case .equals, .operation:
            return AnyShapeStyle(calculatorOrange)
        case .utilityPrimary:
            return AnyShapeStyle(Color(red: 0.46, green: 0.47, blue: 0.50))
        case .utility:
            return AnyShapeStyle(Color(red: 0.39, green: 0.40, blue: 0.43))
        case .digit:
            return AnyShapeStyle(Color(red: 0.20, green: 0.21, blue: 0.24))
        }
    }

    private var borderStyle: AnyShapeStyle {
        switch role {
        case .equals, .operation:
            if isHovered {
                return AnyShapeStyle(Color.white.opacity(0.30))
            }
            return AnyShapeStyle(Color.clear)
        case .utilityPrimary:
            return AnyShapeStyle(isHovered ? Color.white.opacity(0.22) : Color.white.opacity(0.08))
        case .utility, .digit:
            return AnyShapeStyle(isHovered ? Color.white.opacity(0.16) : Color.clear)
        }
    }

    private var borderWidth: CGFloat {
        switch role {
        case .utilityPrimary:
            return isHovered ? 1.5 : 1.2
        case .utility, .digit, .operation, .equals:
            return isHovered ? 1.5 : 1
        }
    }

    private var topHighlightOpacity: CGFloat {
        switch role {
        case .equals, .operation:
            return 0.12
        case .utilityPrimary:
            return 0.10
        case .utility:
            return 0.08
        case .digit:
            return 0.06
        }
    }

    private var shadowColor: Color {
        switch role {
        case .equals, .operation:
            return Color.black.opacity(0.16)
        case .utilityPrimary, .utility, .digit:
            return Color.black.opacity(0.12)
        }
    }
}
