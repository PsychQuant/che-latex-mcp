import Foundation
import Testing
@testable import che_latex_mcp

/// The empty part at the bottom of a page, in `detect_layout_issues` and `get_page_metrics`.
struct EmptyBottomTests {
    let directory: TemporaryDirectory

    init() throws { directory = try TemporaryDirectory() }

    private struct Result {
        /// The lines about the empty bottom of a page, by page number.
        var listed: [Int: String] = [:]
        var metrics: [String] = []

        func percent(_ page: Int) -> Double? {
            metrics[page - 1].firstMatch(of: /最後一行距離頁底：([\d.]+)%/).flatMap { Double($0.1) }
        }
        /// Whether `page` ends its text at the height `y` of a page of A4 paper.
        func ends(_ page: Int, at y: Double) -> Bool { percent(page).map { abs($0 - y / 8.42) < 1 } ?? false }
        func warns(_ page: Int) -> Bool { metrics[page - 1].contains("頁底大量留白") }
        func mentionsDrawing(_ page: Int) -> Bool { metrics[page - 1].contains("下面還有圖形或底色") }
    }

    private func measure(_ pages: [TestPDF.Page]) throws -> Result {
        let path = try directory.write(TestPDF.data(pages), to: "test.pdf")
        var result = Result()
        for line in detectLayoutIssues(pdfPath: path, pageRange: nil).section("頁尾大量留白") ?? [] {
            if let page = line.firstMatch(of: /^- p\.(\d+)/).flatMap({ Int($0.1) }) { result.listed[page] = line }
        }
        result.metrics = pages.indices.map { getPageMetrics(pdfPath: path, pageNumber: $0 + 1) }
        return result
    }

    /// A full page, and a page whose text ends at y = 730, both with a page number.
    private func short(under decoration: [TestPDF.Item] = []) -> [TestPDF.Page] {
        [52, 6].enumerated().map { index, count in
            TestPDF.Page(items: decoration + TestPDF.body(count, from: 800) + [.text("\(index + 1)", y: 40, x: 295)])
        }
    }

    // spectra-scenario: layout-issues / Text ends high on the page / a page number under a short page
    @Test("A page number at the bottom does not hide that the page is empty")
    func aPageNumberDoesNotHideThatThePageIsEmpty() throws {
        let result = try measure(short())
        #expect(result.listed.keys.sorted() == [2])
        #expect(result.listed[2] == "- p.2: 距頁底 86.4%")
        #expect(result.ends(1, at: 83) && result.ends(2, at: 727))
        #expect(!result.warns(1) && result.warns(2) && !result.mentionsDrawing(2))
    }

    // spectra-scenario: layout-issues / Text ends high on the page / a running header and footer
    @Test("Running headers and footers are not the last line of the text")
    func runningLinesAreNotTheLastLineOfTheText() throws {
        let running: [TestPDF.Item] = [.text("Made up title of the chapter", y: 820), .text("Made up name", y: 40)]
        let result = try measure([52, 6, 52, 0].map { TestPDF.Page(items: TestPDF.body($0, from: 790) + running) })
        #expect(result.listed.keys.sorted() == [2])
        #expect(result.ends(2, at: 717) && result.ends(4, at: 817))
    }

    // spectra-scenario: layout-issues / Text ends high on the page / a page of three lines
    @Test("A page of three lines or fewer is not listed")
    func aPageOfThreeLinesIsNotListed() throws {
        let title = TestPDF.Page(items: TestPDF.body(3, from: 600))
        let footer: [TestPDF.Item] = [.text("Made up name", y: 40), .text("Made up date", y: 40, x: 450)]
        let result = try measure([title] + short() + [.init(items: TestPDF.body(2, from: 800) + footer)])
        #expect(result.listed.keys.sorted() == [3])
        #expect(result.warns(1))
    }

