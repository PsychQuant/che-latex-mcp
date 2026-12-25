## Why

Three reviews in a row found pages on which `detect_layout_issues` passed over a heading with a figure or a table below it. Whether text follows a figure cannot be read from the page with the data the tool has. The maintainer decided to drop that judgement: the tool looks at the last line of a page only, and says what it did not check. The third review also found that a bold heading with a formula in it was neither reported nor listed, and that `\begin{comment}` in the definition of a macro hid the text after it.

## What Changes

- The rule that listed a heading above a figure or a table is removed. Every report says that such pages were not checked.
- A short last line counts as ordinary text only when nothing in it is bold and the weight of every letter is known.
- A caption is not a heading.
- The `comment` environment begins only at the start of a line.

## Non-Goals

- Finding out whether text follows a figure or a table at the bottom of a page.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `layout-issues`: what the tool does not judge, and which last lines are undecided.
- `punct-check`: where the `comment` environment begins.

## Impact

- Affected specs: layout-issues, punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Sources/che-latex-mcp/LatexSourceMask.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, README.md, CHANGELOG.md
