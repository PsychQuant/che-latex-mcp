# layout-issues Specification

## Purpose

`detect_layout_issues` lists pages of a PDF that need a look. This capability says how it finds a heading left at the bottom of a page, and what it says when it cannot tell.

## Requirements

### Requirement: A heading at the bottom of a page is reported
`detect_layout_issues` SHALL look at the last line of each checked page, without running headers, running footers and page numbers. It SHALL report the line as a widow heading when the line does not end with a full stop, a comma, a colon or a semicolon, does not start with the mark of a list item, and its font is larger than the body text or the line is bold in a document whose body text is not. The answer for a page SHALL NOT depend on the page range that was asked for.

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

---
### Requirement: An undecided page is listed with the reason
`detect_layout_issues` SHALL list a page as undecided, with the reason, when one of these conditions holds. The list is closed.

1. The page is rotated.
2. The page has graphics but no readable text, running lines aside.
3. The page has a larger or bold last line and no body text to compare it with.
4. The last line above small type is short, neither ends a sentence nor starts a list item, and the weight of its font is not known on this machine.
5. The last line is larger than the body text, but the document also has running text in that size.
6. A larger or bold last line fills the whole width.
7. Small type stands below a heading, whatever the number of its lines. Small type that fills more than a third of the height of the page is text, not a note.
8. Below a heading, graphics or a caption come before any text. A caption starts with 圖, 表, Figure, Fig. or Table and a number. Text is a full line, the end of a sentence or a list item; a label in a figure and a row of a table are not. More than five full lines below the heading are text, whatever stands above them. A heading is here also a short line in a size in which the document has running text, and a short line of unknown weight at the left margin.
9. A line at the bottom that looks like a heading stands at the same height on a nearby page, with another line below it.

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
| heading with a drawing and a caption of body size below it | figure or table |
| heading with `Table 2` and a caption of body size below it | figure or table |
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

##### Example: figures with text, and text above figures
| Below the heading | Listed as undecided |
|-------------------|---------------------|
| a plot with labels, with or without a caption | yes |
| rows of a table and `Table 1 Caption` | yes |
| a short paragraph and a plot with a caption | no |
| a list item and a plot with a caption | no |
| a plot and more than five full lines of text | no |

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
