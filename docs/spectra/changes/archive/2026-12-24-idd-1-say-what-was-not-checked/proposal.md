## Why

`punct_check` and `detect_layout_issues` answered "nothing found" in cases where they had not looked. A reader takes that answer for a clean document.

## What Changes

- `punct_check` refuses a single file that is not `.tex`, names the files it could not read, and says when it scanned no file.
- `punct_check` reads escapes and comments before it pairs marks of mathematics; an opening mark without its closing mark hides nothing.
- `detect_layout_issues` looks for a heading in the last line of a page, tells a heading by font size and weight, and lists the pages it cannot decide with the reason.
- A short line at the top of a page is no longer called a widow heading, in `detect_layout_issues` and in `get_page_metrics`.

## Non-Goals

- The two rule gaps of `punct_check` noted for later in the issue.
- Headings at the bottom of the higher column of a two-column page.

## Capabilities

### New Capabilities

- `punct-check`: what the half-width punctuation check reads, skips and refuses.
- `layout-issues`: how headings at the bottom of a page are found and what is listed as undecided.

### Modified Capabilities

(none)

## Impact

- Affected specs: punct-check, layout-issues
- Affected code:
  - New: Sources/che-latex-mcp/LatexSourceMask.swift, Sources/che-latex-mcp/PageLayout.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift
  - Modified: Sources/che-latex-mcp/Helpers.swift, Sources/che-latex-mcp/NewTools.swift, Package.swift, README.md, CHANGELOG.md
