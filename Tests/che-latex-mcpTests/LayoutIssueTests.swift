import Foundation
import Testing
@testable import che_latex_mcp

struct LayoutIssueTests {
    let directory: TemporaryDirectory
    private let widow = "widow heading"
    private let undecided = "無法判斷"
    private let shortTop = "頁首短行"

    init() throws { directory = try TemporaryDirectory() }

    private func report(_ pages: [TestPDF.Page], range: String? = nil) throws -> String {
        let path = try directory.write(TestPDF.data(pages), to: "test.pdf")
        return detectLayoutIssues(pdfPath: path, pageRange: range)
    }

    /// The page numbers a section lists, in order.
    private func pages(_ title: String, in report: String) -> [Int] {
        (report.section(title) ?? []).compactMap { line in
            line.firstMatch(of: /^- p\.(\d+)/).flatMap { Int($0.1) }
        }
    }

    private func numbered(_ items: [TestPDF.Item], _ number: Int) -> TestPDF.Page {
        .init(items: items + [.text("\(number)", y: 40, x: 295)])
    }

    /// `count` pages of body text with page numbers; `heading` pages end with a larger line.
    private func document(_ count: Int, headingAt headings: Set<Int>) -> [TestPDF.Page] {
        (1...count).map { number in
            let heading: [TestPDF.Item] = headings.contains(number)
                ? [.text("3.\(number * 3) Made up heading", y: 80, size: 14, font: .bold)] : []
            return numbered(TestPDF.body(20) + heading, number)
        }
    }

    // spectra-scenario: layout-issues / The last line is a heading / a larger line on page 2 of 4
    @Test("A heading left at the bottom of a page is reported there")
    func aHeadingLeftAtTheBottomOfAPageIsReportedThere() throws {
        let report = try report(document(4, headingAt: [2]))
        #expect(pages(widow, in: report) == [2])
        #expect(report.section(widow)?.first?.contains("3.6 Made up heading") == true)
        #expect(report.section(undecided) == nil)
        #expect(!report.contains("✅"))
    }

    // spectra-scenario: layout-issues / The last line is a heading / a range that does not start at page 1
    @Test("A page range that does not start at page 1 is checked in full", arguments: [("5-7", [6, 7]), ("6", [6]), ("1-5", []), ("3,7", [7])])
    func aPageRangeThatDoesNotStartAtPage1IsCheckedInFull(range: String, expected: [Int]) throws {
        let report = try report(document(8, headingAt: [6, 7]), range: range)
        #expect(pages(widow, in: report) == expected)
    }

    @Test("A page range gives the same answer as the whole of a long document")
    func aPageRangeGivesTheSameAnswerAsTheWholeOfALongDocument() throws {
        let document = document(60, headingAt: [31])
        let whole = try report(document)
        let part = try report(document, range: "30-32")
        #expect(whole.section(widow) == ["- p.31: 「3.93 Made up heading」"])
        #expect(part.section(widow) == whole.section(widow))
    }

    // spectra-scenario: layout-issues / The last line is a heading / the last page
    @Test("The last page of the document is checked", arguments: [nil, "4", "3-4"])
    func theLastPageOfTheDocumentIsChecked(range: String?) throws {
        #expect(try pages(widow, in: report(document(4, headingAt: [4]), range: range)) == [4])
    }

    // spectra-scenario: layout-issues / The last line is a heading / a bold line of body size
    @Test("A bold line of body size is a heading")
    func aBoldLineOfBodySizeIsAHeading() throws {
        let page = numbered(TestPDF.body(20) + [.text("1.2.3 Made up heading", y: 80, font: .bold)], 1)
        #expect(try pages(widow, in: report([page, numbered(TestPDF.body(20), 2)])) == [1])
    }

    @Test("A heading over two lines is reported once")
    func aHeadingOverTwoLinesIsReportedOnce() throws {
        let heading: [TestPDF.Item] = [
            .text("2 A made up heading that is long enough to need", y: 98, size: 14, font: .bold),
            .text("a second line", y: 80, size: 14, font: .bold),
        ]
        let report = try report([numbered(TestPDF.body(20) + heading, 1), numbered(TestPDF.body(20), 2)])
        #expect(pages(widow, in: report) == [1])
    }

    @Test("Running headers and footers are not the first or the last line")
    func runningHeadersAndFootersAreNotTheFirstOrTheLastLine() throws {
        let running: [TestPDF.Item] = [
            .text("Notes", y: 800), .text("Draft of a made up document, page x", y: 40, size: 14, font: .bold),
            .box(x: 72, y: 54, width: 450, height: 0.5), .box(x: 72, y: 792, width: 450, height: 0.5),
        ]
        let heading: [TestPDF.Item] = [.text("2 Made up heading", y: 80, size: 14, font: .bold)]
        let report = try report([
            .init(items: running + TestPDF.body(20)),
            .init(items: running + TestPDF.body(20) + heading),
            .init(items: running + TestPDF.body(20)),
        ])
        #expect(pages(widow, in: report) == [2])
        #expect(report.section(shortTop) == nil)
        #expect(report.section(undecided) == nil)
    }

