## Problem

`detect_layout_issues` lists pages with an empty bottom, and `get_page_metrics` gives the same number for one page. Both measure from the last piece of text on the page. On a page with a page number that is the page number, so the distance is always small and a page whose text stops near the top is never listed.

## Root Cause

Both tools take the last of all lines PDFKit gives for a page. Page numbers and running footers are lines like any other and come last. The height is also divided by the height of the page without regard to where the page begins.

## Proposed Solution

`PageLayout` already tells running headers, running footers and page numbers from the text. It now also says how far the last line above the footer stands from the lower edge of the page, and both tools use that. A drawing below the last line, such as a figure without a caption or the background of a slide, is mentioned next to the number and not judged. A rotated page is not measured.

## Non-Goals

- The limits of 35 and 30 percent, and the measure of white space on a whole page.
- Empty space between the text and a note at the bottom: the note is the last line.
- Telling a figure from a background.

## Success Criteria

- A short page is listed whether or not it has a page number, a header or a footer.
- No report calls the space empty without saying that something is drawn there.

## Impact

- Affected specs: layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/NewTools.swift, Sources/che-latex-mcp/PageLayout.swift, Tests/che-latex-mcpTests/Fixtures.swift, README.md, CHANGELOG.md
  - New: Tests/che-latex-mcpTests/EmptyBottomTests.swift
