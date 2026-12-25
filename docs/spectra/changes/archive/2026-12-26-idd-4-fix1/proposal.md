## Problem

On slides that show one more item at a time, and on pages that are the same as the next one, the tools call the lower part of the page empty although text stands there, or measure from the footer. A page without text and with a thin band at its upper edge is no longer listed as undecided.

## Root Cause

Every line that a nearby page has too was taken for a running header or footer, wherever it stands, up to four of them, and none when there are more. On such slides those lines are the text. The check for a heading at the bottom of a page was changed to share the new measure, which leaves out the upper three points of the page.

## Proposed Solution

The measure of the empty bottom looks for a running footer only in the lowest fifth of the page, and does not count a nearby page that shows the same page with the same or a few more lines. The check for a heading goes back to what it was.

## Non-Goals

- Running lines in the check for headings and for short first lines.
- The footer of a document of one page, and pages with a crop box.

## Success Criteria

- No page is called empty where a line of text stands, whether or not nearby pages have the same line.
- On such slides with a footer, the distance is that of the last item.

## Impact

- Affected specs: layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/EmptyBottomTests.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, README.md, CHANGELOG.md
