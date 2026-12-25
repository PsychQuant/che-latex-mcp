## ADDED Requirements

### Requirement: The empty bottom of a page is measured from its last line
`detect_layout_issues` and `get_page_metrics` SHALL measure the empty bottom of a page from the last line above its running footer and page number to the lower edge of the page, as a share of the height of the page. A note or a caption is a line like any other. On a page that has only running lines, or no text, the empty part SHALL begin under the running header, or at the upper edge when there is none.

`detect_layout_issues` SHALL list a page with more than three lines, running lines included, when that share is more than 35 percent. `get_page_metrics` SHALL give the share and SHALL warn when it is more than 30 percent. When something other than a thin rule is drawn between the last line and the running footer, both SHALL say so in place of the warning or next to the number: it can be a figure or a background, and the tools do not tell which. A rotated page SHALL NOT be measured, and `get_page_metrics` SHALL say so.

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
- **GIVEN** a page with three lines and nothing else, as a title page
- **WHEN** both tools are called
- **THEN** `detect_layout_issues` does not list it, and `get_page_metrics` warns

##### Example: a note at the bottom
- **GIVEN** a page with six lines at the top and a note in small type above the page number
- **WHEN** both tools are called
- **THEN** the page is not listed, and the distance is that of the note

##### Example: a page that does not begin at zero
- **GIVEN** a page whose lower left corner has the coordinates 300 and 300
- **WHEN** `get_page_metrics` is called
- **THEN** the distance is the same as on a page that begins at zero, and a drawing below the last line is mentioned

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
