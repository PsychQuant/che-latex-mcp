## MODIFIED Requirements

### Requirement: Sizes are those of the whole sheet
`get_page_metrics`, `extract_blocks` and `detect_layout_issues` SHALL take the size of a page, the places on it and the ratios from its `MediaBox`, whatever its `CropBox` is. Text outside the `CropBox` is not read, and neither text nor a drawing there SHALL count, also when a tool looks for a drawing below the last line. A `CropBox` that shows nothing of the page leaves a page without text. `README.md` SHALL say both.

#### Scenario: A page has a crop box
- **WHEN** a page has a `CropBox` smaller than its `MediaBox`
- **THEN** the report is the one on the whole sheet without the text outside the crop box

##### Example: a line outside the crop box
- **GIVEN** a page of 595 × 842 points with ten lines above y = 500, a line at y = 150 and the crop box `0 300 595 842`, and the page without that line and without the crop box
- **WHEN** `get_page_metrics`, `extract_blocks` and `detect_layout_issues` are called on each
- **THEN** the reports on the two are the same

##### Example: a heading above a line outside the crop box
- **GIVEN** a page of 595 × 842 points whose last line is a heading at y = 400, with a line or a filled box below y = 300 and the crop box `0 300 595 842`, and the page without what is below and without the crop box
- **WHEN** `detect_layout_issues` is called on each
- **THEN** both reports name the heading as one at the bottom of the page

##### Example: a crop box that shows nothing of the page
| `CropBox` of page 1 | Report on page 1 |
| ------------------- | ---------------- |
| `-50 -50 700 900` | the heading at the bottom |
| `0.4 0.4 594.6 841.6` | the heading at the bottom |
| `1000 1000 1200 1200` | no text that can be read |
| `100 100 100 100` | no text that can be read |
| `595 0 1000 842` | no text that can be read |
