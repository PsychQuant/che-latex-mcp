# layout-issues Specification

## Purpose

`detect_layout_issues` lists pages of a PDF that need a look. This capability says how it finds a heading left at the bottom of a page, and what it says when it cannot tell.

## Requirements

### Requirement: A heading at the bottom of a page is reported
`detect_layout_issues` SHALL look at the last line of each checked page, without running headers, running footers and page numbers. It SHALL report the line as a widow heading when the line does not end with a full stop, a comma, a colon or a semicolon, does not start with a list mark, is not a caption, and its font is larger than the body text or the line is bold in a document whose body text is not. A caption starts with 圖, 表, Figure, Fig. or Table and a number. Type smaller than the body text is not a heading. A line is bold when none of its letters is known to be regular and at least half of them are known to be bold. The answer for a page SHALL NOT depend on the page range that was asked for.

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
4. The last line above small type is a short line that may be a heading, it is not bold, and the weight of one of its letters is not known on this machine.
5. The last line above small type is a short line that may be a heading, it is bold in part, and the weight of each of its letters is known, in a document whose body text is not bold.
6. The last line above small type is a short line that may be a heading, and it is larger than the body text, but the document also has running text in that size.
7. A larger or bold last line fills the whole width.
8. Small type stands below a larger or bold last line, whatever the number of its lines. Small type that fills more than a third of the height of the page is text, not a note.
9. Graphics stand below a larger or bold last line.
10. A line at the bottom that looks like a heading stands at the same height on a nearby page, with another line below it. Other lines that repeat are running lines.
11. The last line would be a widow heading, but it starts with a list mark.

A short line that may be a heading fills less than nine tenths of a full line, is not in small type, and neither ends a sentence nor is a caption. Conditions 4 and 5 do not hold for a line that starts with a mark LaTeX or beamer itself puts before list items: `•`, `·`, `∗` or `▶`, or `*`, `-`, `–`, `—`, `－` or `−` and a space. So, in a document whose body text is not bold, a short last line in the size of the body text passes without mention only when it ends a sentence, is a caption or starts with such a mark, or when nothing in it is bold and the weight of every letter is known.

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

#### Scenario: The last line starts with a mark
- **WHEN** a larger or bold last line starts with a list mark
- **THEN** the page is listed as undecided: the line can be a list item or a heading

##### Example: marks before headings and list items
- **GIVEN** a page that ends with `■研究目的`, `△ABC 的外心` or `▶ 項目`, bold in the size of the body text or larger
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided with the text of the line and the reason that it starts with a mark, and not under widow heading

##### Example: an ordinary list item
- **GIVEN** a page that ends with `• Apples` in the type of the body text, or in the size of the body text and a font that is not on this machine, or with a bold first word
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is neither listed under widow heading nor as undecided

##### Example: an ordinary item on a slide
- **GIVEN** slides set in the default fonts of beamer, which are not on this machine, that hold a bold word and end with `▶` and a short text in the size of the body text
- **WHEN** `detect_layout_issues` is called
- **THEN** the pages are neither listed under widow heading nor as undecided

##### Example: a bold or larger bullet
- **GIVEN** a page that ends with `• Apples` or `- Apples`, bold or larger than the body text
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided because it starts with a mark

##### Example: another mark before type of unknown weight
- **GIVEN** a page that ends with `■` and a short text in a font that is not on this machine
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as undecided because of the weight

##### Example: the range of the marks
- **GIVEN** the lines `▶ Key idea`, `▶重點`, `•Key idea`, `★ 重點`, `⟶ Idea`, `✓ Idea`, `– Idea`, and the lines `1. Idea`, `①標題`, `❶標題`, `-5 degrees`
- **WHEN** each is read
- **THEN** the first seven start with a list mark and the last four do not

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

A PDF does not tell some lines from a heading: a bold or larger last row of a table, a bold or larger last text in a figure without a caption, and a bold or larger list item that starts with a number or whose mark has no text in the PDF. They are reported as headings; `README.md` SHALL say so. Only letters count for the weight of a line, so a row whose only word is bold is bold, whatever the type of its numbers.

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
- **GIVEN** a page that ends with a table under the title `Table 1 Caption`, with the last row `Total 3 4` in which `Total`, or the whole row, is bold
- **WHEN** `detect_layout_issues` is called
- **THEN** widow heading lists the row, and the report says that bold rows of tables are reported as headings, as does a report without findings

---
### Requirement: List marks are ranges of Unicode
A list mark SHALL be a character of one of these ranges. The list is closed.

| Range | Name |
|-------|------|
| U+2190–21FF | Arrows |
| U+25A0–25FF | Geometric Shapes |
| U+2600–26FF | Miscellaneous Symbols |
| U+2700–2775, U+2794–27BF | Dingbats, without the circled numbers |
| U+27F0–27FF, U+2900–297F | Supplemental Arrows-A and -B |
| U+2980–29FF | Miscellaneous Mathematical Symbols-B |
| U+2B00–2BFF | Miscellaneous Symbols and Arrows |
| U+1F300–1FAFF | Miscellaneous Symbols and Pictographs to Symbols and Pictographs Extended-A |
| U+2022–2023, 2043, 00B7, 30FB, 203B, 00BB, 20DD | bullets, middle dots, `※`, `»`, the combining circle of `\bigcirc` |
| U+2217–2219, 2295–2299, 22B2–22B5, 22C4–22C6 | mathematical operators that LaTeX documents use as marks |

A list mark counts with or without a space after it. `*`, `-`, `–`, `—`, `－` and `−` count only with a space after them. `README.md` SHALL state the ranges.

