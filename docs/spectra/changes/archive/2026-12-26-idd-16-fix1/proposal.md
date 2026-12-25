## Problem

The first review of this issue found that the new text on crop boxes was wrong, that `extract_blocks` still ended the server on a page of ordinary size with an extremely large glyph, that `compile_chunk` made no image of a very large page and did not say why, and that `compare_pdfs` reported pages of different sizes as unchanged.

## Root Cause

PDFKit does not return text outside the crop box. The places of text were turned into `Int` without a check. `compile_chunk` used the shared drawing function without asking for the reason. `compare_pdfs` skipped every page whose images it could not compare.

## Proposed Solution

The documents say that text outside the crop box does not count. `extract_blocks` writes numbers without `Int`. `compile_chunk` gives the reason. `compare_pdfs` lists pages of different sizes as different and pages without an image as not compared. An image has at most 200,000 pixels on a side, because PDFKit draws longer ones wrong.

## Non-Goals

- Measuring the visible part of a page with a crop box.
- The memory `compare_pdfs` needs for large pages within the limits.

## Success Criteria

- Every page that was not compared is named, and a clean sentence never covers it.
- No text on a page ends the server.

## Impact

- Affected specs: page-size
- Affected code:
  - Modified: Sources/che-latex-mcp/PageSize.swift, Sources/che-latex-mcp/PageRange.swift, Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/PageSizeTests.swift, Tests/che-latex-mcpTests/Fixtures.swift, README.md, CHANGELOG.md