    @Test("A page with little body text above the heading is checked")
    func aPageWithLittleBodyTextAboveTheHeadingIsChecked() throws {
        let page = numbered([
            .text("the short end of a paragraph.", y: 700), .text("2 A made up heading, wider than that", y: 80, size: 14, font: .bold),
        ], 1)
        #expect(try pages(widow, in: report([page, numbered(TestPDF.body(20), 2)])) == [1])
    }

    @Test("A page repeated on the next page is content, not a running header")
    func aPageRepeatedOnTheNextPageIsContentNotARunningHeader() throws {
        // As in slides that show one more item at a time.
        let slide: [TestPDF.Item] = (0..<12).map {
            .text("Made up line \(["a", "b", "c", "d"][$0 % 4]) that is the same on every page of the document", y: 700 - Double($0) * 14)
        } + [.text("2 Made up heading", y: 80, size: 14, font: .bold)]
        #expect(try pages(widow, in: report([numbered(slide, 1), numbered(slide, 2)])) == [1, 2])
    }

    // spectra-scenario: layout-issues / A short line at the top / a heading at the top of a page
    @Test("A short line at the top of a page is not a widow heading")
    func aShortLineAtTheTopOfAPageIsNotAWidowHeading() throws {
        let report = try report([
            numbered(TestPDF.body(40), 1),
            numbered([.text("2 Notes", y: 720, size: 14, font: .bold)] + TestPDF.body(40), 2),
            numbered([.text("so.", y: 720)] + TestPDF.body(40), 3),
        ])
        #expect(report.section(widow) == nil)
        #expect(pages(shortTop, in: report) == [2, 3])
        #expect(report.section(shortTop)?.first?.contains("2 Notes") == true)
    }

    @Test("Pieces at the same height are one line")
    func piecesAtTheSameHeightAreOneLine() throws {
        // A raised symbol above the first line, and a section number set apart from its title.
        let page = numbered([.text("n", y: 706, size: 6, x: 300), .text("Z", y: 690, size: 30, x: 300)]
            + TestPDF.body(20) + [
                .text("2.1", y: 80, size: 14, font: .bold), .text("Made up heading", y: 80, size: 14, font: .bold, x: 200),
            ], 1)
        let report = try report([page, numbered(TestPDF.body(20), 2)])
        #expect(report.section(shortTop) == nil)
        #expect(report.section(widow) == ["- p.1: 「2.1 Made up heading」"])
    }

    @Test("A last line that is not a heading is not reported", arguments: [
        TestPDF.Item.text("the short end of a paragraph.", y: 80),
        .text("an end without a full stop", y: 80),
        .text("Note: a bold sentence at the end of a paragraph.", y: 80, font: .bold),
        .text("a caption in small type", y: 80, size: 8, font: .bold),
    ])
    func aLastLineThatIsNotAHeadingIsNotReported(last: TestPDF.Item) throws {
        let report = try report([numbered(TestPDF.body(20) + [last], 1), numbered(TestPDF.body(20), 2)])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
    }

    @Test("A heading followed by text on the same page is not reported")
    func aHeadingFollowedByTextOnTheSamePageIsNotReported() throws {
        let page = numbered(
            TestPDF.body(20) + [.text("2 Made up heading", y: 120, size: 14, font: .bold)]
                + TestPDF.body(2, from: 100), 1)
        #expect(try report([page, numbered(TestPDF.body(20), 2)]).section(widow) == nil)
    }

