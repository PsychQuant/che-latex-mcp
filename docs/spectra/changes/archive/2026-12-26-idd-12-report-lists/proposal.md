## Problem

A `page_range` that is not text is passed over: the tools check the whole document and can say ✅. A digit with a combining mark counts as a page number, a line end is allowed around a part and not around a number, and the reason for a backwards range of very large numbers is wrong. Many overlapping parts take minutes.

The reports of `page_range` and of `punct_check` hold text from outside the program. A part of a range, or the name of a file, that holds a line end can add a line such as ✅ to the report, and the lists of such parts and names have no limit.

## Root Cause

The argument is read as a string only, and nil means "no range". The digits are compared by `Character`. Numbers above the limit of `Int` all become the same number. Each page of each part goes into a set. The reports write foreign text as it is, one line for each item.

## Proposed Solution

- A number is a page, the elements of a list are parts, and any other value is reported as a part that is not a page number.
- Digits are checked by Unicode scalar, and numbers are compared as text, so that numbers of any length have an order. Spaces and line ends mean nothing around parts and around numbers.
- The pages are kept as a set of ranges.
- One type, `ReportList`, writes the lists of both tools: foreign text stands on one line with escapes, and a list shows 20 items, then how many there are and how many are not listed.

## Non-Goals

- The schema of the tools, which still says that `page_range` is a string.
- The names and lists in the reports of other tools, and the number of files with findings.

## Success Criteria

- No value of `page_range` is passed over without a word.
- No part of a range and no name of a file adds a line to a report of these tools.
- Each of these lists has at most 21 lines, and the total is known.

## Impact

- Affected specs: page-range, punct-check
- Affected code:
  - New: Sources/che-latex-mcp/ReportList.swift
  - Modified: Sources/che-latex-mcp/PageRange.swift, Sources/che-latex-mcp/LatexMCPApp.swift, Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/PageRangeTests.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, README.md, CHANGELOG.md
