## Why

The review of the first round found sources in which `punct_check` still hid text and said that nothing was found, and pages that `detect_layout_issues` passed over although it could not tell whether they end with a heading. It also found behaviour that no requirement stated.

## What Changes

- `punct_check` reads `%` as an ordinary character in every verbatim command it knows, and pairs all marks of mathematics, environments included, within one paragraph and one group.
- `punct_check` skips the `comment` environment, names the folders it did not enter, and takes time in proportion to the length of the source.
- `detect_layout_issues` lists more kinds of pages as undecided: a long note, a figure or a table below a heading, text in two sizes, and a line that nearby pages repeat.
- The specification now states line numbers in CRLF files, the case of the `.tex` extension, control symbols, and how a short first line relates to the running header.

## Non-Goals

- Verbatim commands and environments that a document defines itself.
- The two rule gaps of `punct_check` noted for later in the issue.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `punct-check`: what is skipped, which paths are named, what a finding says about its place, and time.
- `layout-issues`: when a page is undecided, and what the first line of a page is.

## Impact

- Affected specs: punct-check, layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/LatexSourceMask.swift, Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, README.md, CHANGELOG.md
