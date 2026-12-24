## 1. punct_check

- [x] 1.1 Tests of the requirement "Files that were not checked are named", one for each Example, in `PunctCheckTests.swift`
- [x] 1.2 Tests of the requirement "Skipped text ends where LaTeX ends it", one for each Example, in `PunctCheckTests.swift`
- [x] 1.3 `LatexSourceMask.swift` marks escapes, comments, verbatim text and URLs before it pairs mathematics, and `SourceCheck.halfwidthPunctuation` uses it
- [x] 1.4 `punct_check` refuses, names or counts the files it did not check

## 2. detect_layout_issues

- [x] 2.1 Tests of the requirement "A heading at the bottom of a page is reported", with a range that does not start at page 1 and with the last page, in `LayoutIssueTests.swift`
- [x] 2.2 Tests of the requirement "An undecided page is listed with the reason" in `LayoutIssueTests.swift`
- [x] 2.3 Tests of the requirement "A short first line is not a widow heading" in `LayoutIssueTests.swift`
- [x] 2.4 `PageLayout.swift` reads font size and weight, removes running lines and judges the last line
- [x] 2.5 `detect_layout_issues` and `get_page_metrics` report with the new sections and words

## 3. Documents

- [x] 3.1 Tool descriptions, `README.md` and `CHANGELOG.md` describe the new behaviour and its limits
