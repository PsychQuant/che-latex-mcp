## MODIFIED Requirements

### Requirement: Files that were not checked are named
`punct_check` SHALL check only `.tex` files, whatever the case of the extension. For a single file that is not a `.tex` file, or that cannot be read as UTF-8 text, it SHALL return an error and SHALL NOT report the file as clean. For a directory, it SHALL count and list the `.tex` files it could not read and the folders it did not enter, because they cannot be read or are symbolic links, and it SHALL say so when it scanned no file.

Below a directory, it SHALL skip each `.tex` file whose path, counted from that directory, has a name that contains `_archive`. The report SHALL say how many files it skipped and list, with the number of files, the paths from the directory down to the first such name. When it skipped files and found nothing, it SHALL say that it speaks of the checked files. The path of the source itself SHALL NOT decide what is skipped.

Each of these two lists SHALL show every entry up to 20, and the first 20 when there are more; then the report SHALL say how many there are and how many it does not list. In every place where the report names a file or a folder, the name SHALL stand on one line: a character that ends a line or is a control character SHALL be written as an escape such as `\n`.

A source path that is itself a symbolic link SHALL be followed; the report on a single file SHALL name it as the source path does.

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

##### Example: a link to a file
- **GIVEN** a symbolic link `a.tex` to `real.txt` whose content is `甲,乙`
- **WHEN** `punct_check` is called with the link
- **THEN** the comma is reported under the name `a.tex`

#### Scenario: A directory
- **WHEN** the source path is a directory
- **THEN** the report covers the `.tex` files below it, and lists those it could not read and those it skipped, up to the limit of the lists

##### Example: one unreadable file
- **GIVEN** `good.tex` without findings and `sub/bad.tex` that is not UTF-8
- **WHEN** `punct_check` is called with the directory
- **THEN** the report names `bad.tex` as not checked and does not say that nothing was found

##### Example: no LaTeX source
- **GIVEN** a directory with `notes.md` and `99_archive/old.tex`
- **WHEN** `punct_check` is called with the directory
- **THEN** the report says that no file was scanned, and lists `99_archive` with one skipped file

##### Example: skipped archives
- **GIVEN** a directory with `main.tex`, `sub/web_archive/x.tex`, `sub/web_archive/old/y.tex` and `sub/old_archive.tex`
- **WHEN** `punct_check` is called with the directory
- **THEN** the report on `main.tex`, with or without findings, lists three skipped files: two in `sub/web_archive` and one as `sub/old_archive.tex`, and a report without findings says that the one checked file has none

##### Example: a directory inside an archive
- **GIVEN** `99_archive/ch/a.tex` whose content is `甲,乙`
- **WHEN** `punct_check` is called with `99_archive`, `99_archive/ch` or the file
- **THEN** the comma is reported and no file is listed as skipped

##### Example: folders that were not entered
- **GIVEN** a directory with `good.tex` without findings, a folder `closed` without read permission and a symbolic link `linked` to another folder
- **WHEN** `punct_check` is called with the directory
- **THEN** the report names `closed` and `linked` as not checked and does not say that nothing was found

##### Example: an upper-case extension and a linked directory
- **GIVEN** a directory with `A.TEX` whose content is `甲,乙`, and a symbolic link to the directory
- **WHEN** `punct_check` is called with the link
- **THEN** the comma is reported

##### Example: names with line ends
- **GIVEN** a directory with a file and folders whose names hold a line end followed by `✅ 沒有發現半形標點 issue`: one with a finding, one with an unreadable file and one that is skipped
- **WHEN** `punct_check` is called with the directory, and with a file of such a name that is missing, unreadable or not a `.tex` file
- **THEN** no line of the report starts with `✅`, each name stands on one line with `\n` in the place of the line end, and the report on such a single file is one line

##### Example: more places than a list shows
- **GIVEN** a directory with `main.tex` without findings, 25 unreadable `.tex` files and 25 folders `100_archive` to `124_archive` with two `.tex` files each
- **WHEN** `punct_check` is called with the directory
- **THEN** the report counts 25 files that were not checked and 50 skipped files, lists 20 of the files and 20 of the folders, and says for each list that there are 25 and that 5 are not listed