    static let undecidedCases: [(TestPDF.Page, String)] = {
        let heading = TestPDF.Item.text("2 Made up heading", y: 300, size: 14, font: .bold)
        return [
            (.init(items: TestPDF.body(20) + [heading, .box(x: 100, y: 100, width: 300, height: 150)]), "圖形"),
            (.init(items: TestPDF.body(20) + [heading, .text("1 A made up note in small type", y: 80, size: 8)]), "小字"),
            (.init(items: TestPDF.body(20) + [heading] + (0..<8).map {
                .text("line \($0) of a long made up note in small type", y: 150 - Double($0) * 10, size: 8)
            }), "小字"),
            (.init(items: TestPDF.body(20) + [
                heading, .box(x: 100, y: 120, width: 300, height: 130), .text("A made up caption without a number.", y: 90),
            ]), "圖表"),
            (.init(items: TestPDF.body(20) + [heading, .text("Table 2 A made up caption of body size.", y: 200)]), "圖表"),
            (.init(items: TestPDF.body(20) + [.text("1.2.3 Made up heading", y: 300, font: .missing)]), "粗細"),
            (.init(items: TestPDF.body(20) + [
                .text("1.2.3 Made up heading", y: 300, font: .missing), .text("1 A made up note in small type", y: 80, size: 8),
            ]), "粗細"),
            (.init(items: TestPDF.body(20) + [.text(TestPDF.bodyLine, y: 300, font: .bold)]), "排滿整行"),
            (.init(items: [.text("Part One", y: 500, size: 24, font: .bold)]), "沒有內文"),
            (.init(items: TestPDF.body(20) + [heading], rotation: 90), "旋轉"),
            (.init(items: [.box(x: 100, y: 100, width: 300, height: 500)]), "文字"),
        ]
    }()

