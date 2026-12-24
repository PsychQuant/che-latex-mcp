# layout-issues Specification

## Purpose

`detect_layout_issues` lists pages of a PDF that need a look. This capability says how it finds a heading left at the bottom of a page, and what it says when it cannot tell.

## Requirements

### Requirement: A heading at the bottom of a page is reported
`detect_layout_issues` SHALL look at the last line of each checked page, without running headers, running footers and page numbers. It SHALL report the line as a widow heading when the line does not end with a full stop, a comma, a colon or a semicolon, and its font is larger than the body text or the line is bold in a document whose body text is not. The answer for a page SHALL NOT depend on the page range that was asked for.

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

---
### Requirement: An undecided page is listed with the reason
`detect_layout_issues` SHALL list a page as undecided, with the reason, when it cannot tell whether the page ends with a heading: the page is rotated, has no readable text or no body text; the weight of the font is not known on this machine; a larger or bold line fills the whole width; or small type or graphics stand below a heading. It SHALL NOT report such a page as a widow heading, and SHALL NOT say that nothing was found.

#### Scenario: The data does not settle it
- **WHEN** one of these conditions holds for a checked page
- **THEN** the page is listed as undecided with its reason

##### Example: conditions and reasons
| Page | Reason names |
|------|--------------|
| heading with a drawing below it | graphics |
| heading with a line in small type below it | small type |
| numbered line in a font that is not on this machine | weight |
| bold line that fills the width | full line |
| one large line and no body text | no body text |
| rotated page | rotation |
| drawing without text | text |

---
### Requirement: A short first line is not a widow heading
`detect_layout_issues` and `get_page_metrics` SHALL list a short line at the top of a page as a short first line and SHALL NOT call it a widow heading.

#### Scenario: A short line at the top
- **WHEN** the first line of a page has at most eight characters
- **THEN** it is listed apart from widow headings

##### Example: a heading at the top of a page
- **GIVEN** a page that starts with `2 Notes` and is followed by body text
- **WHEN** `detect_layout_issues` is called
- **THEN** the page is listed as a short first line and widow heading does not list it
