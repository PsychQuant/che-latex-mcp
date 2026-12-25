## Problem

The first review found that no test calls a tool through the server, so that the places where `page_range` is read could go back to the old way unseen. It also found that a whole number above the limit of `Int` is listed as `1e+20` with the wrong reason, that a text which is a data URL is called "not text", that the cut of a listed part counts code points while the specification says characters, and that the specification of `punct_check` still asks for every entry although its lists now have a limit.

## Root Cause

The tests call the functions behind the tools. The protocol library turns large numbers into floating-point numbers and data URLs into data before a tool sees them. The sentences on the lists of `punct_check` were written before the limit.

## Proposed Solution

The server is made in a function of its own, so that a test can connect a client to it in memory. A whole number is written without an exponent. A data URL is listed as `data:`. The specifications say what the program counts and lists.

## Non-Goals

- Names with line ends in the paths that the PDF tools print.
- Arguments that the protocol library cannot decode.

## Success Criteria

- A test fails when a tool passes over a `page_range` that is not text.

## Impact

- Affected specs: page-range, punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/LatexMCPApp.swift, Sources/che-latex-mcp/PageRange.swift, Tests/che-latex-mcpTests/PageRangeTests.swift, CHANGELOG.md
