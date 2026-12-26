# page-range Specification

## Purpose

`detect_layout_issues`, `find_overlaps`, `compare_pdfs`, `compile_diff` and `preview_range` take a `page_range`. This capability says which pages a range names, and what the report says about the parts of it that name none.

## Requirements

### Requirement: Every part of a page range is used or reported
A `page_range` SHALL be read as parts between commas. A part is a page number, or two page numbers with `-` between them, the first not larger than the second. A page number is written with the digits 0 to 9 and nothing else. Spaces and line ends around parts and numbers, and empty parts, have no meaning. The tool SHALL process each page of the document that such a part names, once and in the order of the document. For `compare_pdfs` and `compile_diff`, the pages of the document are those that both PDFs have.

A range given as a number, or as a list, SHALL be read as the text of the number, or of the elements with commas between them. A null value is the same as no range. Any other value that is not text SHALL be reported as a part that is not a page number. The protocol library reads a text that is a data URL as data; such a value SHALL be listed as `data:`. It also rounds a number with more digits than a `Double` holds; the rounded number is listed.

The report SHALL list every other part as it was written, up to 40 Unicode code points and on one line, with the reason: it is not a page number or a range, its first page is larger than its last, or it names pages the document does not have. A character that ends a line or is a control character SHALL be written as an escape such as `\n`. When there are more than 20 such parts, the report SHALL list the first 20 and say how many there are and how many it does not list. The pages that such a part names and the document has SHALL be processed. When parts are listed and the processed pages have no findings, the report SHALL say that it speaks of the checked pages. A `page_range` SHALL NOT end the server, and the time for reading it SHALL NOT grow with the numbers in it or with how many pages its parts have in common.

#### Scenario: A part that is not used as written
- **WHEN** a part of the range is not a page number or a range, runs backwards, or names pages the document does not have
- **THEN** the other parts are processed, and the report lists that part with the reason

##### Example: good and bad parts together
- **GIVEN** a PDF of five pages
- **WHEN** `page_range` is `4, 7-5, 1-2, 5-, 2`
- **THEN** `detect_layout_issues`, `find_overlaps`, `compare_pdfs` and `preview_range` process pages 1, 2 and 4, and list `7-5` and `5-` with their reasons

##### Example: a clean report on a part of the range
- **GIVEN** a PDF of five pages without findings, compared with itself by `compare_pdfs`
- **WHEN** `page_range` is `1-2, x`, and when it is `1-2`
- **THEN** `detect_layout_issues`, `find_overlaps` and `compare_pdfs` say that the checked pages have no findings in the first case, and leave their usual sentence as it is in the second

##### Example: a range that ends after the last page
| Range | Pages of five | Listed |
| ----- | ------------- | ------ |
| `4-90` | 4, 5 | yes |
| `0-2` | 1, 2 | yes |
| `1-9223372036854775807` | 1 to 5 | yes |
| `3-99999999999999999999999` | 3 to 5 | yes |
| ` 2 - 3 ,, 5,` | 2, 3, 5 | no |

##### Example: ranges put together at random
- **GIVEN** a PDF of twelve pages and 3,000 ranges put together at random from digits, `-`, commas, spaces, line ends and a letter
- **WHEN** each is read
- **THEN** a page is processed exactly when a part names it, and a part is listed exactly when it is not a page number or a range of pages of the document

##### Example: numbers of any length
- **GIVEN** a PDF of five pages
- **WHEN** a part is `99999999999999999999999-99999999999999999999998` or `0000000000000000000000007-5`, and when it is `99999999999999999999998-99999999999999999999999`
- **THEN** the reason is that its first page is larger than its last in the first case, and that the document does not have the pages in the second

##### Example: line ends in a range
- **GIVEN** a PDF of five pages
- **WHEN** `page_range` is `1 - 2` with a line end at each space, and a second part that is `x`, a line end and `✅ 沒有問題`
- **THEN** pages 1 and 2 are processed, and the second part is listed on one line with `\n` in the place of the line end

##### Example: more parts than a list shows
| Parts that are not page numbers | Listed | Last line of the list |
| ------------------------------- | ------ | --------------------- |
| 20 | 20 | the last part |
| 21 | 20 | 21 parts, 1 not listed |
| 5,000 | 20 | 5,000 parts, 4,980 not listed |

##### Example: many parts that name the same pages
- **GIVEN** a document of 10,000 pages
- **WHEN** a range of 20,000 parts `1-10000` is read
- **THEN** the pages are 1 to 10,000, and the reading ends within a minute

##### Example: two PDFs of different length
- **GIVEN** a PDF of three pages and one of five
- **WHEN** `compare_pdfs` is called with the range `3-4`
- **THEN** page 3 is compared, and the report lists `3-4` and says that both PDFs have pages 1 to 3

#### Scenario: A range that is not text
- **WHEN** the value of `page_range` is not text
- **THEN** it is read as numbers or reported, and not passed over

##### Example: values and their parts
| Value | Pages of five | Listed |
| ----- | ------------- | ------ |
| `2`, `2.0` | 2 | nothing |
| `[1, 4]` | 1, 4 | nothing |
| `["1-2", 5]` | 1, 2, 5 | nothing |
| `-1`, `1.5`, `true` | none | the value |
| `100000000000000000000` | none | the number, because the document does not have the page |
| `[1, null]` | 1 | `null` |
| `{"from": 1}` | none | that the value is not text |
| `"data:,5"` | none | `data:` |
| `[]` | none | that the range is empty |

---
### Requirement: A report says that no page was processed
When a range names no page of the document, the report SHALL say with ❌ that no page was checked, compared or written, and why. When a PDF cannot be opened, needs a password, or has no pages, the tool SHALL say so with ❌ and the path of the PDF, with or without a range. Such a report SHALL NOT contain ✅, and no output directory SHALL be made for it.

#### Scenario: No page is left
- **WHEN** no part of the range names a page of the document
- **THEN** the report says that no page was processed and lists the parts with their reasons

##### Example: ranges without a page
- **GIVEN** a PDF of five pages
- **WHEN** `page_range` is `7-5`, `5-`, `-5`, `3-4-5`, `90-95`, `0`, `abc`, `３`, a `5` with a combining accent, or has no parts, as in an empty text, ` , ` or line ends around a comma
- **THEN** each of the four tools says with ❌ that no page was processed, gives the part or says that the range is empty, and shows no ✅

##### Example: no output directory
- **GIVEN** a PDF of five pages and an output directory that does not exist
- **WHEN** `preview_range` or `compare_pdfs` is called with the range `90-95`
- **THEN** the directory still does not exist

#### Scenario: The document has no page to read
- **WHEN** a PDF cannot be opened, needs a password, or has no pages
- **THEN** the report names the PDF and the reason

##### Example: a PDF with a password
- **GIVEN** a PDF of five pages that needs a password to open, and one whose number of pages cannot be read without the password
- **WHEN** each of the four tools is called without a range or with the range `1-2`
- **THEN** the report starts with `❌`, names the PDF and says that it needs a password

##### Example: a PDF without pages
- **GIVEN** a PDF whose page tree is empty
- **WHEN** each of the four tools is called without a range or with the range `1-2`
- **THEN** the report starts with `❌`, names the PDF and shows no ✅
