## MODIFIED Requirements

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

A checked page larger than 14,400 points on a side, which the PDF format does not allow, SHALL be taken to have graphics everywhere. The tool SHALL NOT report an undecided page as a widow heading, and SHALL NOT say that nothing was found. A page that has nothing but running lines SHALL NOT be listed as undecided.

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
