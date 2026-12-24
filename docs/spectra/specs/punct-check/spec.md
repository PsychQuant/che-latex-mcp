# punct-check Specification

## Purpose

`punct_check` finds half-width punctuation next to CJK text in LaTeX sources. This capability says which text it reads, which text it skips, and what it says about files it did not check.

## Requirements

### Requirement: Files that were not checked are named
`punct_check` SHALL check only `.tex` files. For a single file that is not a `.tex` file, or that cannot be read as UTF-8 text, it SHALL return an error and SHALL NOT report the file as clean. For a directory, it SHALL name each `.tex` file it could not read, and it SHALL say so when it scanned no file.

#### Scenario: A single file
- **WHEN** the source path is one file
- **THEN** the file is checked, or the report says why it was not

##### Example: a file that is not LaTeX source
- **GIVEN** `paper.docx` whose content is `例如:乙`
- **WHEN** `punct_check` is called with its path
- **THEN** the report starts with `❌` and names `paper.docx`

##### Example: a source that is not UTF-8
- **GIVEN** `a.tex` with bytes that are not UTF-8
- **WHEN** `punct_check` is called with its path
- **THEN** the report starts with `❌` and says the file cannot be read

#### Scenario: A directory
- **WHEN** the source path is a directory
- **THEN** the report covers the `.tex` files below it and names those it could not read

##### Example: one unreadable file
- **GIVEN** `good.tex` without findings and `sub/bad.tex` that is not UTF-8
- **WHEN** `punct_check` is called with the directory
- **THEN** the report names `bad.tex` as not checked and does not say that nothing was found

##### Example: no LaTeX source
- **GIVEN** a directory with `notes.md` and `99_archive/old.tex`
- **WHEN** `punct_check` is called with the directory
- **THEN** the report says that no file was scanned

---
### Requirement: Skipped text ends where LaTeX ends it
`punct_check` SHALL skip mathematics, comments and the address of a URL command, and SHALL check all other text. An escaped mark, a mark in a comment and a mark in verbatim text SHALL NOT open or close mathematics. An opening mark without its closing mark in the same paragraph SHALL NOT hide any text.

#### Scenario: Marks that open nothing
- **WHEN** a line holds an escaped or unpaired mark
- **THEN** the text after it is still checked

##### Example: an escaped dollar sign
- **GIVEN** `這是\$100的例子`, then a line `例如:乙`
- **WHEN** the source is scanned
- **THEN** the colon on line 2 is reported

#### Scenario: Text that is skipped
- **WHEN** punctuation stands in mathematics, in a comment or in a URL
- **THEN** it is not reported

##### Example: display mathematics and a comment at the end of a line
- **GIVEN** `式 \[甲,乙\] 完` and `內容 % 註:說明`
- **WHEN** each source is scanned
- **THEN** nothing is reported

##### Example: text after skipped text
- **GIVEN** `$a$,乙`
- **WHEN** the source is scanned
- **THEN** the comma is reported