    // spectra-scenario: layout-issues / Nearby pages have the same lines / a slide shown step by step
    @Test("On a slide shown step by step, the distance is that of its last item")
    func aSlideShownStepByStepEndsAtItsLastItem() throws {
        let footer = TestPDF.Item.text("Made up name", y: 40)
        let ends = [650.0, 560, 470, 100]
        let steps = ends.indices.map { step in
            TestPDF.Page(items: [.text("Made up title", y: 780, size: 17), footer]
                + ends[...step].enumerated().map { .text("Made up item \("abcd".map(String.init)[$0])", y: $1) })
        }
        let result = try measure([.init(items: TestPDF.body(40) + [footer])] + steps)
        for (step, end) in ends.enumerated() { #expect(result.ends(step + 2, at: end - 3), "step \(step + 1)") }
        #expect(result.listed.keys.sorted() == [3, 4])
    }

    // spectra-scenario: layout-issues / Nearby pages have the same lines / a note on every step of a slide
    @Test("A note that every step of a slide shows is the last line of each step")
    func aNoteOnEveryStepIsTheLastLine() throws {
        let footer = TestPDF.Item.text("Made up name", y: 40)
        let steps = (1...6).map { count in
            TestPDF.Page(items: [.text("Made up title", y: 780, size: 17), .text("1 A made up note.", y: 100, size: 8), footer]
                + (0..<count).map { .text("Made up item \("abcdef".map(String.init)[$0])", y: 700 - 60 * Double($0)) })
        }
        let full = TestPDF.Page(items: TestPDF.body(40) + [footer])
        let result = try measure([full] + steps + [full])
        #expect(result.listed.isEmpty)
        #expect((2...7).allSatisfy { result.ends($0, at: 98) })
    }

    // spectra-scenario: layout-issues / Nearby pages have the same lines / a page of running lines between short pages
    @Test("A page with only a header and a footer between short pages is empty up to the header")
    func aPageOfRunningLinesBetweenShortPagesIsEmpty() throws {
        let running: [TestPDF.Item] = [.text("Made up title of the chapter", y: 820), .text("Made up name", y: 40)]
        let result = try measure(["first", "second", nil, "third", "fourth"].map { word in
            .init(items: running + (word.map { [.text("The \($0) made up line", y: 760)] } ?? []))
        })
        #expect(result.ends(3, at: 817))
        #expect([1, 2, 4, 5].allSatisfy { result.ends($0, at: 757) })
        // With no other page, the footer of the page in the middle is not found, but that of the pages around it is.
        let three = try measure(["first", nil, "second"].map { word in
            .init(items: running + (word.map { [.text("The \($0) made up line", y: 760)] } ?? []))
        })
        #expect(three.ends(1, at: 757) && three.ends(3, at: 757))
    }

    // spectra-scenario: layout-issues / Nearby pages have the same lines / the same page twice
    @Test("A page that is the same as the next one has no footer", arguments: [[700.0, 500, 300, 100], [340, 260, 180, 100]])
    func aPageThatIsTheSameAsTheNextHasNoFooter(heights: [Double]) throws {
        let page = TestPDF.Page(items: heights.map { .text("Made up line at \(Int($0))", y: $0) })
        let result = try measure([page, page])
        #expect(result.listed.isEmpty)
        #expect(result.ends(1, at: 97) && result.ends(2, at: 97))
    }

    // spectra-scenario: layout-issues / Nearby pages have the same lines / the same text under another title
    @Test("Lines in the middle of the page are text, although nearby pages have them")
    func linesInTheMiddleOfThePageAreText() throws {
        let result = try measure(["first", "second", "third"].map { title in
            .init(items: [.text("The \(title) made up title", y: 780)]
                + [320.0, 280, 240].map { .text("Made up line at \(Int($0))", y: $0) })
        })
        #expect(result.listed.isEmpty)
        #expect((1...3).allSatisfy { result.ends($0, at: 237) })
    }

    // spectra-scenario: layout-issues / Text ends high on the page / a note at the bottom
    @Test("A note at the bottom of the page is the last line")
    func aNoteAtTheBottomIsTheLastLine() throws {
        var pages = short()
        pages[1].items.append(.text("1 A made up note.", y: 70, size: 8))
        let result = try measure(pages)
        #expect(result.listed.isEmpty)
        #expect(result.ends(2, at: 68) && !result.warns(2))
    }

    // spectra-scenario: layout-issues / Text ends high on the page / a page that does not begin at zero
    @Test("The distance is counted from the lower edge of the page, wherever that is")
    func theDistanceIsCountedFromTheLowerEdgeOfThePage() throws {
        let shift = 300.0
        let text = TestPDF.body(6, from: 800 + shift) + [.text("1", y: 40 + shift, x: 295)]
        let box = TestPDF.Item.box(x: 100 + shift, y: 200 + shift, width: 90, height: 90)
        let result = try measure([.init(items: text, origin: shift), .init(items: text + [box], origin: shift)])
        #expect(result.ends(1, at: 727) && result.ends(2, at: 727))
        #expect(!result.mentionsDrawing(1) && result.mentionsDrawing(2))
    }

    // spectra-scenario: layout-issues / A drawing stands under the text / a figure or a background
    @Test("The report says when something is drawn under the last line", arguments: [
        [.box(x: 150, y: 100, width: 200, height: 250)],
        [.box(x: 0, y: 0, width: 50, height: 842)],
    ] as [[TestPDF.Item]])
    func theReportSaysWhenSomethingIsDrawnUnderTheLastLine(drawing: [TestPDF.Item]) throws {
        let result = try measure(short(under: drawing))
        #expect(result.listed.keys.sorted() == [2])
        #expect(result.listed[2]?.contains("下面還有圖形或底色") == true)
        #expect(result.ends(2, at: 727))
        #expect(!result.warns(2) && result.mentionsDrawing(2) && !result.mentionsDrawing(1))
    }

    // spectra-scenario: layout-issues / A drawing stands under the text / a thin rule
    @Test("A thin rule above the page number is not a drawing")
    func aThinRuleIsNotADrawing() throws {
        let result = try measure(short(under: [.box(x: 72, y: 60, width: 450, height: 1)]))
        #expect(result.listed[2]?.contains("圖形") == false)
        #expect(result.warns(2) && !result.mentionsDrawing(2))
    }

    // spectra-scenario: layout-issues / A rotated page or a page without text / no answer for a rotated page
    @Test("A rotated page is not measured", arguments: [90, 180, 270])
    func aRotatedPageIsNotMeasured(rotation: Int) throws {
        var pages = short()
        pages[1].rotation = rotation
        let result = try measure(pages)
        #expect(result.listed.isEmpty)
        #expect(result.metrics[1].contains("最後一行距離頁底：沒有量（頁面旋轉過）"))
        #expect(!result.warns(2) && !result.mentionsDrawing(2))
    }

    // spectra-scenario: layout-issues / A rotated page or a page without text / an empty page and a picture
    @Test("A page without text is empty up to its upper edge")
    func aPageWithoutTextIsEmptyUpToItsUpperEdge() throws {
        let picture = TestPDF.Page(items: [.box(x: 100, y: 90, width: 300, height: 600)])
        let number = TestPDF.Page(items: [.text("3", y: 40, x: 295)])
        let result = try measure([.init(items: []), picture, number])
        #expect(result.listed.isEmpty)
        #expect((1...3).allSatisfy { result.percent($0) == 100 })
        #expect(result.warns(1) && !result.warns(2) && result.mentionsDrawing(2) && result.warns(3))
    }
}
