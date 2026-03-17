//
//  ExpressionEvaluator.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import Foundation

enum ExpressionEvaluatorError: LocalizedError {
    case emptyExpression
    case invalidExpression
    case unsupportedResult

    var errorDescription: String? {
        switch self {
        case .emptyExpression:
            return "Enter an expression."
        case .invalidExpression:
            return "Invalid expression."
        case .unsupportedResult:
            return "Could not evaluate expression."
        }
    }
}

enum ExpressionEvaluator {
    private static let allowedCharacters = CharacterSet(charactersIn: "0123456789+-*/()., ")
    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 12
        return formatter
    }()

    static func evaluate(_ rawExpression: String) throws -> String {
        let expression = rawExpression
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !expression.isEmpty else {
            throw ExpressionEvaluatorError.emptyExpression
        }

        guard expression.unicodeScalars.allSatisfy({ allowedCharacters.contains($0) }) else {
            throw ExpressionEvaluatorError.invalidExpression
        }

        var parser = Parser(tokens: try tokenize(expression))
        let result = try parser.parse()
        guard result != .notANumber else {
            throw ExpressionEvaluatorError.unsupportedResult
        }

        return numberFormatter.string(from: result) ?? result.stringValue
    }

    private static func tokenize(_ expression: String) throws -> [Token] {
        let characters = Array(expression)
        var tokens: [Token] = []
        var index = 0

        while index < characters.count {
            let character = characters[index]

            if character.isWhitespace {
                index += 1
                continue
            }

            switch character {
            case "+":
                tokens.append(.plus)
                index += 1
            case "-":
                tokens.append(.minus)
                index += 1
            case "*":
                tokens.append(.multiply)
                index += 1
            case "/":
                tokens.append(.divide)
                index += 1
            case "(":
                tokens.append(.leftParen)
                index += 1
            case ")":
                tokens.append(.rightParen)
                index += 1
            case "0"..."9", ".":
                let start = index
                var hasDecimalPoint = false
                var hasDigit = false

                while index < characters.count {
                    let current = characters[index]
                    if current.isNumber {
                        hasDigit = true
                        index += 1
                        continue
                    }

                    if current == "." {
                        if hasDecimalPoint {
                            throw ExpressionEvaluatorError.invalidExpression
                        }
                        hasDecimalPoint = true
                        index += 1
                        continue
                    }

                    break
                }

                guard hasDigit else {
                    throw ExpressionEvaluatorError.invalidExpression
                }

                let token = String(characters[start..<index])
                let value = NSDecimalNumber(string: token)
                guard value != .notANumber else {
                    throw ExpressionEvaluatorError.invalidExpression
                }

                tokens.append(.number(value))
            default:
                throw ExpressionEvaluatorError.invalidExpression
            }
        }

        return tokens
    }

    private enum Token {
        case number(NSDecimalNumber)
        case plus
        case minus
        case multiply
        case divide
        case leftParen
        case rightParen

        var kind: TokenKind {
            switch self {
            case .number:
                return .number
            case .plus:
                return .plus
            case .minus:
                return .minus
            case .multiply:
                return .multiply
            case .divide:
                return .divide
            case .leftParen:
                return .leftParen
            case .rightParen:
                return .rightParen
            }
        }
    }

    private enum TokenKind {
        case number
        case plus
        case minus
        case multiply
        case divide
        case leftParen
        case rightParen
    }

    private struct Parser {
        let tokens: [Token]
        var index = 0

        mutating func parse() throws -> NSDecimalNumber {
            let value = try parseExpression()
            guard index == tokens.count else {
                throw ExpressionEvaluatorError.invalidExpression
            }
            return value
        }

        private mutating func parseExpression() throws -> NSDecimalNumber {
            var value = try parseTerm()

            while let token = currentToken {
                switch token {
                case .plus:
                    index += 1
                    value = value.adding(try parseTerm())
                case .minus:
                    index += 1
                    value = value.subtracting(try parseTerm())
                default:
                    return value
                }
            }

            return value
        }

        private mutating func parseTerm() throws -> NSDecimalNumber {
            var value = try parseFactor()

            while let token = currentToken {
                switch token {
                case .multiply:
                    index += 1
                    value = value.multiplying(by: try parseFactor())
                case .divide:
                    index += 1
                    let divisor = try parseFactor()
                    guard divisor != .zero else {
                        throw ExpressionEvaluatorError.unsupportedResult
                    }
                    value = value.dividing(by: divisor)
                    guard value != .notANumber else {
                        throw ExpressionEvaluatorError.unsupportedResult
                    }
                default:
                    return value
                }
            }

            return value
        }

        private mutating func parseFactor() throws -> NSDecimalNumber {
            guard let token = currentToken else {
                throw ExpressionEvaluatorError.invalidExpression
            }

            switch token {
            case .minus:
                index += 1
                return .zero.subtracting(try parseFactor())
            case .leftParen:
                index += 1
                let value = try parseExpression()
                guard match(.rightParen) else {
                    throw ExpressionEvaluatorError.invalidExpression
                }
                return value
            case .number(let value):
                index += 1
                return value
            default:
                throw ExpressionEvaluatorError.invalidExpression
            }
        }

        private var currentToken: Token? {
            guard index < tokens.count else { return nil }
            return tokens[index]
        }

        private mutating func match(_ kind: TokenKind) -> Bool {
            guard let token = currentToken, token.kind == kind else {
                return false
            }

            index += 1
            return true
        }
    }
}
