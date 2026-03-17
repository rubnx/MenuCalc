//
//  CalculatorView.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import SwiftUI

struct CalculatorView: View {
    private enum Layout {
        static let panelWidth: CGFloat = 360
        static let panelHeight: CGFloat = 580
        static let panelPadding: CGFloat = 16
        static let contentSpacing: CGFloat = 12
        static let displayHeight: CGFloat = 138
        static let signButtonWidth: CGFloat = 34
        static let signButtonHeight: CGFloat = 28
    }

    @ObservedObject var viewModel: CalculatorViewModel
    private let onClose: () -> Void

    init(viewModel: CalculatorViewModel, onClose: @escaping () -> Void = {}) {
        self.viewModel = viewModel
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            VStack(spacing: Layout.contentSpacing) {
                displaySection

                KeypadView(
                    onToken: viewModel.appendToken(_:),
                    onBackspace: viewModel.backspace,
                    onClear: viewModel.clear,
                    onToggleParentheses: viewModel.toggleParentheses,
                    onPercent: viewModel.applyPercent,
                    onEvaluate: viewModel.evaluate
                )
                .frame(maxWidth: .infinity, alignment: .bottom)
            }

            keyboardShortcuts
        }
        .padding(Layout.panelPadding)
        .frame(width: Layout.panelWidth, height: Layout.panelHeight)
        .onExitCommand {
            onClose()
        }
    }

    private var displaySection: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .trailing, spacing: 8) {
                Spacer(minLength: 18)

                Text(viewModel.secondaryDisplayText)
                    .font(.system(size: 24, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.42))
                    .lineLimit(1)
                    .truncationMode(.head)
                    .minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(viewModel.primaryDisplayText)
                    .font(
                        .system(
                            size: mainFontSize(
                                for: viewModel.primaryDisplayText,
                                isResult: viewModel.justEvaluated
                            ),
                            weight: .regular,
                            design: .rounded
                        ).monospacedDigit()
                    )
                    .foregroundStyle(.white.opacity(0.94))
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
                    .allowsTightening(true)
                    .truncationMode(.head)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(viewModel.errorMessage ?? " ")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.48))
                    .lineLimit(1)
                    .opacity(viewModel.errorMessage == nil ? 0 : 1)
                    .frame(maxWidth: .infinity, minHeight: 18, alignment: .trailing)
            }
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

            Button {
                viewModel.toggleSign()
            } label: {
                Text("+/-")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .frame(width: Layout.signButtonWidth, height: Layout.signButtonHeight)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white.opacity(0.70))
            .background(
                Circle()
                    .fill(.white.opacity(0.08))
            )
            .overlay(
                Circle()
                    .strokeBorder(.white.opacity(0.08), lineWidth: 1)
            )
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Layout.displayHeight)
        .overlay(alignment: .bottom) {
            LinearGradient(
                colors: [.white.opacity(0.08), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 1)
        }
        .contextMenu {
            Button("Paste", systemImage: "doc.on.clipboard") {
                viewModel.pasteExpression()
            }
            .disabled(!viewModel.canPasteExpression)

            Button("Copy Result", systemImage: "doc.on.doc") {
                viewModel.copyResult()
            }
            .disabled(!viewModel.canCopyResult)
        }
    }

    private var keyboardShortcuts: some View {
        Group {
            hiddenShortcut(.return, action: viewModel.evaluate)
            hiddenShortcut("=", action: viewModel.evaluate)
            hiddenShortcut(.delete, action: viewModel.backspace)
            hiddenShortcut("l", modifiers: [.command], action: viewModel.clear)
            hiddenShortcut("+", action: { viewModel.appendToken("+") })
            hiddenShortcut("-", action: { viewModel.appendToken("-") })
            hiddenShortcut("*", action: { viewModel.appendToken("*") })
            hiddenShortcut("/", action: { viewModel.appendToken("/") })
            hiddenShortcut("(", action: { viewModel.appendToken("(") })
            hiddenShortcut(")", action: { viewModel.appendToken(")") })
            hiddenShortcut(".", action: { viewModel.appendToken(".") })
            hiddenShortcut(",", action: { viewModel.appendToken(",") })
            hiddenShortcut("%", action: viewModel.applyPercent)
            hiddenShortcut("v", modifiers: [.command], action: viewModel.pasteExpression)

            ForEach(Array("0123456789"), id: \.self) { digit in
                hiddenShortcut(KeyEquivalent(digit), action: { viewModel.appendToken(String(digit)) })
            }
        }
        .labelsHidden()
        .frame(width: 0, height: 0)
        .opacity(0.001)
        .accessibilityHidden(true)
    }

    private func hiddenShortcut(
        _ key: KeyEquivalent,
        modifiers: EventModifiers = [],
        action: @escaping () -> Void
    ) -> some View {
        Button("", action: action)
            .keyboardShortcut(key, modifiers: modifiers)
    }

    private func mainFontSize(for text: String, isResult: Bool) -> CGFloat {
        if !isResult {
            let symbols = text.filter { !$0.isWhitespace }.count
            switch symbols {
            case 0...8:
                return 82
            case 9...12:
                return 74
            case 13...16:
                return 66
            case 17...20:
                return 58
            default:
                return 50
            }
        }

        let digits = text.filter(\.isNumber).count
        switch digits {
        case 0...7:
            return 124
        case 8...10:
            return 108
        case 11...13:
            return 92
        case 14...16:
            return 78
        default:
            return 66
        }
    }
}
