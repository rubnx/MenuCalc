import AppKit
import XCTest

@MainActor
final class CalculatorViewModelTests: XCTestCase {
    private var retainedObjects: [AnyObject] = []

    override func tearDown() {
        retainedObjects.removeAll()
        super.tearDown()
    }

    func testEvaluateSoftensSingleTrailingOperator() {
        let viewModel = makeViewModel()

        viewModel.appendToken("1")
        viewModel.appendToken("2")
        viewModel.appendToken("+")
        viewModel.evaluate()

        XCTAssertTrue(viewModel.justEvaluated)
        XCTAssertEqual(viewModel.primaryDisplayText, "12")
        XCTAssertEqual(viewModel.secondaryDisplayText, "12")
    }

    func testDigitAfterEvaluationStartsFreshExpression() {
        let viewModel = makeViewModel()

        enter("8+1", into: viewModel)
        viewModel.evaluate()
        viewModel.appendToken("2")

        XCTAssertFalse(viewModel.justEvaluated)
        XCTAssertEqual(viewModel.expression, "2")
        XCTAssertEqual(viewModel.primaryDisplayText, "2")
        XCTAssertEqual(viewModel.secondaryDisplayText, " ")
    }

    func testOperatorAfterEvaluationContinuesFromResult() {
        let viewModel = makeViewModel()

        enter("8+1", into: viewModel)
        viewModel.evaluate()
        viewModel.appendToken("+")

        XCTAssertFalse(viewModel.justEvaluated)
        XCTAssertEqual(viewModel.expression, "9 + ")
        XCTAssertEqual(viewModel.primaryDisplayText, "9 +")
        XCTAssertEqual(viewModel.secondaryDisplayText, "8 + 1")
    }

    func testPasteNormalizesSupportedSymbols() {
        let pasteboard = FakePasteboard(initialString: "1,5 × 2\n")
        retainForTestLifetime(pasteboard)

        let viewModel = CalculatorViewModel(pasteboard: pasteboard)
        retainForTestLifetime(viewModel)
        viewModel.pasteExpression()

        XCTAssertEqual(viewModel.expression, "1.5 * 2")
        XCTAssertEqual(
            viewModel.primaryDisplayText.replacingOccurrences(of: ",", with: "."),
            "1.5 × 2"
        )
    }

    func testCopyResultWritesToPasteboard() {
        let pasteboard = FakePasteboard()
        retainForTestLifetime(pasteboard)
        let viewModel = CalculatorViewModel(pasteboard: pasteboard)
        retainForTestLifetime(viewModel)

        enter("1+2", into: viewModel)
        viewModel.evaluate()
        viewModel.copyResult()

        XCTAssertEqual(pasteboard.storedString, "3")
    }

    func testToggleSignTransformsTrailingNumber() {
        let viewModel = makeViewModel()

        enter("12+3", into: viewModel)
        viewModel.toggleSign()

        XCTAssertEqual(viewModel.expression, "12 + -3")
        XCTAssertEqual(viewModel.primaryDisplayText, "12 + − 3")
    }

    func testApplyPercentTransformsTrailingNumber() {
        let viewModel = makeViewModel()

        enter("50", into: viewModel)
        viewModel.applyPercent()

        XCTAssertEqual(viewModel.expression, "0.5")
        XCTAssertEqual(
            viewModel.primaryDisplayText.replacingOccurrences(of: ",", with: "."),
            "0.5"
        )
    }

    func testToggleParenthesesClosesAnOpenGroup() {
        let viewModel = makeViewModel()

        enter("(1+2", into: viewModel)
        viewModel.toggleParentheses()

        XCTAssertEqual(viewModel.expression, "(1 + 2)")
        XCTAssertEqual(viewModel.primaryDisplayText, "( 1 + 2 )")
    }

    func testBackspaceAfterEvaluationClearsDisplayedResult() {
        let viewModel = makeViewModel()

        enter("1+2", into: viewModel)
        viewModel.evaluate()
        viewModel.backspace()

        XCTAssertFalse(viewModel.justEvaluated)
        XCTAssertEqual(viewModel.expression, "")
        XCTAssertEqual(viewModel.primaryDisplayText, "0")
        XCTAssertEqual(viewModel.secondaryDisplayText, " ")
    }

    func testMalformedPastedExpressionShowsErrorOnEvaluate() {
        let pasteboard = FakePasteboard(initialString: "12 + * /")
        retainForTestLifetime(pasteboard)

        let viewModel = CalculatorViewModel(pasteboard: pasteboard)
        retainForTestLifetime(viewModel)
        viewModel.pasteExpression()
        viewModel.evaluate()

        XCTAssertFalse(viewModel.justEvaluated)
        XCTAssertEqual(viewModel.expression, "12 + * /")
        XCTAssertNotNil(viewModel.errorMessage)
    }

    private func enter(_ expression: String, into viewModel: CalculatorViewModel) {
        for character in expression {
            viewModel.appendToken(String(character))
        }
    }

    private func makeViewModel() -> CalculatorViewModel {
        let pasteboard = FakePasteboard()
        retainForTestLifetime(pasteboard)

        let viewModel = CalculatorViewModel(pasteboard: pasteboard)
        retainForTestLifetime(viewModel)
        return viewModel
    }

    private func retainForTestLifetime(_ object: AnyObject) {
        retainedObjects.append(object)
    }
}

private final class FakePasteboard: PasteboardControlling {
    private(set) var storedString: String?

    init(initialString: String? = nil) {
        storedString = initialString
    }

    @discardableResult
    func clearContents() -> Int {
        storedString = nil
        return 1
    }

    @discardableResult
    func setString(_ string: String, forType dataType: NSPasteboard.PasteboardType) -> Bool {
        guard dataType == .string else { return false }
        storedString = string
        return true
    }

    func string(forType dataType: NSPasteboard.PasteboardType) -> String? {
        guard dataType == .string else { return nil }
        return storedString
    }
}
