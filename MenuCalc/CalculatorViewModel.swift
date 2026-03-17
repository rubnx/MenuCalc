//
//  CalculatorViewModel.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import AppKit
import Combine
import Foundation

protocol PasteboardControlling: AnyObject {
    @discardableResult
    func clearContents() -> Int
    @discardableResult
    func setString(_ string: String, forType dataType: NSPasteboard.PasteboardType) -> Bool
    func string(forType dataType: NSPasteboard.PasteboardType) -> String?
}

extension NSPasteboard: PasteboardControlling {}

@MainActor
final class CalculatorViewModel: ObservableObject {
    @Published var expression = ""
    @Published var errorMessage: String?
    @Published private(set) var canPasteExpression = false

    @Published private var result: String?
    @Published private var evaluationState: EvaluationState = .idle

    private let pasteboard: any PasteboardControlling
    private let textFormatter = ExpressionTextFormatter()
    private let inputSanitizer = ExpressionInputSanitizer()

    init(pasteboard: any PasteboardControlling = NSPasteboard.general) {
        self.pasteboard = pasteboard
    }

    var justEvaluated: Bool {
        evaluationState.isShowingResult
    }

    var displayExpression: String {
        textFormatter.displayExpression(expression)
    }

    var displayResult: String {
        guard let result else { return textFormatter.emptyDisplayFallback }
        return textFormatter.displayNumericString(result)
    }

    var primaryDisplayText: String {
        justEvaluated ? displayResult : displayExpression
    }

    var secondaryDisplayText: String {
        guard let sourceExpression = evaluationState.sourceExpression else {
            return " "
        }

        return textFormatter.displayExpression(sourceExpression)
    }

    var canCopyResult: Bool {
        result != nil
    }

    func appendToken(_ token: String) {
        if evaluationState.isPreservingContext, !isOperatorToken(token) {
            clearPreservedEvaluationContext()
        }

        handlePostEvaluationTransition(for: token)

        switch token {
        case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9":
            appendDigit(token)
        case ".", ",":
            appendDecimalPoint()
        case "+", "-", "−", "*", "×", "/", "÷":
            appendOperator(token)
        case "(":
            appendOpenParenthesis()
        case ")":
            appendCloseParenthesis()
        default:
            break
        }

        errorMessage = nil
    }

    func backspace() {
        clearPreservedEvaluationContext()
        dismissEvaluatedResult()

        var working = expression.trimmingCharacters(in: .whitespaces)
        guard !working.isEmpty else { return }

        working.removeLast()
        expression = working.trimmingCharacters(in: .whitespaces)
        errorMessage = nil
    }

    func toggleParentheses() {
        clearPreservedEvaluationContext()
        dismissEvaluatedResult()

        let trimmed = expression.trimmingCharacters(in: .whitespaces)
        let openCount = trimmed.filter { $0 == "(" }.count
        let closeCount = trimmed.filter { $0 == ")" }.count

        if trimmed.isEmpty {
            appendOpenParenthesis()
            return
        }

        if let last = trimmed.last,
           (last.isNumber || last == ")" || last == "."),
           openCount > closeCount {
            appendCloseParenthesis()
        } else {
            appendOpenParenthesis()
        }

        errorMessage = nil
    }

    func toggleSign() {
        clearPreservedEvaluationContext()
        dismissEvaluatedResult()

        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            expression = "-"
            errorMessage = nil
            return
        }

