## 1. punct_check

- [x] 1.1 Tests of "Files that were not checked are named": folders that were not entered, an upper-case extension and a linked directory, in `PunctCheckTests.swift`
- [x] 1.2 Tests of "Skipped text ends where LaTeX ends it": an environment without its end in the paragraph, a percent sign in verbatim text, a control symbol and the comment environment, and sources put together at random, in `PunctCheckTests.swift`
- [x] 1.3 Tests of "A finding names its place in the source" and "Time grows with the length of the source" in `PunctCheckTests.swift`
- [x] 1.4 `LatexSourceMask.swift` reads the source in linear time and pairs marks within a paragraph and a group
- [x] 1.5 `punct_check` names the folders it did not enter

## 2. detect_layout_issues

- [x] 2.1 Tests of "An undecided page is listed with the reason" for the added conditions, in `LayoutIssueTests.swift`
- [x] 2.2 Test of "A short first line is not a widow heading" with a short running header, in `LayoutIssueTests.swift`
- [x] 2.3 `PageLayout.swift` lists the added conditions, and `get_page_metrics` uses its first line

## 3. Documents

- [x] 3.1 `README.md` and `CHANGELOG.md` describe the behaviour and its limits