    // spectra-scenario: layout-issues / The data does not settle it / conditions and reasons
    @Test("A page that cannot be decided is listed with the reason", arguments: undecidedCases)
    func aPageThatCannotBeDecidedIsListedWithTheReason(page: TestPDF.Page, reason: String) throws {
        let report = try report([page, .init(items: TestPDF.body(40)), .init(items: TestPDF.body(40))])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains(reason) == true)
        #expect(!report.contains("✅ 沒有發現明顯排版 issue"))
    }

    // spectra-scenario: layout-issues / The data does not settle it / a document with text in two sizes
    @Test("In a document with text in two sizes, a line in the larger size is not reported as a heading")
    func inADocumentWithTextInTwoSizesALineInTheLargerSizeIsNotReportedAsAHeading() throws {
        let listing: [TestPDF.Item] = (0..<45).map {
            .text("a made up line of a long listing, in small type, number \($0)", y: 640 - Double($0) * 11, size: 8)
        }
        let page = { (last: TestPDF.Item) in
            TestPDF.Page(items: TestPDF.body(4) + listing + [last])
        }
        let report = try report([
            page(.text("a line of text without a full stop", y: 80)), page(.text("a line of text.", y: 80)),
            page(.text("2 Made up heading", y: 80, size: 14, font: .bold)),
        ])
        #expect(pages(widow, in: report) == [3])
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains("字級") == true)
    }

    // spectra-scenario: layout-issues / The data does not settle it / the same line on neighbouring pages
    @Test("A heading that nearby pages repeat at the same height is listed as undecided")
    func aHeadingThatNearbyPagesRepeatAtTheSameHeightIsListedAsUndecided() throws {
        let page = { number in
            numbered(TestPDF.body(20) + [.text("Practice", y: 80, size: 14, font: .bold)], number)
        }
        let report = try report([page(1), page(2), numbered(TestPDF.body(20), 3)])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1, 2])
        #expect(report.section(undecided)?.first?.contains("同樣的一行") == true)
    }

    private static let plot: [TestPDF.Item] = [
        .text("score", y: 262, x: 200), .box(x: 215, y: 120, width: 1, height: 135), .box(x: 215, y: 120, width: 150, height: 1),
        .text("20", y: 220, x: 195), .text("10", y: 170, x: 195), .text("1 2 3", y: 106, x: 250), .text("time in s", y: 118, x: 372),
        .box(x: 230, y: 130, width: 40, height: 60),
    ]
    private static let caption = TestPDF.Item.text("Figure 1: a made up caption.", y: 80)
    private static let figureCases: [(name: String, below: [TestPDF.Item], isListed: Bool)] = [
        ("a plot with labels", plot, true),
        ("a plot with labels and a caption", plot + [caption], true),
        ("rows of a table and its caption", [.text("Alpha 1 2", y: 260, x: 200), .text("Beta 3 4", y: 246, x: 200), .text("Table 1 Caption", y: 220)], true),
        ("a paragraph and a plot", [.text("One short line.", y: 280)] + plot + [caption], false),
        ("a list and a plot", [.text("• Apples", y: 280, x: 90)] + plot + [caption], false),
        ("a list", [.text("• Apples", y: 280, x: 90), .text("• Pears", y: 266, x: 90)], false),
        ("a plot and a page of text", [.box(x: 215, y: 200, width: 150, height: 90)] + TestPDF.body(8, from: 180), false),
    ]

    // spectra-scenario: layout-issues / The data does not settle it / figures with text, and text above figures
    @Test("A heading is undecided when a figure or a table is the first thing below it", arguments: [
        TestPDF.Item.text("2 Made up heading", y: 300, size: 14, font: .bold),
        .text("2 Made up heading", y: 300, size: 14, font: .bold, x: 200),
        .text("1.2 Made up heading", y: 300, font: .missing),
        // The title page has three lines in this size.
        .text("Made up heading", y: 300, size: 12.5),
    ])
    func aHeadingIsUndecidedWhenAFigureOrATableIsTheFirstThingBelowIt(heading: TestPDF.Item) throws {
        let title = TestPDF.Page(items: (0..<3).map { .text("Ann Example \($0)", y: 600 - Double($0) * 16, size: 12.5, x: 250) })
        for (name, below, isListed) in Self.figureCases {
            let report = try report([title, .init(items: TestPDF.body(20) + [heading] + below), .init(items: TestPDF.body(30))])
            #expect(!pages(widow, in: report).contains(2), "\(name)")
            #expect(pages(undecided, in: report).contains(2) == isListed, "\(name)")
        }
        // Also as the first line of its page.
        let report = try report([title, .init(items: [heading] + Self.plot), .init(items: TestPDF.body(30))])
        #expect(pages(undecided, in: report).contains(2))
    }

    // spectra-scenario: layout-issues / The last line is a heading / a word made of roman numerals
    @Test("A word made of roman numerals is a heading, not a page number", arguments: [("Mix", [1]), ("xii", []), ("XII", [])])
    func aWordMadeOfRomanNumeralsIsAHeadingNotAPageNumber(text: String, expected: [Int]) throws {
        let page = TestPDF.Page(items: TestPDF.body(20) + [.text(text, y: 80, size: 14, font: .bold)])
        #expect(try pages(widow, in: report([page, .init(items: TestPDF.body(30))])) == expected)
    }

    // spectra-scenario: layout-issues / The data does not settle it / a page larger than the format allows
    @Test("A page larger than the PDF format allows is not drawn", arguments: [200_000.0, 1e20])
    func aPageLargerThanThePDFFormatAllowsIsNotDrawn(side: Double) throws {
        let page = TestPDF.Page(items: TestPDF.body(20) + [.text("2 Made up heading", y: 300, size: 14, font: .bold)], side: side)
        #expect(try pages(undecided, in: report([page])) == [1])
    }

    @Test("A page with only its page number is not listed, and one with a drawing is")
    func aPageWithOnlyItsPageNumberIsNotListedAndOneWithADrawingIs() throws {
        let report = try report([
            numbered(TestPDF.body(40), 1), numbered([], 2),
            numbered([.box(x: 100, y: 100, width: 300, height: 500)], 3), numbered(TestPDF.body(40), 4),
        ])
        #expect(pages(undecided, in: report) == [3])
    }

    @Test("The end of a sentence and a list item cannot be headings", arguments: [
        ("這是一句話。", true), ("這是一句話︒", true), ("「這是一句話。」", true), ("a sentence.)", true),
        ("第三節 虛構的標題", false), ("Is it a heading?", false), ("標題（附錄）", false), ("• Apples", true),
    ])
    func theEndOfASentenceAndAListItemCannotBeHeadings(text: String, isText: Bool) {
        #expect(PageLayout.canBeHeading(text) == !isText)
    }

    @Test("Body text in a font whose weight is unknown is not listed")
    func bodyTextInAFontWhoseWeightIsUnknownIsNotListed() throws {
        let body: [TestPDF.Item] = (0..<20).map { .text(TestPDF.bodyLine, y: 700 - Double($0) * 14, font: .missing) }
        let end = TestPDF.Item.text("the short end of a paragraph.", y: 80, font: .missing)
        let report = try report([.init(items: body), .init(items: body + [end]), .init(items: body)])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
    }

    @Test("Page metrics do not call a short first line a widow heading")
    func pageMetricsDoNotCallAShortFirstLineAWidowHeading() throws {
        let path = try directory.write(
            TestPDF.data([.init(items: [.text("2 Notes", y: 720)] + TestPDF.body(20))]), to: "test.pdf")
        let metrics = getPageMetrics(pdfPath: path, pageNumber: 1)
        #expect(!metrics.contains("widow heading"))
        #expect(metrics.contains(shortTop))
    }

    // spectra-scenario: layout-issues / A short line at the top / a short running header
    @Test("A short running header is not a short first line, in either tool")
    func aShortRunningHeaderIsNotAShortFirstLineInEitherTool() throws {
        let page = TestPDF.Page(items: [.text("Notes", y: 800)] + TestPDF.body(40))
        let path = try directory.write(TestPDF.data([page, page, page]), to: "test.pdf")
        #expect(!getPageMetrics(pdfPath: path, pageNumber: 2).contains(shortTop))
        #expect(detectLayoutIssues(pdfPath: path, pageRange: nil).section(shortTop) == nil)
    }
}