        if let transformedExpression = textFormatter.transformTrailingNumber(
            in: expression,
            using: { -$0 }
        ) {
            expression = transformedExpression
            errorMessage = nil
        }
    }

    func applyPercent() {
        clearPreservedEvaluationContext()
        dismissEvaluatedResult()

        if let transformedExpression = textFormatter.transformTrailingNumber(
            in: expression,
            using: { $0 / 100.0 }
        ) {
            expression = transformedExpression
            errorMessage = nil
        }
    }

    func evaluate() {
        let originalExpression = expressionForEvaluation()

        do {
            let evaluatedResult = try ExpressionEvaluator.evaluate(originalExpression)
            applyEvaluationResult(evaluatedResult, for: originalExpression)
            return
        } catch {
            if let softenedExpression = softenedExpressionForEvaluation(),
               let evaluatedResult = tryEvaluate(softenedExpression) {
                applyEvaluationResult(evaluatedResult, for: softenedExpression)
                return
            }

            applyEvaluationError(error)
        }
    }

    func clear() {
        expression = ""
        errorMessage = nil
        result = nil
        evaluationState = .idle
    }

    func copyResult() {
        guard let result else { return }

        pasteboard.clearContents()
        pasteboard.setString(result, forType: .string)
        refreshPasteboardAvailability()
    }

    func pasteExpression() {
        guard let pastedExpression = inputSanitizer.sanitize(
            pasteboard.string(forType: .string)
        ) else {
            return
        }

        expression = pastedExpression
        errorMessage = nil
        result = nil
        evaluationState = .idle
        refreshPasteboardAvailability()
    }

    func refreshPasteboardAvailability() {
        canPasteExpression = inputSanitizer.sanitize(
            pasteboard.string(forType: .string)
        ) != nil
    }

    private func tryEvaluate(_ expression: String) -> String? {
        try? ExpressionEvaluator.evaluate(expression)
    }

    private func applyEvaluationResult(_ evaluatedResult: String, for sourceExpression: String) {
        result = evaluatedResult
        errorMessage = nil
        expression = evaluatedResult
        evaluationState = .showingResult(sourceExpression: sourceExpression)
    }

    private func applyEvaluationError(_ error: Error) {
        result = nil
        errorMessage = (error as? LocalizedError)?.errorDescription ?? "Invalid expression."
        evaluationState = .idle
    }

    private func expressionForEvaluation() -> String {
        expression.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func softenedExpressionForEvaluation() -> String? {
        let trimmed = expressionForEvaluation()
        guard !trimmed.isEmpty else { return nil }

        var softened = trimmed
        if let last = softened.last, isOperator(last) {
            softened.removeLast()
            softened = softened.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard !softened.isEmpty, softened != trimmed else { return nil }
        return softened
    }

    private func handlePostEvaluationTransition(for token: String) {
        guard evaluationState.isShowingResult else { return }

        let sourceExpression = evaluationState.sourceExpression

        if isDigitToken(token) || token == "." || token == "(" {
            expression = ""
            evaluationState = .idle
        } else if isOperatorToken(token), let currentResult = result {
            expression = currentResult
            if let sourceExpression {
                evaluationState = .preservingContext(sourceExpression: sourceExpression)
            } else {
                evaluationState = .idle
            }
        } else {
            evaluationState = .idle
        }

        result = nil
    }

    private func dismissEvaluatedResult() {
        guard evaluationState.isShowingResult else { return }

        evaluationState = .idle
        result = nil
    }

    private func clearPreservedEvaluationContext() {
        guard evaluationState.isPreservingContext else { return }
        evaluationState = .idle
    }

    private func isDigitToken(_ token: String) -> Bool {
        token.count == 1 && token.first?.isNumber == true
    }

    private func isOperatorToken(_ token: String) -> Bool {
        token == "+" || token == "-" || token == "−" || token == "*" || token == "×" || token == "/" || token == "÷"
    }

    private func appendDigit(_ digit: String) {
        let trimmed = expression.trimmingCharacters(in: .whitespaces)
        if trimmed.last == ")" {
            expression = trimmed + " × " + digit
        } else {
            expression.append(digit)
        }
    }

    private func appendDecimalPoint() {
        let trimmed = expression.trimmingCharacters(in: .whitespaces)
        if trimmed.last == ")" {
            expression = trimmed + " × 0."
            return
        }

        let currentNumber = currentNumberFragment()
        if currentNumber.contains(".") {
            return
        }

        if expression.isEmpty || expression.last?.isWhitespace == true || expression.last == "(" {
            expression.append("0.")
        } else if let last = trimmed.last, isOperator(last) {
            expression = trimmed + " 0."
        } else {
            expression.append(".")
        }
    }

    private func appendOperator(_ operatorSymbol: String) {
        let op = normalizedOperator(operatorSymbol)
        let trimmed = expression.trimmingCharacters(in: .whitespaces)

        guard !trimmed.isEmpty else {
            if op == "-" {
                expression = "-"
            }
            return
        }

        if let last = trimmed.last, isOperator(last) {
            expression = String(trimmed.dropLast()) + " \(op) "
            return
        }

        if trimmed.last == "(" {
            if op == "-" {
                expression = trimmed + "-"
            }
            return
        }

        expression = trimmed + " \(op) "
    }

    private func appendOpenParenthesis() {
        if expression.isEmpty {
            expression = "("
            return
        }

        let trimmed = expression.trimmingCharacters(in: .whitespaces)
        guard let last = trimmed.last else {
            expression = "("
            return
        }

        if last.isNumber || last == ")" || last == "." {
            expression = trimmed + " × ("
        } else if isOperator(last) || last == "(" {
            expression = trimmed + "("
        }
    }

    private func appendCloseParenthesis() {
        let trimmed = expression.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        let openCount = trimmed.filter { $0 == "(" }.count
        let closeCount = trimmed.filter { $0 == ")" }.count
        guard openCount > closeCount else { return }

        guard let last = trimmed.last, (last.isNumber || last == ")" || last == ".") else {
            return
        }

        expression = trimmed + ")"
    }

    private func currentNumberFragment() -> String {
        let raw = expression.replacingOccurrences(of: " ", with: "")
        var fragment = ""

        for character in raw.reversed() {
            if character.isNumber || character == "." {
                fragment.append(character)
            } else {
                break
            }
        }

        return String(fragment.reversed())
    }

    private func normalizedOperator(_ symbol: String) -> Character {
        switch symbol {
        case "-", "−":
            return "-"
        case "*", "×":
            return "*"
        case "/", "÷":
            return "/"
        default:
            return "+"
        }
    }

    private func isOperator(_ character: Character) -> Bool {
        character == "+" || character == "-" || character == "*" || character == "/"
    }
}

private extension CalculatorViewModel {
    enum EvaluationState {
        case idle
        case showingResult(sourceExpression: String)
        case preservingContext(sourceExpression: String)

        var isShowingResult: Bool {
            if case .showingResult = self {
                return true
            }

            return false
        }

        var isPreservingContext: Bool {
            if case .preservingContext = self {
                return true
            }

            return false
        }

        var sourceExpression: String? {
            switch self {
            case .idle:
                return nil
            case .showingResult(let sourceExpression),
                    .preservingContext(let sourceExpression):
                return sourceExpression
            }
        }
    }

    struct ExpressionInputSanitizer {
        private let allowedCharacters = CharacterSet(charactersIn: "0123456789+-*/(). ")

        func sanitize(_ rawValue: String?) -> String? {
            guard let rawValue else { return nil }

            let normalized = rawValue
                .replacingOccurrences(of: "×", with: "*")
                .replacingOccurrences(of: "÷", with: "/")
                .replacingOccurrences(of: "−", with: "-")
                .replacingOccurrences(of: ",", with: ".")
                .replacingOccurrences(of: "\n", with: " ")
                .replacingOccurrences(of: "\t", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !normalized.isEmpty else { return nil }
            guard normalized.unicodeScalars.allSatisfy({ allowedCharacters.contains($0) }) else {
                return nil
            }

            return normalized
        }
    }

    struct ExpressionTextFormatter {
        let emptyDisplayFallback = "0"

        private let trailingNumberRegex = try? NSRegularExpression(
            pattern: #"(-?\d+(?:\.\d+)?)$"#
        )
        private let groupedNumberFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.usesGroupingSeparator = true
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 12
            return formatter
        }()
        private let plainNumberFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.usesGroupingSeparator = false
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.decimalSeparator = "."
            formatter.groupingSeparator = ","
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 12
            return formatter
        }()

        func displayNumericString(_ text: String) -> String {
            let canonical = text.replacingOccurrences(of: ",", with: ".")
            guard let value = Double(canonical), value.isFinite else {
                return text
            }

            return groupedNumberFormatter.string(from: NSNumber(value: value)) ?? text
        }

        func displayExpression(_ rawExpression: String) -> String {
            let trimmed = rawExpression.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return emptyDisplayFallback }

            let pretty = trimmed
                .replacingOccurrences(of: "*", with: " × ")
                .replacingOccurrences(of: "/", with: " ÷ ")
                .replacingOccurrences(of: "-", with: " − ")
                .replacingOccurrences(of: "+", with: " + ")
                .replacingOccurrences(of: "(", with: "( ")
                .replacingOccurrences(of: ")", with: " )")

            let collapsed = pretty
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " ")

            return formatNumericTokens(in: collapsed)
        }

        func transformTrailingNumber(
            in expression: String,
            using transform: (Double) -> Double
        ) -> String? {
            let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            guard let trailingNumberRegex else { return nil }

            let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            guard let match = trailingNumberRegex.firstMatch(in: trimmed, range: range),
                  let numberRange = Range(match.range(at: 1), in: trimmed) else {
                return nil
            }

            let numberToken = String(trimmed[numberRange])
            guard let value = Double(numberToken) else { return nil }

            var transformed = transform(value)
            if abs(transformed) < 1e-12 {
                transformed = 0
            }

            guard transformed.isFinite,
                  let formattedNumber = plainNumberFormatter.string(
                    from: NSNumber(value: transformed)
                  ) else {
                return nil
            }

            let prefix = String(trimmed[..<numberRange.lowerBound])
            return prefix + formattedNumber
        }

        private func formatNumericTokens(in text: String) -> String {
            let pattern = #"-?\d+(?:\.\d+)?"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }

            let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
            let matches = regex.matches(in: text, range: nsRange).reversed()
            var output = text

            for match in matches {
                guard let range = Range(match.range, in: output) else { continue }
                let token = String(output[range])
                guard let value = Double(token),
                      value.isFinite,
                      let grouped = groupedNumberFormatter.string(from: NSNumber(value: value)) else {
                    continue
                }

                output.replaceSubrange(range, with: grouped)
            }

            return output
        }
    }
}
