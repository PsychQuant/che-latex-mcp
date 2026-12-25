## Why

The fourth review found two kinds of lines that `detect_layout_issues` reports as headings by mistake: list items with the mark `▶`, which beamer uses by default, and bold last rows of tables. The first can be recognised, although PDFKit often gives no space after the mark. The second cannot be told from a heading by what a PDF holds, so the maintainer decided to keep the judgement and to state the limit. The review also found that `\begin{comment}` on a line of its own in the definition of a macro hid the text after it, and that a line with letters of unknown weight was not listed in a document whose body text is bold.

## What Changes

- Bullets, arrows, geometric shapes, stars, ticks and other dingbats at the start of a line mark a list item, with or without a space after them.
- Every report says that a bold row of a table or bold text in a figure at the bottom of a page is reported as a heading. `README.md` names all the lines that cannot be told from a heading.
- A line with a letter of unknown weight is undecided because of the weight, also when another part of it is bold.
- `\begin{comment}` hides nothing when the group that holds it ends before `\end{comment}`.

## Non-Goals

- Recognising tables, or list items whose mark has no text in the PDF.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `layout-issues`: which lines are list items, which lines cannot be told from a heading, and when the weight of a line is unknown.
- `punct-check`: where a `comment` environment hides nothing.

## Impact

- Affected specs: layout-issues, punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/PageLayout.swift, Sources/che-latex-mcp/NewTools.swift, Sources/che-latex-mcp/LatexSourceMask.swift, Tests/che-latex-mcpTests/Fixtures.swift, Tests/che-latex-mcpTests/LayoutIssueTests.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, README.md, CHANGELOG.md
