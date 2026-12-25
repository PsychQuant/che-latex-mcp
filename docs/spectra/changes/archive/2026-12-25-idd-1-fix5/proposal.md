## Why

The fifth review found that the last fix went too far: a heading that starts with a symbol, such as `■研究目的` or `△ABC 的外心`, was taken for a list item and passed over without a word. A mark at the start of a line does not tell a list item from a heading, so the page is now listed as undecided. The review also found that counting the braces in a `comment` environment, which LaTeX does not read, made `punct_check` report text that is commented out, and still missed two forms of definitions.

## What Changes

- A bold or larger last line that starts with a list mark is undecided. It is not reported as a heading and not passed over.
- List marks are ranges of Unicode, stated in the specification and in `README.md`.
- `\begin{comment}` hides nothing in a definition of a macro or an environment. Everywhere else the environment goes on to `\end{comment}`, whatever stands in it.
- `README.md` says that only letters count for the weight of a table row.

## Non-Goals

- Telling a list item from a heading that starts with a symbol.
- Definitions made with commands that are not in the list.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `layout-issues`: what a mark at the start of a line means, and which characters are marks.
- `punct-check`: where a `comment` environment hides nothing.

## Impact

- Affected specs: layout-issues, punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/LatexSourceMask.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, README.md, CHANGELOG.md
