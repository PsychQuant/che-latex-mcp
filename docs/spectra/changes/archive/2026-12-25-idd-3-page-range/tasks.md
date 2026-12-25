## 1. Tests, each seen to fail first

- [x] 1.1 `Fixtures.swift` makes a PDF that needs a password and one whose page tree is empty; verification: the tests of 1.3 open both
- [x] 1.2 Tests of the requirement "Every part of a page range is used or reported", one for each of its Examples, call the four tools in `PageRangeTests.swift`; verification: `swift test --filter PageRangeTests` fails before 2.1 and passes after 2.2
- [x] 1.3 Tests of the requirement "A report says that no page was processed", one for each of its Examples, in `PageRangeTests.swift`; verification: as for 1.2

## 2. Reading a page range

- [x] 2.1 `PageSelection` in `PageRange.swift` gives the pages a range names and the parts that were not used as written, without counting through numbers outside the document; verification: the random and the boundary tests of 1.2
- [x] 2.2 `detect_layout_issues`, `find_overlaps`, `compare_pdfs` and `preview_range` process those pages, list the other parts, and say with ❌ when no page is left, the PDF needs a password or it has no pages; `compile_diff` does the same through `compare_pdfs`; verification: the tests of 1.2 and 1.3

## 3. Documents

- [x] 3.1 The tool descriptions, `README.md` and `CHANGELOG.md` say how a range is written and what the report says about other parts; verification: content review against the specification
