# layout-issues Specification

## Purpose

`detect_layout_issues` lists pages of a PDF that need a look. This capability says how it finds a heading left at the bottom of a page, and what it says when it cannot tell.

## Requirements

### Requirement: A heading at the bottom of a page is reported
`detect_layout_issues` SHALL look at the last line of each checked page, without running headers, running footers and page numbers. It SHALL report the line as a widow heading when the line does not end with a full stop, a comma, a colon or a semicolon, does not start with the mark of a list item, is not a caption, and its font is larger than the body text or the line is bold in a document whose body text is not. A list item starts with one mark such as `•`, `▶`, `→`, `★` or `✓` (bullets, arrows, geometric shapes, stars, ticks and other dingbats), with or without a space after it, or with an asterisk or a dash and a space. A number or a letter, as in `1.`, `(a)` or `①`, is not such a mark, and neither are two marks in a row. A caption starts with 圖, 表, Figure, Fig. or Table and a number. Type smaller than the body text is not a heading. A line is bold when none of its letters is known to be regular and at least half of them are known to be bold. The answer for a page SHALL NOT depend on the page range that was asked for.

#### Scenario: The last line is a heading
- **WHEN** the last line above the page number is a heading
- **THEN** the page is listed under widow heading with the text of the line

##### Example: a larger line on page 2 of 4
- **GIVEN** four pages of body text, and `3.6 Made up heading` in a larger font at the bottom of page 2
- **WHEN** `detect_layout_issues` is called
- **THEN** widow heading lists page 2 only

##### Example: a bold line of body size
- **GIVEN** a page that ends with the bold line `1.2.3 Made up heading` in the size of the body text
- **WHEN** `detect_layout_issues` is called
- **THEN** widow heading lists that page

##### Example: a range that does not start at page 1
- **GIVEN** eight pages with a heading at the bottom of pages 6 and 7
- **WHEN** `page_range` is `5-7`
- **THEN** widow heading lists pages 6 and 7

##### Example: the last page
- **GIVEN** four pages with a heading at the bottom of page 4
- **WHEN** the whole document is checked, or `page_range` is `4`
- **THEN** widow heading lists page 4

##### Example: a word made of roman numerals
- **GIVEN** a page that ends with the large line `Mix`, and another that ends with `xii`
- **WHEN** `detect_layout_issues` is called
- **THEN** widow heading lists the page with `Mix`; `xii` is taken for a page number

#### Scenario: The last line is a list item
- **WHEN** the last line above the page number starts with the mark of a list item
- **THEN** the page is neither listed under widow heading nor as undecided

##### Example: the mark of a beamer list
- **GIVEN** a page that ends with `▶ The key idea`, bold in the size of the body text or larger
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is neither listed under widow heading nor as undecided

##### Example: marks
- **GIVEN** the lines `▶ Key idea`, `▶重點`, `•Key idea`, `◆ 重點`, `★ 重點`, `→Idea`, `➤ Idea`, `✓ Idea` and `– Idea`
- **WHEN** each is the last line of a page
- **THEN** none of them is a heading

---
### Requirement: An undecided page is listed with the reason
`detect_layout_issues` SHALL list a page as undecided, with the reason, when one of these conditions holds. The list is closed.

1. The page is rotated.
2. The page has graphics but no readable text, running lines aside.
3. The page has a larger or bold last line and no body text to compare it with.
4. The last line above small type is a short line that may be a heading, it is not bold, and the weight of one of its letters is not known on this machine.
5. The last line above small type is a short line that may be a heading, it is bold in part, and the weight of each of its letters is known, in a document whose body text is not bold.
6. The last line above small type is a short line that may be a heading, and it is larger than the body text, but the document also has running text in that size.
7. A larger or bold last line fills the whole width.
8. Small type stands below a larger or bold last line, whatever the number of its lines. Small type that fills more than a third of the height of the page is text, not a note.
9. Graphics stand below a larger or bold last line.
10. A line at the bottom that looks like a heading stands at the same height on a nearby page, with another line below it. Other lines that repeat are running lines.

A short line that may be a heading fills less than nine tenths of a full line, is not in small type, and neither ends a sentence, nor starts a list item, nor is a caption. So, in a document whose body text is not bold, a short last line in the size of the body text passes without mention only when it is one of these three, or when nothing in it is bold and the weight of every letter is known.

