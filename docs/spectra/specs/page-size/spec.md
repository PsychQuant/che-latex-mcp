# page-size Specification

## Purpose

A PDF can state any number as the size of a page. This capability says which sizes the tools use, what they report when a size cannot be used or an image would be too large, and which box of a page the sizes come from.

## Requirements

### Requirement: A page whose size cannot be used is named with the reason
The size of a page cannot be used when its width or its height is 0, or when an edge of the page lies more than 10,000,000 points from the origin. For such a page `get_page_metrics`, `extract_blocks` and `preview_page` SHALL return an error with ❌, the number of the page and the reason. `get_document_info` SHALL give the reason in the place of the size of the first page. `detect_layout_issues`, `find_overlaps`, `compare_pdfs`, `compile_diff` and `preview_range` SHALL leave the page out, list it with the reason, and process the other pages. For `compare_pdfs` and `compile_diff`, a page is left out when its size cannot be used in one of the two PDFs, and the report SHALL say in which.

When pages are left out and the others have no findings, the report SHALL say that it speaks of the checked pages. When no page is left, the report SHALL say with ❌ that no page was checked, compared or written, SHALL NOT contain ✅, and no output directory SHALL be made for it. The size of a page SHALL NOT end the server.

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

---
### Requirement: An image is made only in a size that can be held
`preview_page`, `preview_range`, `compare_pdfs` and `compile_diff` SHALL make no image of a page when it would have less than 1 pixel on a side, or more pixels than 28,800 × 28,800. That is the largest page of the PDF format, 14,400 points on each side, at a scale of 2. The report SHALL name the page and the reason as for a page whose size cannot be used. A `scale` SHALL NOT end the server.

#### Scenario: An image is too large or empty
- **WHEN** the size of a page times the scale is outside these limits
- **THEN** no image is made, and the report gives the reason

##### Example: scales
- **GIVEN** a page of 595 × 842 points
- **WHEN** `preview_range` is called with the scale 50, 1e18, 1e300, 0, -1 or -1e300
- **THEN** the report says with ❌ that no page was written, because the image is too large for the first three and less than 1 pixel for the others

---
### Requirement: Sizes are those of the whole sheet
`get_page_metrics`, `extract_blocks` and `detect_layout_issues` SHALL take the size of a page, the places on it and the ratios from its `MediaBox`, whatever its `CropBox` is. `README.md` SHALL say so.

#### Scenario: A page has a crop box
- **WHEN** a page has a `CropBox` smaller than its `MediaBox`
- **THEN** the report is the one on the page without the crop box

##### Example: the same page with and without one
- **GIVEN** a page of 595 × 842 points, and the same page with the crop box `0 300 595 842`
- **WHEN** `get_page_metrics` and `detect_layout_issues` are called on each
- **THEN** the reports on the two are the same
