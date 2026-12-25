## Problem

A `page_range` such as `7-5` or `5-` ends the server, and every later call on the same connection stays without an answer. A range that names no page of the document, such as `90-95` or `abc`, is answered as if the pages had been checked: `detect_layout_issues` and `find_overlaps` show ✅, `compare_pdfs` says that nothing changed, and `preview_range` says 0 of 0 succeeded. A PDF that needs a password is reported as clean, or ends the server when no range is given and its number of pages cannot be read.

## Root Cause

`parsePageRange` returns only a list of page numbers. It reads a missing number as 0, builds the range from the two numbers without looking at their order, and drops everything it cannot use. The tools cannot tell an empty list from a document without findings. Without a range, three tools build the range from 1 to the number of pages, which stops the program when that number is 0.

## Proposed Solution

One type reads a `page_range` for all tools. It cuts a range to the pages of the document before it counts through it, and gives back the pages together with every part that was not used as written and the reason. The tools process the pages they got, list the other parts, and say so when no page is left. Before that, each tool says so when the PDF needs a password or has no pages.

## Non-Goals

- New ways to write a range, such as `5-` for the last page, full-width commas or an en dash. They are reported as unreadable.
- Tools that take one `page_number`.
- What `compare_pdfs` says about pages of different sizes, which is tracked in issue 11.

## Success Criteria

- No `page_range` ends the server or keeps it busy, whatever its numbers are.
- Every part of a `page_range` that was not used as written is in the report.
- No report shows ✅ when no page was checked.

## Impact

- Affected specs: page-range (new)
- Affected code:
  - Modified: Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/Fixtures.swift, README.md, CHANGELOG.md
  - New: Sources/che-latex-mcp/PageRange.swift, Tests/che-latex-mcpTests/PageRangeTests.swift
