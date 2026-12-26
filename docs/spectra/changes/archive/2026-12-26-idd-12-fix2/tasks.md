## 1. Tests

- [x] 1.1 The test of the Example "values and their parts" of the requirement "Every part of a page range is used or reported" checks every row of its table, and a test checks the 40 code points of a listed part, in `PageRangeTests.swift`; verification: `swift test --filter PageRangeTests`

## 2. The reading

- [x] 2.1 `page_range` is read once for all tools in `makeServer()`; verification: the test through the server, and `compile_diff` run by hand

## 3. The specifications

- [x] 3.1 The requirement "Files that were not checked are named" mentions the limit in its Scenario, and the requirement on page ranges says that long numbers are rounded; verification: content review against the program
