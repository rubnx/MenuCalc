# Repository Guidelines

## Project Structure & Module Organization

`MenuCalc/` contains the macOS app source. Keep SwiftUI views in `CalculatorView.swift` and `KeypadView.swift`, app-shell code in `MenuCalcApp.swift` and `StatusBarController.swift`, and calculation logic in `CalculatorViewModel.swift` and `ExpressionEvaluator.swift`. Store icons and colors in `MenuCalc/Assets.xcassets/`. `MenuCalc.xcodeproj/` holds the Xcode project, `docs/` contains product and UI notes, and `dist/` is for built artifacts such as `MenuCalc.app.zip`.

## Build, Test, and Development Commands

Open the project in Xcode with `open MenuCalc.xcodeproj`. For CLI builds, use `xcodebuild -project MenuCalc.xcodeproj -scheme MenuCalc -configuration Debug build`; this succeeds in the current repo. List schemes and configurations with `xcodebuild -list -project MenuCalc.xcodeproj`. There is no test target yet, so `xcodebuild test` will not run until one is added.

## Coding Style & Naming Conventions

Follow existing Swift conventions: 4-space indentation, one primary type per file, and `UpperCamelCase` for types with `lowerCamelCase` for properties and methods. Keep UI code declarative and lightweight; business logic belongs in the view model or evaluator, matching `docs/ARCHITECTURE.md`. Prefer native Swift and system frameworks over third-party dependencies. Use semantic styling where possible and avoid scattering calculator logic across views.

## Testing Guidelines

This repository currently has no automated test bundle. When adding tests, create a dedicated `MenuCalcTests` target and keep evaluator coverage first, especially for parsing, invalid input, formatting, and history behavior. Name files after the unit under test, for example `ExpressionEvaluatorTests.swift`, and use method names like `testEvaluateRejectsInvalidExpression()`.

## Commit & Pull Request Guidelines

Git history currently starts with a single `Initial Commit`, so there is no strong legacy convention yet. Use short, imperative commit subjects such as `Add percent key behavior` or `Refine popover layout`. Pull requests should describe the user-visible change, note any architectural impact, link related issues, and include screenshots or short recordings for UI updates.

## Configuration & Release Notes

The app is a sandboxed macOS menu bar app with no network layer in v1. Keep bundle, signing, and asset changes inside Xcode project settings unless the change is intentional and reviewed.

## Communication Style

- Be concise.
- Be precise.
- No fluff.
- Highlight risks when relevant.
- When completing a task that includes technical implementation details, provide two clearly separated sections:
  - **Technical Summary:** Concise explanation using precise engineering terminology.
  - **Plain Language Summary:** Clearly separated with a visible divider and section title. Re-explain the outcome in simple, non-technical language. Do not repeat jargon. Focus on what changed, why it matters, and any risks. Ensure it is understandable to a non-technical stakeholder.
