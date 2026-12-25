## Why

The sixth review found that an ordinary item on a beamer slide in the default fonts is listed as undecided when the slide also holds bold text. The fonts are not on this machine, so the weight of the item is not known, and the list of marks that are passed over in that case did not hold `▶`, which beamer puts before its items. A test of the range of the marks did not say which example it belongs to.

## What Changes

- A line in the size of the body text that starts with `▶` is not listed as undecided because of its weight.
- The test of lines that do not start with a mark names its example.

## Non-Goals

- A bold or larger line that starts with `▶`: it stays undecided.
- The three findings of low severity of the sixth review.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `layout-issues`: `▶` is one of the marks that stand before ordinary list items.

## Impact

- Affected specs: layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, README.md
