## Problem

The second review found that the test marked for the Example "values and their parts" does not check every row of the table, that nothing tests how `compile_diff` reads its range or how long a listed part may be, that one sentence on the lists of `punct_check` does not mention their limit, and that the protocol library rounds very long numbers before the program sees them.

## Root Cause

Each of the five tools read `page_range` in a line of its own, and `compile_diff` cannot run in a test without LaTeX. The rows of the table were added after the test.

## Proposed Solution

The range is read once, before the tools are told apart, so that the test through the server covers all of them. The marked test checks every row, and another one the length. The specifications say what is rounded and that the lists have a limit.

## Non-Goals

- Getting back the digits that the protocol library rounds away.

## Success Criteria

- No tool reads `page_range` in a place of its own.

## Impact

- Affected specs: page-range, punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/LatexMCPApp.swift, Tests/che-latex-mcpTests/PageRangeTests.swift
