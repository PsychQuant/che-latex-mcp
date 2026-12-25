## MODIFIED Requirements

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
