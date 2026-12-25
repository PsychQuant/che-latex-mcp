## MODIFIED Requirements

### Requirement: An undecided page is listed with the reason
`detect_layout_issues` SHALL list a page as undecided, with the reason, when one of these conditions holds. The list is closed.

1. The page is rotated.
2. The page has graphics but no readable text, running lines aside.
3. The page has a larger or bold last line and no body text to compare it with.
4. The last line above small type is short, does not end a sentence, and the weight of its font is not known on this machine.
5. The last line is larger than the body text, but the document also has running text in that size.
6. A larger or bold last line fills the whole width.
7. Small type stands below a heading, whatever the number of its lines. Small type that fills more than a third of the height of the page is text, not a note.
8. Graphics stand below a heading, or a caption that starts with 圖, 表, Figure, Fig. or Table and a number stands right below it.
9. A line at the bottom that looks like a heading stands at the same height on a nearby page, with another line below it.

It SHALL NOT report such a page as a widow heading, and SHALL NOT say that nothing was found. A page that has nothing but running lines SHALL NOT be listed as undecided.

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
