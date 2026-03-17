# Architecture

## Guiding idea

Keep a clean split between UI, app shell (menu bar), and business logic (editing/evaluation).

## Files

- MenuCalcApp.swift
  - App entry point.
  - Creates and retains StatusBarController.

- StatusBarController.swift
  - Owns NSStatusItem and NSPopover.
  - Toggles popover on click.
  - Hosts one long-lived SwiftUI tree via NSHostingController.

- CalculatorView.swift
  - SwiftUI display plus keypad composition.
  - No evaluation logic in the view.

- CalculatorViewModel.swift
  - Holds state: expression, result, error, clipboard availability, evaluation mode.
  - Handles editing actions, evaluation, copy, and paste.
  - Calls ExpressionEvaluator.

- ExpressionEvaluator.swift
  - Pure parser/evaluator (no UI or AppKit).
  - Returns either a numeric string result or an error.

- MenuCalcTests/
  - Covers evaluator behavior and key view-model state transitions.

## Rules

- Views stay simple. Logic belongs in the ViewModel or evaluator.
- Keep files small and focused (avoid giant files).
- Make changes incrementally. Keep the project building after each step.
- Prefer system APIs and native Swift types.
- Keep UI state and calculator semantics testable without launching the app shell.
