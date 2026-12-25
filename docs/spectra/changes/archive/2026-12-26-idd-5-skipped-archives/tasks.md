## 1. Tests, each seen to fail first

- [x] 1.1 Tests of the requirement "Files that were not checked are named": its Examples "skipped archives" and "a directory inside an archive", and the changed Example "no LaTeX source", in `PunctCheckTests.swift`; verification: `swift test --filter PunctCheckToolTests` fails before 2.1 and passes after it

## 2. The report

- [x] 2.1 `punct_check` lists the files it skipped below a directory, says that it speaks of the checked files when it skipped some, and looks only at names below the directory it was given; verification: the tests of 1.1

## 3. Documents

- [x] 3.1 The tool description, `README.md` and `CHANGELOG.md` say which files are skipped and that the report lists them; verification: content review against the specification
