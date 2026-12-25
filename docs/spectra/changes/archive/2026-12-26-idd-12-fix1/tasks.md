## 1. Tests

- [x] 1.1 Tests of the requirement "Every part of a page range is used or reported" through a client and the server, with values as a client sends them, in `PageRangeTests.swift`; verification: `swift test --filter PageRangeTests` fails when a tool reads the range with `.stringValue`, and fails before 2.1 for a number above the limit of `Int` and for a data URL

## 2. The fixes

- [x] 2.1 A whole number of any size is listed without an exponent, and a data URL as `data:`; the server is made in `makeServer()`; verification: the tests of 1.1

## 3. Documents

- [x] 3.1 The requirement "Files that were not checked are named" and `CHANGELOG.md` agree with the limit of the lists, and the specification of `page_range` counts code points; verification: content review against the program
