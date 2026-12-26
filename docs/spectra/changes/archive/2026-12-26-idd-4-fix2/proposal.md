## Problem

The second review found that a note that every step of a slide shows is still taken for the running footer from the second step on: the slide is said to be 31 to 74 percent empty where 4 to 17 percent is right. It also found that a page with only running lines between very short pages is measured from its footer, that the pages to compare with are looked for again for every line, and that the documents do not say in which cases a footer and the text are told apart wrongly.

## Root Cause

A page was compared with the two pages on each side, and only those that repeat all of its lines were left out. The next step of a slide does that, but the step before does not: it has fewer lines.

## Proposed Solution

Steps of a slide are recognised in both directions, and the footer is looked for on the nearest pages that show something else. The list of these pages is kept for each page. The specification and the README say which cases stay wrong.

## Non-Goals

- Slides that replace what they show, and equal notes on different pages: nothing in the text tells them from a footer.
- The time for drawing each short page once more, which finds figures below the text.

## Success Criteria

- A note on every step of a slide is the last line of each step.
- The pages used in both reviews give the right distance, or the case is named in the README.

## Impact

- Affected specs: layout-issues
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Tests/che-latex-mcpTests/EmptyBottomTests.swift, README.md, CHANGELOG.md
