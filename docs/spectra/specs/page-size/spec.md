# page-size Specification

## Purpose

A PDF can state any number as the size of a page. This capability says which sizes the tools use, what they report when a size cannot be used or an image would be too large, and which box of a page the sizes come from.

## Requirements

### Requirement: A page whose size cannot be used is named with the reason
The size of a page cannot be used when its width or its height is 0, or when an edge of the page lies more than 10,000,000 points from the origin. For such a page `get_page_metrics`, `extract_blocks` and `preview_page` SHALL return an error with ❌, the number of the page and the reason. `get_document_info` SHALL give the reason in the place of the size of the first page. `detect_layout_issues`, `find_overlaps`, `compare_pdfs`, `compile_diff` and `preview_range` SHALL leave the page out, list it with the reason, and process the other pages. For `compare_pdfs` and `compile_diff`, a page is left out when its size cannot be used in one of the two PDFs, and the report SHALL say in which, or in both.

When pages are left out and the others have no findings, the report SHALL say that it speaks of the checked pages. When no page is left, the report SHALL say with ❌ that no page was checked, compared or written, SHALL NOT contain ✅, and no output directory SHALL be made for it. The size of a page, and the size and the place of text on it, SHALL NOT end the server.

#### Scenario: The size of a page cannot be used
- **WHEN** a tool is called on a PDF with such a page
- **THEN** the report names the page and the reason, and the server answers the next call

##### Example: boxes and reasons
| `MediaBox` of page 2 | Reason names |
| -------------------- | ------------ |
| `0 0 N 842`, where N is a number of 40 digits | the size, 1e+40 × 842 |
| `0 0 595 N` | the size, 595 × 1e+40 |
| `-N -N 595 842` | the size |
| `0 0 595 10000001` | the size |
| `20000000 0 20000595 842` | the size |
| `0 0 595 0` | a width or a height of 0 |

##### Example: the other pages
- **GIVEN** a PDF whose page 1 is ordinary and whose page 2 is 40 digits wide
- **WHEN** `find_overlaps`, `compare_pdfs`, `detect_layout_issues` and `preview_range` are called without a range or with the range `1-2`
- **THEN** page 1 is processed, page 2 is listed with the reason, and a clean report speaks of the checked pages

##### Example: no other page
- **GIVEN** the same PDF and an output directory that does not exist
- **WHEN** each of the four tools is called with the range `2`
- **THEN** the report says with ❌ that no page was processed, shows no ✅, and the directory still does not exist

##### Example: one of two PDFs
- **GIVEN** the same PDF and one with two ordinary pages
- **WHEN** `compare_pdfs` is called with the two, in either order
- **THEN** page 1 is compared, and the report says that page 2 was not and in which PDF its size cannot be used

#### Scenario: A large page is measured
- **WHEN** a page is larger than any paper, but its edges lie within the limit
- **THEN** its size and ratios are given

##### Example: long and far pages
- **GIVEN** a page with the box `0 0 595 20000`, and one with the box `9000000 0 9000595 842`
- **WHEN** `get_page_metrics` is called
- **THEN** the sizes are 595 × 20000 and 595 × 842

#### Scenario: Text is far larger than the page
- **WHEN** an ordinary page holds text whose size or place does not fit in a 64-bit integer
- **THEN** `extract_blocks` gives its size and place, and the server answers the next call

##### Example: a glyph of 1.8e19 points
- **GIVEN** a page of 595 × 842 points with some lines and one glyph of 18,014,398,509,481,984,000 points
- **WHEN** `extract_blocks`, `get_page_metrics`, `find_overlaps` and `detect_layout_issues` are called
- **THEN** each returns its report, and that of `extract_blocks` gives the height 18014398509481984000

---
### Requirement: An image is made only in a size that can be held
`preview_page`, `preview_range`, `compare_pdfs`, `compile_diff` and `compile_chunk` SHALL make no image of a page when it would have less than 1 pixel on a side, more than 200,000 pixels on a side, or more pixels than 28,800 × 28,800. The last is the largest page of the PDF format, 14,400 points on each side, at a scale of 2. The report SHALL name the page and the reason as for a page whose size cannot be used. For `compile_chunk`, which has one page, it SHALL say that the fragment was compiled, give the reason why there is no image, and give the path of the PDF. A `scale` SHALL NOT end the server.

#### Scenario: An image is too large or empty
- **WHEN** the size of a page times the scale is outside these limits
- **THEN** no image is made, and the report gives the reason

##### Example: scales
- **GIVEN** a page of 595 × 842 points
- **WHEN** `preview_range` is called with the scale 50, 1e18, 1e300, 0.001, 0, -1 or -1e300
- **THEN** the report says with ❌ that no page was written, because the image is too large for the first three and less than 1 pixel for the others

##### Example: a fragment larger than an image can be
- **GIVEN** a fragment that a TeX engine turns into a page of 10,000 × 10,000 points
- **WHEN** `compile_chunk` is called
- **THEN** the report says that no image was made because it would be 30000 × 30000 pixels, and gives the path of the PDF

---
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

---
### Requirement: A page that was not compared is not reported as unchanged
When the images of a page in the two PDFs differ in width or height, `compare_pdfs` and `compile_diff` SHALL list the page among those with differences, with both sizes, and SHALL say that its pixels were not compared. When an image of a page cannot be made or read, the report SHALL list the page as not compared, as for a page whose size cannot be used.

#### Scenario: Two pages have different sizes
- **WHEN** a page is larger in one of the two PDFs
- **THEN** it is listed as different

##### Example: a longer page
- **GIVEN** two PDFs with the same page 1, whose page 2 is 595 × 842 points in one and 595 × 900 in the other
- **WHEN** `compare_pdfs` is called
- **THEN** the report lists page 2 with both sizes as the one page with differences, and shows no ✅
