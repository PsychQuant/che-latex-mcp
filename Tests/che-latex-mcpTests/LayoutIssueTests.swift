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
            (.init(items: TestPDF.body(20) + [.text("1.2.3 Made up heading", y: 300, font: .missing)]), "粗細"),
            (.init(items: TestPDF.body(20) + [
                .text("1.2.3 Made up heading", y: 300, font: .missing), .text("1 A made up note in small type", y: 80, size: 8),
            ]), "粗細"),
            (.init(items: TestPDF.body(20) + [.text(TestPDF.bodyLine, y: 300, font: .bold)]), "排滿整行"),
            (.init(items: [.text("Part One", y: 500, size: 24, font: .bold)]), "沒有內文"),
            (.init(items: TestPDF.body(20) + [heading], rotation: 90), "旋轉"),
            (.init(items: [.box(x: 100, y: 100, width: 300, height: 500)]), "文字"),
            (.init(items: [.box(x: 0, y: 837, width: 595, height: 5)]), "文字"),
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

    /// Two pieces on one line, as TeX writes a formula in a heading.
    private static func line(_ first: String, _ firstFont: TestPDF.Font, _ second: String, _ secondFont: TestPDF.Font) -> [TestPDF.Item] {
        [.text(first, y: 80, font: firstFont), .text(second, y: 80, font: secondFont, x: 250)]
    }

    // spectra-scenario: layout-issues / The data does not settle it / a line that is bold in part
    @Test("A short last line that is bold in part, or whose weight is known in part, is undecided", arguments: [
        (line("2.1 Made up estimate of", .bold, "n", .regular), "一部分是粗體"),
        (line("2.1 of", .bold, "a much longer regular part", .regular), "一部分是粗體"),
        (line("2.1.3", .bold, "n", .regular), "一部分是粗體"),
        (line("Made up", .missing, "a much longer part in a font that is here", .times), "粗細"),
        (line("2.1 of", .bold, "a much longer part in a lost font", .missing), "粗細"),
    ])
    func aShortLastLineThatIsBoldInPartOrWhoseWeightIsKnownInPartIsUndecided(last: [TestPDF.Item], reason: String) throws {
        let report = try report([.init(items: TestPDF.body(20) + last), .init(items: TestPDF.body(30))])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains(reason) == true)
    }

    @Test("A last line that is bold in part and is text is not listed", arguments: [
        line("Note", .bold, "that this is a sentence.", .regular), line("Table 2", .bold, "A made up caption", .regular),
    ])
    func aLastLineThatIsBoldInPartAndIsTextIsNotListed(last: [TestPDF.Item]) throws {
        let report = try report([.init(items: TestPDF.body(20) + last), .init(items: TestPDF.body(30))])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
    }

    @Test("In a document whose text is bold, a line that is bold in part is not listed")
    func inADocumentWhoseTextIsBoldALineThatIsBoldInPartIsNotListed() throws {
        let body = { (top: Double) in (0..<20).map { TestPDF.Item.text(TestPDF.bodyLine, y: top - Double($0) * 14, font: .bold) } }
        let report = try report([.init(items: body(700) + Self.line("an end without", .bold, "n", .regular)), .init(items: body(690))])
        #expect(report.section(undecided) == nil)
    }

    // spectra-scenario: layout-issues / The data does not settle it / a line of unknown weight in a document whose text is bold
    @Test("In a document whose text is bold, a line with letters of unknown weight is listed", arguments: [
        line("Ma", .bold, "a much longer part in a lost font", .missing),
        line("Ma", .bold, "a much longer part in a lost font", .missing) + [.text("n", y: 80, font: .times, x: 60)],
    ])
    func inADocumentWhoseTextIsBoldALineWithLettersOfUnknownWeightIsListed(last: [TestPDF.Item]) throws {
        let body = { (top: Double) in (0..<20).map { TestPDF.Item.text(TestPDF.bodyLine, y: top - Double($0) * 14, font: .bold) } }
        let report = try report([.init(items: body(700) + last), .init(items: body(690))])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains("粗細") == true)
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / marks before headings and list items
    @Test("A bold or larger last line that starts with a mark is undecided, not a heading and not passed over", arguments: [
        ("#abcd", "■研究目的"), ("^ABC def", "△ABC 的外心"), ("> gh", "▶ 項目"),
    ], [11.0, 14])
    func aBoldOrLargerLastLineThatStartsWithAMarkIsUndecided(line: (String, String), size: Double) throws {
        let last = TestPDF.Item.text(line.0, y: 80, size: size, font: .marks)
        let report = try report([numbered(TestPDF.body(20) + [last], 1), numbered(TestPDF.body(20), 2)])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first == "- p.1: 「\(line.1)」開頭是項目記號，可能是清單項目，也可能是標題")
        #expect(!report.contains("✅ 沒有發現明顯排版 issue"))
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / an ordinary list item
    @Test("An ordinary list item is not listed, also when its weight is not known or a part of it is bold", arguments: [
        [TestPDF.Item.text("• Apples", y: 80)], [.text("• Apples", y: 80, font: .missing)], [.text("- Apples", y: 80, font: .missing)],
        line("• Apples", .bold, "are made up", .regular),
    ])
    func anOrdinaryListItemIsNotListed(last: [TestPDF.Item]) throws {
        let report = try report([numbered(TestPDF.body(20) + last, 1), numbered(TestPDF.body(20), 2)])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / an ordinary item on a slide
    @Test("An ordinary item on a beamer slide in the default fonts is not listed when the slide also has bold text")
    func anOrdinaryItemOnASlideWithBoldTextIsNotListed() throws {
        let slide = { (number: Int, item: String) in
            TestPDF.Page(items: [
                .text("Note \(number).", y: 300, font: .slideBold),
                .text("Some made up text for slide \(number) that runs on for a while.", y: 300, font: .slide, x: 120),
                .text(">", y: 270, font: .marks), .text("Apples \(number) are made up", y: 270, font: .slide, x: 88),
                .text(">", y: 250, font: .marks), .text(item, y: 250, font: .slide, x: 88),
            ])
        }
        let report = try report([slide(1, "Pears are made up"), slide(2, "Figs are not real"), slide(3, "Plums")])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / another mark before type of unknown weight
    @Test("A last line of unknown weight that starts with a mark other than a bullet is undecided")
    func aLastLineOfUnknownWeightThatStartsWithAnotherMarkIsUndecided() throws {
        let last = [TestPDF.Item.text("#", y: 80, font: .marks), .text("Made up", y: 80, font: .missing, x: 88)]
        let report = try report([numbered(TestPDF.body(20) + last, 1), numbered(TestPDF.body(20), 2)])
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains("粗細") == true)
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / a bold or larger bullet
    @Test("A bold or larger line that starts with a bullet is undecided", arguments: [
        TestPDF.Item.text("• Apples", y: 80, font: .bold), .text("• Apples", y: 80, size: 14), .text("- Apples", y: 80, font: .bold),
    ])
    func aBoldOrLargerLineThatStartsWithABulletIsUndecided(last: TestPDF.Item) throws {
        let report = try report([numbered(TestPDF.body(20) + [last], 1), numbered(TestPDF.body(20), 2)])
        #expect(report.section(widow) == nil)
        #expect(pages(undecided, in: report) == [1])
        #expect(report.section(undecided)?.first?.contains("項目記號") == true)
    }

    @Test("A heading below bold list items is reported")
    func aHeadingBelowBoldListItemsIsReported() throws {
        let page = numbered([.text("• Made up", y: 720, font: .bold), .text("2 Made up heading", y: 80, size: 14, font: .bold)], 1)
        #expect(try pages(widow, in: report([page, numbered(TestPDF.body(20), 2)])) == [1])
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / the range of the marks
    @Test("The marks are those of the named ranges", arguments: [
        "▶ Key idea", "▶重點", "•Key idea", "▷ Idea", "◆ 重點", "■重點", "△ABC", "⋄Idea", "♦Idea", "♢Idea", "⋆ Idea", "★ 重點", "∙Idea", "∘ Idea",
        "→Idea", "⇒ Idea", "⇝Idea", "⟶ Idea", "⟹ Idea", "⤷ Idea", "⬤ Idea", "➔ Idea", "➤ Idea", "☞ Idea", "✓ Idea", "✘ Idea", "❖ Idea", "⧫ Idea", "📌 重點",
        "⊙ Idea", "※ 重點", "» Idea", "・重點", "·Idea", "∗Idea", "- Idea", "– Idea", "－ 重點", "* Idea", "− Idea",
    ])
    func theMarksAreThoseOfTheNamedRanges(text: String) {
        #expect(PageLayout.startsWithListMark(text))
    }

    // spectra-scenario: layout-issues / A mark at the start of a line
    @Test("The first and the last character of each range are marks, and the ones beside it are not", arguments: [
        (0x2190, 0x21FF), (0x25A0, 0x2775), (0x2794, 0x27BF), (0x27F0, 0x27FF), (0x2900, 0x29FF), (0x2B00, 0x2BFF), (0x1F300, 0x1FAFF),
        (0x2022, 0x2023), (0x2043, 0x2043), (0x00B7, 0x00B7), (0x30FB, 0x30FB), (0x203B, 0x203B), (0x00BB, 0x00BB), (0x20DD, 0x20DD),
        (0x2217, 0x2219), (0x2295, 0x2299), (0x22B2, 0x22B5), (0x22C4, 0x22C6),
    ] as [(UInt32, UInt32)])
    func theFirstAndTheLastCharacterOfEachRangeAreMarks(first: UInt32, last: UInt32) throws {
        let isMark = { (value: UInt32) in try PageLayout.startsWithListMark("\(#require(Unicode.Scalar(value))) Idea") }
        #expect(try isMark(first) && isMark(last))
        #expect(try !isMark(first - 1) && !isMark(last + 1))
    }

    // spectra-scenario: layout-issues / The last line starts with a mark / the range of the marks
    @Test("A number, a letter, a bracket or a dash without a space is not a mark", arguments: [
        "1. Idea", "（1）標題", "(a) Idea", "①標題", "❶標題", "§ 3 Idea", "-5 degrees", "*p-values", "「標題」之後", "“Idea” and more", "α and β", "∑ of parts", "#1 Idea", "",
    ])
    func aNumberALetterABracketOrADashWithoutASpaceIsNotAMark(text: String) {
        #expect(!PageLayout.startsWithListMark(text))
    }

    // spectra-scenario: layout-issues / A figure or a table below a heading / a bold row at the bottom of a table
    @Test("A bold row at the bottom of a table is taken for a heading, and every report says that this happens", arguments: [TestPDF.Font.bold, .regular])
    func aBoldRowAtTheBottomOfATableIsTakenForAHeadingAndEveryReportSaysThatThisHappens(numbers: TestPDF.Font) throws {
        let note = "表格的粗體列"
        let table: [TestPDF.Item] = [
            .text("Table 1 Caption", y: 126), .text("Alpha 1 2", y: 100, x: 200),
            .text("Total", y: 80, font: .bold, x: 200), .text("3 4", y: 80, font: numbers, x: 240),
        ]
        let report = try report([numbered(TestPDF.body(20) + table, 1), numbered(TestPDF.body(20), 2)])
        #expect(report.section(widow)?.first == "- p.1: 「Total 3 4」")
        #expect(report.components(separatedBy: note).count == 2)
        #expect(try self.report(document(3, headingAt: [])).components(separatedBy: note).count == 2)
    }

    private static let notChecked = "標題下面接著圖或表的頁面沒有檢查"

    // spectra-scenario: layout-issues / A figure or a table below a heading / contents below a heading
    @Test("A heading with a caption, a table or labels below it is not judged, and the report says so", arguments: [
        [TestPDF.Item.box(x: 100, y: 120, width: 300, height: 130), .text("Figure 1: a made up caption", y: 90)],
        [.text("Table 1 Caption", y: 260), .text("Alpha 1 2", y: 240, x: 200), .text("Beta 3 4", y: 226, x: 200)],
        [.box(x: 215, y: 120, width: 150, height: 1), .text("time in s", y: 100, x: 250)],
        [.text("Table 1 A made up caption", y: 280, font: .bold)],
    ])
    func aHeadingWithACaptionATableOrLabelsBelowItIsNotJudgedAndTheReportSaysSo(below: [TestPDF.Item]) throws {
        let heading = TestPDF.Item.text("2 Made up heading", y: 300, size: 14, font: .bold)
        let report = try report([.init(items: TestPDF.body(20) + [heading] + below), .init(items: TestPDF.body(30))])
        #expect(report.section(widow) == nil)
        #expect(report.section(undecided) == nil)
        #expect(report.contains(Self.notChecked))
    }

    // spectra-scenario: layout-issues / A figure or a table below a heading / reports with and without findings
    @Test("Every report says that a heading above a figure or a table was not checked", arguments: [Set<Int>(), [2]])
    func everyReportSaysThatAHeadingAboveAFigureOrATableWasNotChecked(headings: Set<Int>) throws {
        #expect(try report(document(3, headingAt: headings)).components(separatedBy: Self.notChecked).count == 2)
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

    @Test("The end of a sentence and a caption cannot be headings", arguments: [
        ("這是一句話。", true), ("這是一句話︒", true), ("「這是一句話。」", true), ("a sentence.)", true),
        ("第三節 虛構的標題", false), ("Is it a heading?", false), ("標題（附錄）", false), ("圖 3 各組的平均", true), ("Table 2", true), ("表面張力", false),
    ])
    func theEndOfASentenceAndACaptionCannotBeHeadings(text: String, isText: Bool) {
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
