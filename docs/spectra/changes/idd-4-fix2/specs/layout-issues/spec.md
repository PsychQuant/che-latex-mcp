## MODIFIED Requirements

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
