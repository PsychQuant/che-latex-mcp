## 1. Tests

- [x] 1.1 Tests of the new Examples "a note on every step of a slide" and "a page of running lines between short pages" of the requirement "The empty bottom of a page is measured from its last line" in `EmptyBottomTests.swift`; verification: both fail before 2.1 and pass after it

## 2. The pages to compare with

- [x] 2.1 `PageLayout` compares a page with the two nearest pages on each side that show another page, and keeps the list for each page; verification: the tests of 1.1, and the PDFs of both reviews before and after the change

## 3. The documents

- [x] 3.1 The specification, `README.md` and `CHANGELOG.md` say which lines are a footer and in which cases it can be wrong; verification: content review against the program
