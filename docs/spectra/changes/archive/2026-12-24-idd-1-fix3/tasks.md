## 1. punct_check

- [x] 1.1 Test of `\begin{comment}` in the definition of a macro, in `PunctCheckTests.swift`
- [x] 1.2 `LatexSourceMask.swift` skips a `comment` environment only when it begins at the start of a line

## 2. detect_layout_issues

- [x] 2.1 Tests of lines that are bold in part, of contents below a heading and of the note in every report, in `LayoutIssueTests.swift`
- [x] 2.2 `PageLayout.swift` no longer looks for a heading above a figure, and tells lines that are bold in part or whose weight is known in part from ordinary text
- [x] 2.3 The report in `NewTools.swift` says which pages were not checked

## 3. Documents

- [x] 3.1 `README.md`, `CHANGELOG.md` and the description of the tool say what is not checked
