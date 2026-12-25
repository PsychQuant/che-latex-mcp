## Problem

A PDF can state any number as the size of a page. When a page is about 1e19 points wide or more, `get_page_metrics`, `extract_blocks`, `get_document_info`, `preview_page`, `preview_range` and `compare_pdfs` end the server. A very large `scale` does the same in `preview_range`. Pages with a crop box are measured as whole sheets, and nothing says so.

## Root Cause

The tools turn sizes and positions into `Int` without looking at them. In Swift that ends the program when the number does not fit.

## Proposed Solution

One check says why the size of a page cannot be used, and one says why no image of it can be made at a scale. Every tool that turns a size into an `Int` asks one of them first. Tools for one page return the reason as an error. Tools for several pages leave the page out, list it with the reason and process the others, so that a page that was not compared is not reported as unchanged. `README.md` says that sizes and ratios are those of the whole sheet.

## Non-Goals

- Measuring the visible part of a page with a crop box. It would change the numbers of every cropped PDF.
- A limit on the number of listed pages.
- `get_page_content` and `extract_annotations`, which do not turn a size into an `Int`.

## Success Criteria

- No size of a page and no scale ends the server.
- Every page that was not processed is named with the reason.

## Impact

- Affected specs: page-size (new), layout-issues
- Affected code:
  - New: Sources/che-latex-mcp/PageSize.swift, Tests/che-latex-mcpTests/PageSizeTests.swift
  - Modified: Sources/che-latex-mcp/Helpers.swift, Sources/che-latex-mcp/PageRange.swift, Sources/che-latex-mcp/NewTools.swift, Sources/che-latex-mcp/LatexMCPApp.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, README.md, CHANGELOG.md