A page larger than 14,400 points on a side, which the PDF format does not allow, SHALL be taken to have graphics everywhere. The tool SHALL NOT report an undecided page as a widow heading, and SHALL NOT say that nothing was found. A page that has nothing but running lines SHALL NOT be listed as undecided.

#### Scenario: The data does not settle it
- **WHEN** one of these conditions holds for a checked page
- **THEN** the page is listed as undecided with its reason

##### Example: conditions and reasons
| Page | Reason names |
|------|--------------|
| heading with a drawing below it | graphics |
| heading with a line in small type below it | small type |
| heading with eight lines in small type below it | small type |
| numbered line in a font that is not on this machine | weight |
| the same line with a line in small type below it | weight |
| bold line that fills the width | full line |
| one large line and no body text | no body text |
| rotated page | rotation |
| drawing without text | text |

##### Example: a document with text in two sizes
- **GIVEN** a document with more text in 8-point type than in 11-point type, and a page that ends with a line of 11-point text without a full stop
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided because of the size, and a page that ends with a bold 14-point line is a widow heading

##### Example: the same line on neighbouring pages
- **GIVEN** two pages in a row that end with the bold line `Practice` at the same height, above the page number
- **WHEN** `detect_layout_issues` is called
- **THEN** both pages are listed as undecided

##### Example: a line that is bold in part
| Last line, in the size of the body text | Reason names |
|-----------------------------------------|--------------|
| a bold heading with one regular letter, as of a formula | bold in part |
| a bold word and a longer regular part | bold in part |
| a bold number and one regular letter | bold in part |
| a part in a font that is not on this machine and a longer part in one that is | weight |
| a bold word and a longer part in a font that is not on this machine | weight |

##### Example: a line of unknown weight in a document whose text is bold
- **GIVEN** a document whose body text is bold, and a page that ends with a short line of two bold letters and a longer part in a font that is not on this machine
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided because of the weight

##### Example: a page larger than the format allows
- **GIVEN** a page of 200,000 points on each side that ends with a heading
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided

---
### Requirement: A short first line is not a widow heading
`detect_layout_issues` and `get_page_metrics` SHALL list a short line at the top of a page as a short first line and SHALL NOT call it a widow heading. The first line of a page is the first one below its running header, in both tools.

#### Scenario: A short line at the top
- **WHEN** the first line of a page has at most eight characters
- **THEN** it is listed apart from widow headings

##### Example: a heading at the top of a page
- **GIVEN** a page that starts with `2 Notes` and is followed by body text
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as a short first line and widow heading does not list it

##### Example: a short running header
- **GIVEN** three pages with the running header `Notes` and full lines of body text
- **WHEN** `detect_layout_issues` or `get_page_metrics` is called
- **THEN** no page is said to have a short first line

---
### Requirement: A figure or a table below a heading is not judged
A page whose last line is a caption, a row of a table or a label in a figure SHALL be judged by that line alone. The tool does not look for a heading above it. Every report of `detect_layout_issues`, with or without findings, SHALL say that pages on which a figure or a table follows a heading were not checked, and that a bold row of a table or bold text in a figure at the bottom of a page is reported as a heading.

A PDF does not tell some lines from a heading: a bold or larger last row of a table, a bold or larger last text in a figure without a caption, and a bold or larger list item that starts with a number or whose mark has no text in the PDF. They are reported as headings; `README.md` SHALL say so.

#### Scenario: A figure or a table below a heading
- **WHEN** a figure or a table stands below a heading at the bottom of a page
- **THEN** the heading is not reported, and the report says that such pages were not checked

##### Example: contents below a heading
- **GIVEN** a page with a heading, and below it a drawing and `Figure 1: a made up caption`, or `Table 1 Caption` and rows, or a line and the label `time in s`, or the bold line `Table 1 A made up caption`
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is neither listed under widow heading nor as undecided, and the report says that such pages were not checked

##### Example: reports with and without findings
- **GIVEN** three pages of body text, with or without a heading at the bottom of page 2
- **WHEN** `detect_layout_issues` is called
- **THEN** the report says once that pages on which a figure or a table follows a heading were not checked

##### Example: a bold row at the bottom of a table
- **GIVEN** a page that ends with a table under the title `Table 1 Caption`, with the bold last row `Total 3 4`
- **WHEN** `detect_layout_issues` is called
- **THEN** widow heading lists the row, and the report says that bold rows of tables are reported as headings, as does a report without findings
