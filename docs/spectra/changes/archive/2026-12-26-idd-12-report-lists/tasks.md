## 1. Tests, each seen to fail first

- [x] 1.1 Tests of the new and changed Examples of the requirements "Every part of a page range is used or reported" and "A report says that no page was processed", in `PageRangeTests.swift`; verification: `swift test --filter PageRangeTests` fails before 2.1 and passes after it
- [x] 1.2 Tests of the Examples "names with line ends" and "more places than a list shows" of the requirement "Files that were not checked are named", in `PunctCheckTests.swift`; verification: `swift test --filter PunctCheckToolTests` fails before 2.2 and passes after it

## 2. The reading and the reports

- [x] 2.1 `page_range` reads numbers and lists, takes only the digits 0 to 9, compares numbers of any length, and its report keeps each part on one line and lists at most 20; verification: the tests of 1.1
- [x] 2.2 `punct_check` keeps each name on one line and lists at most 20 entries of what was not checked and of what was skipped; verification: the tests of 1.2

## 3. Documents

- [x] 3.1 `README.md` and `CHANGELOG.md` say how a range that ends after the last page, a number and a list are read, and that the lists have a limit; verification: content review against the specification
