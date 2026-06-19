# MenuCalc Spec

## Goal

A fast, great-looking macOS menu bar calculator for quick, everyday calculations.

## Core requirements

- Runs as a menu bar app (NSStatusItem).
- Clicking the menu bar icon toggles a popover.
- The popover contains the calculator UI.
- No normal app window for day-to-day use.
- Light and dark mode supported automatically.

## Calculator behavior (v1)

- Calculator-style display, not a traditional text field.
- Build expressions through the keypad, keyboard shortcuts, or paste.
- Show the previous expression in a smaller top line and the active value/result in the main display.
- Evaluate when the user presses Enter or `=`.
- If the expression ends with one dangling operator, soften it on `=` instead of erroring.
- Show an error state for malformed expressions that cannot be softened.
- Percent uses the current additive/subtractive expression as its base, so `50 + 10%` evaluates as `55`; standalone and multiplicative percentages still convert the trailing number to a decimal percent.

## Clipboard (v1)

- Support paste from the clipboard through `Cmd+V` and the display context menu.
- Support copying the current result from the display context menu.

## Keyboard

- Enter: evaluate.
- Esc: close the popover.
- Cmd+L: clear input.
- Cmd+V: paste an expression.

## UX and look

- Native macOS `NSPopover` chrome with a custom calculator keypad and display.
- Compact fixed-size popover, clean spacing, readable monospaced digits.
- Keep the main surface focused on display plus keypad; avoid secondary panels by default.
- Works well with trackpad and keyboard.

## Non-goals for v1

- No unit conversion, currency, or scientific functions.
- No rich text editing or cursor-based expression editing.
- No visible history browser in the main surface.
- No networking.
- No accounts or sign-in.
- No iOS version.
