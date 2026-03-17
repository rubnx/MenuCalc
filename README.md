# MenuCalc

MenuCalc is a compact macOS menu bar calculator built with SwiftUI and AppKit. It lives in the menu bar, opens in a native `NSPopover`, and focuses on fast everyday calculations without a full app window.

<img src="docs/images/MenuCalc.png" alt="MenuCalc screenshot" width="420" />

## Features

- Native macOS menu bar app with `NSStatusItem` + `NSPopover`
- Calculator-style display with large monospaced result text
- Keypad, keyboard shortcut, and paste-based expression entry
- Custom expression parser and evaluator
- Forgiving `=` behavior for a single trailing operator like `12 +`
- Copy result and paste expression from the display context menu

## Project Structure

- `MenuCalc/`: app source
- `MenuCalcApp.swift`: app entry point
- `StatusBarController.swift`: menu bar item and popover lifecycle
- `CalculatorView.swift` and `KeypadView.swift`: SwiftUI UI
- `CalculatorViewModel.swift`: input, display, clipboard, and evaluation state
- `ExpressionEvaluator.swift`: parser/evaluator
- `MenuCalcTests/`: unit tests for evaluator and view-model behavior
- `docs/`: product, UI, and architecture notes

## Requirements

- macOS
- Xcode 17 or newer

## Build And Run

Open the project in Xcode:

```bash
open MenuCalc.xcodeproj
```

Build from the command line:

```bash
xcodebuild -project MenuCalc.xcodeproj -scheme MenuCalc -configuration Debug build
```

Run tests:

```bash
xcodebuild test -project MenuCalc.xcodeproj -scheme MenuCalc -configuration Debug -destination 'platform=macOS,arch=x86_64'
```

## Keyboard Shortcuts

- `Enter` or `=`: evaluate
- `Esc`: close the popover
- `Cmd+L`: clear
- `Cmd+V`: paste expression
- `Delete`: backspace

## Notes

- v1 intentionally does not include scientific functions, conversions, networking, or a full text field with cursor editing.
- The current test suite covers the evaluator and key editing/evaluation state transitions.
