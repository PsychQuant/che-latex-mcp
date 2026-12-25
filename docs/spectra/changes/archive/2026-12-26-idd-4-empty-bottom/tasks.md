## 1. Tests, each seen to fail first

- [x] 1.1 `Fixtures.swift` makes a page whose lower left corner is not at zero; verification: the test of that Example in 1.2 reads it
- [x] 1.2 Tests of the requirement "The empty bottom of a page is measured from its last line", one for each of its Examples, in `EmptyBottomTests.swift`; verification: `swift test --filter EmptyBottomTests` fails before 2.2 and passes after it

## 2. Measuring from the last line

- [x] 2.1 `PageLayout` says how far the last line above the running footer stands from the lower edge, and whether something is drawn below it; verification: the tests of 1.2, and the tests of widow headings still pass
- [x] 2.2 `detect_layout_issues` and `get_page_metrics` report that distance and mention what is drawn below the line; verification: the tests of 1.2

## 3. Documents

- [x] 3.1 The tool description, `README.md` and `CHANGELOG.md` say from where the distance is measured and what is not judged; verification: content review against the specification
