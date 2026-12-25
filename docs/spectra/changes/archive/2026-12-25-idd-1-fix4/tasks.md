## 1. punct_check

- [x] 1.1 Tests of a macro defined over several lines, of a `comment` environment in a group and of the time for many of them, in `PunctCheckTests.swift`
- [x] 1.2 `LatexSourceMask.swift` hides nothing after a `\begin{comment}` whose group ends before `\end{comment}`

## 2. detect_layout_issues

- [x] 2.1 Tests of the marks of list items, of a bold row at the bottom of a table and of a line of unknown weight in a document whose text is bold, in `LayoutIssueTests.swift`
- [x] 2.2 `PageLayout.swift` recognises the marks, and tells an unknown weight before a weight that is bold in part
- [x] 2.3 The report in `NewTools.swift` says that a bold row of a table is reported as a heading

## 3. Documents

- [x] 3.1 `README.md`, `CHANGELOG.md` and the description of the tool state the limits
