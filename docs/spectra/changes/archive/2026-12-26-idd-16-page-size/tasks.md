## 1. Tests

- [x] 1.1 Tests of the requirements "A page whose size cannot be used is named with the reason", "An image is made only in a size that can be held" and "Sizes are those of the whole sheet" in `PageSizeTests.swift`; verification: `swift test --filter PageSizeTests` fails before 2.1 and passes after it
- [x] 1.2 The test of the Example "a page larger than the format allows" of the requirement "An undecided page is listed with the reason" uses a checked page only; verification: `swift test --filter LayoutIssueTests`

## 2. The checks

- [x] 2.1 `PageSize.swift` says why the size of a page cannot be used and why no image can be made of it, and every tool that turns a size into an `Int` asks it first; verification: the tests of 1.1
- [x] 2.2 `PageSelection` leaves out and lists the pages that cannot be processed, for `detect_layout_issues`, `find_overlaps`, `compare_pdfs` and `preview_range`; verification: the tests of 1.1

## 3. Documents

- [x] 3.1 `README.md` and `CHANGELOG.md` give the limits and say that sizes are those of the whole sheet; verification: content review against the specification
