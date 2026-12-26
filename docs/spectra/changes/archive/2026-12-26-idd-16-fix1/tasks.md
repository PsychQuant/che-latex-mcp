## 1. Tests

- [x] 1.1 Tests of the requirements "A page that was not compared is not reported as unchanged", "A page whose size cannot be used is named with the reason", "An image is made only in a size that can be held" and "Sizes are those of the whole sheet" in `PageSizeTests.swift`; verification: `swift test --filter PageSizeTests` fails on 349ae8b and passes after 2.2

## 2. The fixes

- [x] 2.1 `extract_blocks` writes places and sizes without `Int`, and `compile_chunk` gives the reason when it makes no image; verification: the tests of 1.1
- [x] 2.2 `compare_pdfs` lists pages of different sizes as different and pages without an image as not compared; verification: the tests of 1.1

## 3. Documents

- [x] 3.1 `README.md` and `CHANGELOG.md` say that text outside the crop box does not count, and name the tools and the limits; verification: content review against the specification
