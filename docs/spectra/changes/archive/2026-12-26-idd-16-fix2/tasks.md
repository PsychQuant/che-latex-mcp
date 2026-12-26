## 1. Tests

- [x] 1.1 Tests of the new Examples "a heading above a line outside the crop box" and "a crop box that shows nothing of the page" of the requirement "Sizes are those of the whole sheet", and the digits of a size, in `PageSizeTests.swift`; verification: the first and the last fail before 2.1 and 2.2 and pass after them

## 2. The program

- [x] 2.1 `PageInk` looks only inside the crop box, and a crop box that shows nothing does not end the server; verification: the tests of 1.1
- [x] 2.2 A size is printed with up to eight digits; verification: the test of 1.1

## 3. The documents

- [x] 3.1 `README.md` and `CHANGELOG.md` say that drawings outside the crop box do not count either; verification: content review against the specification