#### Scenario: A mark at the start of a line
- **WHEN** a line starts with a character of these ranges
- **THEN** it starts with a list mark

---
### Requirement: The empty bottom of a page is measured from its last line
`detect_layout_issues` and `get_page_metrics` SHALL measure the empty bottom of a page from the last line above its running footer and page number to the lower edge of the page, as a share of the height of the page. A note or a caption is a line like any other, and pieces of text at the same height are one line. On a page that has only running lines, or no text, the empty part SHALL begin under the running header, or at the upper edge when there is none.

A running footer is a page number, or lines that stand at the same height on another page nearby too, in the lowest fifth of the page, counted from the lowest line up. When more than four lines in a row are such lines, the page number included, they are text, and only a page number that is the lowest line is left out. A line that stands higher than that fifth is text, whether or not nearby pages have it.

Pages in a row show the same page when each has every line of the one before it, or each has every line of the one after it, and at most twice as many lines, as slides do that show one more item at a time. The pages nearby are the two nearest on each side that do not show the same page as this one, at most 40 pages away: pages that show the same page SHALL NOT make a line a footer. When no other page shows the footer, as in a document of one page or of one such slide, only a page number is left out.

`detect_layout_issues` SHALL list a page with more than three lines, running lines included, when that share is more than 35 percent. `get_page_metrics` SHALL give the share and SHALL warn when it is more than 30 percent. When something other than a thin horizontal rule is drawn between the last line and the running footer, both SHALL say so in place of the warning or next to the number: it can be a figure or a background, and the tools do not tell which. A rotated page SHALL NOT be measured, and `get_page_metrics` SHALL say so.

#### Scenario: Text ends high on the page
- **WHEN** the last line above the running footer ends high on the page
- **THEN** `detect_layout_issues` lists the page under its empty bottom, and `get_page_metrics` gives the distance of that line and warns

##### Example: a page number under a short page
- **GIVEN** a full page and a page with six lines at the top, both with a page number at the bottom
- **WHEN** both tools are called
- **THEN** only the second page is listed, with 86 percent, and `get_page_metrics` warns for it and not for the first

##### Example: a running header and footer
- **GIVEN** four pages with the same header and footer, the second with six lines and the last without text
- **WHEN** both tools are called
- **THEN** only the second page is listed, and the distance on the last page is counted from the header

##### Example: a page of three lines
- **GIVEN** a page with three lines and nothing else, as a title page, and a page with two lines and a footer in two parts at the same height
- **WHEN** both tools are called
- **THEN** `detect_layout_issues` lists neither, and `get_page_metrics` warns for the first

##### Example: a note at the bottom
- **GIVEN** a page with six lines at the top and a note in small type above the page number
- **WHEN** both tools are called
- **THEN** the page is not listed, and the distance is that of the note

##### Example: a page that does not begin at zero
- **GIVEN** a page whose lower left corner has the coordinates 300 and 300
- **WHEN** `get_page_metrics` is called
- **THEN** the distance is the same as on a page that begins at zero, and a drawing below the last line is mentioned

#### Scenario: Nearby pages have the same lines
- **WHEN** a nearby page has lines of the text of this page at the same height
- **THEN** they are text, and only the footer is left out

##### Example: a slide shown step by step
- **GIVEN** a full page and then four pages with the same title and footer, which show one, two, three and four items from the top down
- **WHEN** both tools are called
- **THEN** the distance on each page is that of its last item

##### Example: a note on every step of a slide
- **GIVEN** a full page, then six pages with the same title, note and footer that show one to six items, and then a full page
- **WHEN** both tools are called
- **THEN** none is listed, and the distance on each of the six pages is that of the note

##### Example: a page of running lines between short pages
- **GIVEN** five pages with the same header and footer, the third with nothing else and the others with one line of text
- **WHEN** `get_page_metrics` is called for the third page
- **THEN** the distance is counted from the header

##### Example: the same page twice
- **GIVEN** two equal pages with four lines, the lowest 100 points above the lower edge, and no other page
- **WHEN** both tools are called
- **THEN** neither page is listed, and the distance on both is that of the lowest line

##### Example: the same text under another title
- **GIVEN** pages with different titles and the same three lines in the middle of the page
- **WHEN** both tools are called
- **THEN** the distance on each page is that of the lowest of these lines

#### Scenario: A drawing stands under the text
- **WHEN** something is drawn between the last line and the running footer
- **THEN** the page is listed with a remark that the space may not be empty

##### Example: a figure or a background
- **GIVEN** a page with six lines at the top, and a filled box below them or a coloured bar along the side of the page
- **WHEN** both tools are called
- **THEN** `detect_layout_issues` lists the page with the remark, and `get_page_metrics` gives the remark in place of the warning

##### Example: a thin rule
- **GIVEN** a page with six lines at the top and a rule of one point above the page number
- **WHEN** both tools are called
- **THEN** neither mentions a drawing

#### Scenario: A rotated page or a page without text
- **WHEN** a page is rotated or has no text
- **THEN** the rotated page is not measured, and the page without text is empty up to its upper edge

##### Example: no answer for a rotated page
- **GIVEN** a page with six lines at the top, rotated by 90, 180 or 270 degrees
- **WHEN** both tools are called
- **THEN** `detect_layout_issues` does not list it under its empty bottom, and `get_page_metrics` says that the distance was not measured because of the rotation

##### Example: an empty page and a picture
- **GIVEN** an empty page, a page with nothing but a picture and a page with nothing but a page number
- **WHEN** both tools are called
- **THEN** none is listed, `get_page_metrics` gives 100 percent for each, and it mentions the drawing for the picture
