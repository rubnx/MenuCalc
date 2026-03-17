import XCTest

final class ExpressionEvaluatorTests: XCTestCase {
    func testDivisionPreservesFractionalResult() throws {
        let result = try ExpressionEvaluator.evaluate("5/2")
        XCTAssertEqual(canonicalNumber(result), "2.5")
    }

    func testDivideByZeroThrowsUnsupportedResult() {
        XCTAssertThrowsError(try ExpressionEvaluator.evaluate("1/(2-2)")) { error in
            XCTAssertEqual(error as? ExpressionEvaluatorError, .unsupportedResult)
        }
    }

    func testUnaryMinusAndParenthesesEvaluateCorrectly() throws {
        let result = try ExpressionEvaluator.evaluate("-(1+2)")
        XCTAssertEqual(canonicalNumber(result), "-3")
    }

    func testCommaDecimalInputIsAccepted() throws {
        let result = try ExpressionEvaluator.evaluate("1,5+2")
        XCTAssertEqual(canonicalNumber(result), "3.5")
    }

    func testMalformedExpressionThrowsInvalidExpression() {
        XCTAssertThrowsError(try ExpressionEvaluator.evaluate("1++")) { error in
            XCTAssertEqual(error as? ExpressionEvaluatorError, .invalidExpression)
        }
    }

    private func canonicalNumber(_ text: String) -> String {
        text.replacingOccurrences(of: ",", with: ".")
    }
}
