# UI Guidelines

## Layout

- Popover width: 360 pt.
- Popover height: 580 pt.
- Outer padding: 16 pt.
- Spacing between sections: 8 to 12 pt.
- Display block height: about 138 pt.

## Visual Style

- Let the native `NSPopover` provide the outer chrome and arrow.
- Keep the inner calculator language deliberate: dark keypad, warm operator column, rounded keys.
- Use subtle dividers and low-contrast secondary text in the display area.

## Typography

- Secondary expression: medium rounded font with monospaced digits.
- Primary value/result: large rounded font with monospaced digits and aggressive scaling.
- Error text: compact, quiet, and right-aligned.

## Components

- Top-left: compact `+/-` utility control.
- Top-right display: previous expression plus current value/result.
- Main body: 5x4 keypad grid.
- Display area context menu: Paste and Copy Result.

## Interaction

- Enter evaluates.
- `=` evaluates.
- Esc closes the popover.
- Cmd+L clears the input.
- Cmd+V pastes a sanitized expression.
- Clicking outside closes the popover.
- There is no visible text field or cursor editing in v1.
