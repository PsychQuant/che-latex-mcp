## 1. Tests, each seen to fail first

- [x] 1.1 Tests of the new Examples of the requirement "The empty bottom of a page is measured from its last line" in `EmptyBottomTests.swift`, and the percentage that `detect_layout_issues` prints; verification: `swift test --filter EmptyBottomTests` fails before 2.1 and passes after it
- [x] 1.2 A test in `LayoutIssueTests.swift` that a page without text and with a thin band at its upper edge is undecided; verification: it fails before 2.2 and passes after it

## 2. The footer of the measure

- [x] 2.1 `PageLayout` looks for the footer in the lowest fifth of the page and leaves out nearby pages that show the same page; the lines are counted by height; verification: the tests of 1.1
- [x] 2.2 The check for a heading at the bottom is as it was before this issue; verification: the test of 1.2, and `git diff` of that function against the main branch is empty
- [x] 2.3 The image of the page is freed after each page; verification: the peak memory on a document with 600 short pages

## 3. Documents

- [x] 3.1 `README.md` and `CHANGELOG.md` say which lines are a footer; verification: content review against the specification
