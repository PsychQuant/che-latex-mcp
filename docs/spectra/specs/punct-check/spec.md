# punct-check Specification

## Purpose

`punct_check` finds half-width punctuation next to CJK text in LaTeX sources. This capability says which text it reads, which text it skips, and what it says about files it did not check.

## Requirements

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

---
### Requirement: Skipped text ends where LaTeX ends it
`punct_check` SHALL skip mathematics, comments, the content of the `comment` environment, control symbols such as `\,`, and the address of a URL command, and SHALL check all other text. An escaped mark, a mark in a comment and a mark in verbatim text SHALL NOT open or close mathematics.

Mathematics is what stands in `$…$`, `$$…$$`, `\(…\)`, `\[…\]` and the environments `math`, `displaymath`, `equation`, `align`, `alignat`, `flalign`, `gather`, `multline` and `eqnarray`, with or without `*`. A mark, or the `\begin` of an environment, SHALL open mathematics only when its closing mark stands in the same paragraph and the same group in braces. Otherwise it SHALL NOT hide any text.

`%` and `$` SHALL be ordinary characters in the last argument of `\verb`, `\Verb`, `\spverb`, `\lstinline`, `\mintinline` and `\mint`, in the first argument of `\url`, `\nolinkurl`, `\path` and `\href`, and in the environments `verbatim`, `Verbatim` and `filecontents`, with or without `*`, `BVerbatim`, `LVerbatim`, `spverbatim`, `alltt`, `lstlisting`, `minted` and `tcblisting`. The address of `\url`, `\nolinkurl` and `\path` stands in braces or between two `|`, that of `\href` in braces. A command of one of these names that is followed by anything else, such as the `\path` of a TikZ drawing, has no address. The `comment` environment begins where `\begin{comment}` is the first thing on its line; within a line it hides nothing. It also hides nothing in a definition. Everywhere else it goes on to the next `\end{comment}`, whatever stands in between: as in LaTeX, braces and comments in it mean nothing. A definition is what stands in the arguments of `\def`, `\gdef`, `\edef`, `\xdef`, `\newcommand`, `\renewcommand`, `\providecommand`, `\DeclareRobustCommand`, `\newrobustcmd`, `\renewrobustcmd`, `\providerobustcmd`, `\newenvironment`, `\renewenvironment`, `\NewDocumentCommand` and `\NewDocumentEnvironment` with their `Renew`, `Provide` and `Declare` forms, `\AtBeginEnvironment`, `\AtEndEnvironment`, `\BeforeBeginEnvironment` and `\AfterEndEnvironment`. It ends where LaTeX ends it: a brace in a comment or after a `\` does not count. These lists are closed: commands and environments that a document defines itself are read as ordinary LaTeX.

#### Scenario: Marks that open nothing
- **WHEN** a line holds an escaped or unpaired mark
- **THEN** the text after it is still checked

##### Example: an escaped dollar sign
- **GIVEN** `這是\$100的例子`, then a line `例如:乙`
- **WHEN** the source is scanned
- **THEN** the colon on line 2 is reported

##### Example: an environment without its end in the paragraph
- **GIVEN** a paragraph with `\begin{equation}` and no `\end{equation}`, a paragraph `甲,乙`, and a paragraph with a complete `equation` environment
- **WHEN** the source is scanned
- **THEN** the comma in the second paragraph is reported

##### Example: sources put together at random
- **GIVEN** 500 sources put together at random from text with one comma, skipped text, unpaired marks in groups or paragraphs of their own, and comments
- **WHEN** `punct_check` is called with each source
- **THEN** it reports one comma for each piece of text that holds one, on the line of the piece, and nothing else

##### Example: a comment environment in the definition of a macro
- **GIVEN** a line that defines a macro as `\begin{comment}`, a line `甲,乙`, and a `comment` environment below it
- **WHEN** the source is scanned
- **THEN** the comma on line 2 is reported

##### Example: a macro defined over several lines
- **GIVEN** a definition of a macro or an environment with `\begin{comment}` on a line of its own, also one with `\\}` or `% {` before its last brace, then a line `甲,乙`, and a complete `comment` environment below it
- **WHEN** the source is scanned
- **THEN** the comma is reported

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

##### Example: a percent sign in verbatim text
- **GIVEN** `甲 \mintinline{latex}{%} 之後:丙`
- **WHEN** the source is scanned
- **THEN** the colon is reported

##### Example: a control symbol and the comment environment
- **GIVEN** `甲\,乙`, and `註:說明` in a `comment` environment
- **WHEN** each source is scanned
- **THEN** nothing is reported

##### Example: braces in a comment environment
- **GIVEN** a `comment` environment, at the top level or inside a pair of braces, that holds `註:說明` and one of `a) }`, `% }`, `\\{x}`, `\verb|}|` or `{`
- **WHEN** the source is scanned
- **THEN** nothing in the environment is reported, and a comma after it is

##### Example: a path of a drawing
- **GIVEN** `\path (0,0) node {甲,乙} (1,1);`
- **WHEN** the source is scanned
- **THEN** the comma between `甲` and `乙` is reported

##### Example: a verbatim environment with a star
- **GIVEN** the line `% 註:說明` in a `verbatim*` environment
- **WHEN** the source is scanned
- **THEN** the colon is reported

---
### Requirement: A finding names its place in the source
Each finding SHALL give the line and the column of the character in the source, counted from 1. A line end of two characters, CR and LF, SHALL count as one line end.

#### Scenario: A finding
- **WHEN** a mark is reported
- **THEN** its line and column are those an editor shows

##### Example: a source with CRLF line ends
- **GIVEN** a source whose second line is `$a$ 例如:乙` and whose lines end with CR and LF
- **WHEN** the source is scanned
- **THEN** the colon is reported on line 2, column 7

---
### Requirement: Time grows with the length of the source
The time to scan a source SHALL grow in proportion to its length, also when the source holds many opening marks without closing marks.

#### Scenario: A long source
- **WHEN** a source of 200,000 characters is scanned
- **THEN** the scan ends within a minute

##### Example: opening marks without closing marks
- **GIVEN** a source that repeats one opening mark, such as `\begin{equation}` or `\url{`, and ends with a paragraph `甲,乙`
- **WHEN** the source is scanned
- **THEN** the comma is reported within a minute
