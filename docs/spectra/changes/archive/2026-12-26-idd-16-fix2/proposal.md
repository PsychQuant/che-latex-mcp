## Problem

The second review found that `detect_layout_issues` still sees what lies outside the crop box of a page when it looks for a drawing below a heading: the heading becomes undecided, although the README says that nothing outside the crop box counts. It also found that two sizes that differ by less than 0.001 points are printed alike.

## Root Cause

The image in which a drawing is looked for is that of the whole sheet, and all of it was looked at. Sizes were printed with six digits.

## Proposed Solution

Only the part of the image inside the crop box is looked at. Sizes are printed with up to eight digits.

## Non-Goals

- The findings of the second review that were there before this issue: they have issues of their own.

## Success Criteria

- A page with text or a drawing outside its crop box gives the report of the page without them.

## Impact

- Affected specs: page-size
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/PageSize.swift, Tests/che-latex-mcpTests/PageSizeTests.swift, README.md, CHANGELOG.md
