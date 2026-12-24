## Why

The second review found that `punct_check` read the `\path` of a TikZ drawing as an address and hid the text of its nodes, and that `detect_layout_issues` still passed over a heading when the figure below it holds text of its own.

## What Changes

- An address stands in braces or between two `|`; a command that shares its name with an address command and goes on with something else hides nothing.
- A heading is undecided when graphics or a caption come below it before any text, whatever labels the figure holds.
- A list item is not a heading, `Mix` is not a page number, and a page larger than the PDF format allows is not drawn.
- The specification states the starred verbatim environments and the name under which a linked file is reported.

## Non-Goals

- Tables without a caption and without rules thicker than a line.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `punct-check`: where an address stands, the verbatim environments, and the name of a linked file.
- `layout-issues`: what counts as text below a heading, list items and page numbers.

## Impact

- Affected specs: punct-check, layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/LatexSourceMask.swift, Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, README.md, CHANGELOG.md
