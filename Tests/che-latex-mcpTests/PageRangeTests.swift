import Foundation
import MCP
import PDFKit
import Testing
@testable import che_latex_mcp

struct PageRangeTests {
    /// The tools that take a `page_range`. `compile_diff` hands its range to `compare_pdfs`.
    enum Tool: CaseIterable { case detect, overlaps, compare, preview }

    let directory: TemporaryDirectory

    init() throws { directory = try TemporaryDirectory() }

    private var output: String { directory.url.appendingPathComponent("output").path }

    private func call(_ tool: Tool, _ path: String, before: String? = nil, range: String?) -> String {
        switch tool {
        case .detect: detectLayoutIssues(pdfPath: path, pageRange: range)
        case .overlaps: findOverlaps(pdfPath: path, pageRange: range, threshold: 4)
        case .compare:
            comparePdfs(beforePdf: before ?? path, afterPdf: path, pageRange: range, outputDir: output, saveDiffImages: true)
        case .preview: previewRange(pdfPath: path, pageRange: range ?? "", outputDir: output, scale: 0.2)
        }
    }

    /// Two PDFs that differ on every page. Each page of the second has text on top of other text and much white space,
    /// so that every tool names each page it processes.
    private func pdfs(_ count: Int, before: Int? = nil) throws -> (before: String, after: String) {
        let page = TestPDF.Page(items: TestPDF.body(10))
        let changed = TestPDF.Page(items: TestPDF.body(10) + [.text("Another line over it", y: 695)])
        return (try directory.write(TestPDF.data(Array(repeating: page, count: before ?? count)), to: "before.pdf"),
                try directory.write(TestPDF.data(Array(repeating: changed, count: count)), to: "after.pdf"))
    }

    /// The page numbers the report names, each once, in the order of the report.
    private func pages(in report: String) -> [Int] {
        report.components(separatedBy: "\n")
            .compactMap { $0.firstMatch(of: /^(?:- |## )p\.(\d+)/).flatMap { Int($0.1) } }
            .reduce(into: []) { pages, page in if !pages.contains(page) { pages.append(page) } }
    }

    /// The parts of the range the report lists, with the reasons.
    private func listed(in report: String) -> [[String]] {
        report.components(separatedBy: "\n")
            .compactMap { $0.wholeMatch(of: /- 「(.*)」：(.+)/).map { [String($0.1), String($0.2)] } }
    }

    // MARK: Every part of a page range is used or reported

    // spectra-scenario: page-range / A part that is not used as written / good and bad parts together
    @Test("The good parts of a range are processed, and the others are listed with the reason", arguments: Tool.allCases)
    func theGoodPartsOfARangeAreProcessedAndTheOthersAreListed(tool: Tool) throws {
        let files = try pdfs(5)
        let report = call(tool, files.after, before: files.before, range: "4, 7-5, 1-2, 5-, 2")
        #expect(pages(in: report) == [1, 2, 4])
        #expect(listed(in: report) == [["7-5", "起頁比終頁大"], ["5-", "不是頁碼，也不是「起頁-終頁」"]])
    }

    // spectra-scenario: page-range / A part that is not used as written / a clean report on a part of the range
    @Test("A report without findings says when it speaks of a part of the range only", arguments: [
        (Tool.detect, "✅ 沒有發現明顯排版 issue", "✅ 檢查過的頁面沒有發現明顯排版 issue"),
        (.overlaps, "✅ 無重疊", "✅ 檢查過的頁面無重疊"),
        (.compare, "✅ 比較範圍內無視覺差異", "✅ 檢查過的頁面無視覺差異"),
    ])
    func aReportWithoutFindingsSaysWhenItSpeaksOfAPartOfTheRangeOnly(tool: Tool, all: String, some: String) throws {
        let full = TestPDF.Page(items: TestPDF.body(56, from: 805))
        let path = try directory.write(TestPDF.data(Array(repeating: full, count: 5)), to: "full.pdf")
        #expect(call(tool, path, range: "1-2").contains(all))
        let partial = call(tool, path, range: "1-2, x")
        #expect(partial.contains(some))
        #expect(!partial.contains(all))
    }

    // spectra-scenario: page-range / A part that is not used as written / a range that ends after the last page
    @Test("A range is cut to the pages of the document, whatever its numbers are", arguments: Tool.allCases, [
        ("4-90", [4, 5], true), ("0-2", [1, 2], true), ("1-9223372036854775807", [1, 2, 3, 4, 5], true),
        ("3-99999999999999999999999", [3, 4, 5], true), (" 2 - 3 ,, 5,", [2, 3, 5], false),
    ])
    func aRangeIsCutToThePagesOfTheDocument(tool: Tool, range: (text: String, pages: [Int], isListed: Bool)) throws {
        let files = try pdfs(5)
        let report = call(tool, files.after, before: files.before, range: range.text)
        #expect(pages(in: report) == range.pages)
        #expect(listed(in: report).map(\.[0]) == (range.isListed ? [range.text] : []))
        #expect(listed(in: report).allSatisfy { $0[1].contains("1 到 5") })
    }

    // spectra-scenario: page-range / A part that is not used as written / ranges put together at random
    @Test("A page is used exactly when a part names it, and every other part is listed")
    func aPageIsUsedExactlyWhenAPartNamesIt() throws {
        var generator = SeededGenerator(state: 3)
        let characters = Array("0123456789123456789-----,,,,  \nx")
        for _ in 0..<3_000 {
            let text = String((0..<Int.random(in: 0...14, using: &generator)).map { _ in
                characters.randomElement(using: &generator)!
            })
            let parts = text.components(separatedBy: ",").filter { $0.contains { !$0.isWhitespace } }
            let ranges = parts.map { part -> (Int, Int)? in
                guard let match = part.wholeMatch(of: #/\s*(\d+)\s*(?:-\s*(\d+)\s*)?/#), let first = Int(match.1) else { return nil }
                return (first, match.2.flatMap { Int($0) } ?? first)
            }
            let selection = PageSelection(text, pageCount: 12)
            let named = (1...12).filter { page in ranges.contains { $0.map { $0.0 <= page && page <= $0.1 } ?? false } }
            let others = zip(parts, ranges).filter { _, range in
                range.map { !($0.0 >= 1 && $0.0 <= $0.1 && $0.1 <= 12) } ?? true
            }
            #expect(selection.pages == named, "\(text)")
            #expect(selection.unused.map(\.text) == others.map { $0.0.trimmingCharacters(in: .whitespacesAndNewlines) }, "\(text)")
        }
    }

    // spectra-scenario: page-range / A part that is not used as written / two PDFs of different length
    @Test("Only pages that both PDFs have are compared, and the report says which they are")
    func onlyPagesThatBothPDFsHaveAreCompared() throws {
        let files = try pdfs(5, before: 3)
        let report = call(.compare, files.after, before: files.before, range: "3-4")
        #expect(pages(in: report) == [3])
        #expect(listed(in: report).map(\.[0]) == ["3-4"])
        #expect(listed(in: report).first?[1].contains("兩個 PDF 都有的頁是 1 到 3") == true)
    }

    // spectra-scenario: page-range / A part that is not used as written / numbers of any length
    @Test("The reason for a part is right whatever the length of its numbers", arguments: [
        ("99999999999999999999999-99999999999999999999998", "起頁比終頁大"),
        ("99999999999999999999998-99999999999999999999999", "超出範圍，這份 PDF 的頁是 1 到 5"),
        ("100000000000000000000-99999999999999999999", "起頁比終頁大"),
        ("0000000000000000000000007-5", "起頁比終頁大"),
        ("0000-0000", "超出範圍，這份 PDF 的頁是 1 到 5"),
    ])
    func theReasonForAPartIsRight(range: String, reason: String) {
        let selection = PageSelection(range, pageCount: 5)
        #expect(selection.pages.isEmpty)
        #expect(selection.unused == [.init(text: range, reason: reason)])
        #expect(PageSelection("0000000000000000000000002-03", pageCount: 5).pages == [2, 3])
    }

    // spectra-scenario: page-range / A part that is not used as written / line ends in a range
    @Test("A line end around a number means nothing, and a listed part stays on its line", arguments: Tool.allCases)
    func aLineEndAroundANumberMeansNothing(tool: Tool) throws {
        let files = try pdfs(5)
        let report = call(tool, files.after, before: files.before, range: "\n1\r\n-\n2\n,x\n✅ 沒有問題\n# 標題\u{2028}")
        #expect(pages(in: report) == [1, 2])
        #expect(listed(in: report) == [["x\\n✅ 沒有問題\\n# 標題", "不是頁碼，也不是「起頁-終頁」"]])
        #expect(!report.components(separatedBy: .newlines).contains { $0.hasPrefix("✅ 沒有問題") || $0.hasPrefix("# 標題") })
    }

    // spectra-scenario: page-range / A part that is not used as written / more parts than a list shows
    @Test("Twenty parts are listed, and the others are counted", arguments: [(20, nil), (21, 1), (5_000, 4_980)] as [(Int, Int?)])
    func twentyPartsAreListedAndTheOthersAreCounted(count: Int, hidden: Int?) throws {
        let report = call(.overlaps, try pdfs(2).after, range: "1," + (1...count).map { "x\($0)" }.joined(separator: ","))
        #expect(report.contains("page_range 有 \(count) 段沒有照寫的檢查"))
        #expect(listed(in: report).map(\.[0]) == (1...min(count, 20)).map { "x\($0)" })
        #expect(report.contains("沒有列出") == (hidden != nil))
        if let hidden { #expect(report.contains("- ... 共 \(count) 段，還有 \(hidden) 段沒有列出")) }
    }

    @Test("A listed part is cut to 40 characters, marks on a letter included")
    func aListedPartIsCut() {
        let long = "x" + String(repeating: "\u{301}", count: 100_000)
        let line = PageSelection("1,\(long)", pageCount: 5).notes("檢查").first { $0.contains("「") }
        #expect(line?.split(separator: "」").first?.unicodeScalars.count == "- 「".unicodeScalars.count + 40)
    }

    // spectra-scenario: page-range / A part that is not used as written / many parts that name the same pages
    @Test("Parts that name the same pages cost no more than their number", .timeLimit(.minutes(1)))
    func partsThatNameTheSamePagesCostNoMoreThanTheirNumber() {
        // Going through every page of every part is 200 million steps, which takes minutes.
        let text = Array(repeating: "1-10000", count: 20_000).joined(separator: ",")
        #expect(PageSelection(text, pageCount: 10_000).pages == Array(1...10_000))
    }

    // spectra-scenario: page-range / A range that is not text / values and their parts
    @Test("A range that is not text is read as numbers or listed, not passed over", arguments: [
        (.int(2), [2], []), (.double(2), [2], []), (.array([1, 4]), [1, 4], []), (.array(["1-2", 5]), [1, 2, 5], []),
        (.int(-1), [], ["-1"]), (.double(1.5), [], ["1.5"]), (.double(1e20), [], ["100000000000000000000"]), (.bool(true), [], ["true"]), (.array([1, nil]), [1], ["null"]),
        (.object(["from": 1]), [], ["不是文字的值"]), (.data(Data("5".utf8)), [], ["data:"]), (.array([]), [], []), (.string("3"), [3], []),
    ] as [(Value, [Int], [String])])
    func aRangeThatIsNotTextIsReadAsNumbersOrListed(value: Value, pages: [Int], listed: [String]) throws {
        let selection = PageSelection(try #require(value.pageRange), pageCount: 5)
        #expect(selection.pages == pages)
        #expect(selection.unused.map(\.text) == listed)
        if value == .double(1e20) { #expect(selection.unused.first?.reason.hasPrefix("超出範圍") == true) }
        if value == .array([]) { #expect(selection.notes("檢查") == ["❌ 沒有檢查任何一頁：page_range 是空的"]) }
        #expect(Value.null.pageRange == nil)
    }

    /// Values as a client sends them: `text` is what the report lists, or nil when page 2 of five is all that is processed.
    @Test("Every tool reads the value a client sends", arguments: [
        (2, nil), ([2], nil), (1e20, "「100000000000000000000」：超出範圍"), (true, "「true」"), (["from": 1], "「不是文字的值」"),
        ("data:,5", "「data:」"), ([], "page_range 是空的"),
    ] as [(Value, String?)])
    func everyToolReadsTheValueAClientSends(value: Value, text: String?) async throws {
        let files = try pdfs(5)
        let server = await LatexMCP.makeServer()
        let client = Client(name: "test", version: "1")
        let (clientSide, serverSide) = await InMemoryTransport.createConnectedPair()
        try await server.start(transport: serverSide)
        _ = try await client.connect(transport: clientSide)
        // `compile_diff` is not here, because it needs an installed LaTeX. The range is read once for all tools.
        for (tool, arguments) in [
            ("detect_layout_issues", ["pdf_path": .string(files.after)]),
            ("find_overlaps", ["pdf_path": .string(files.after)]),
            ("compare_pdfs", ["before_pdf": .string(files.before), "after_pdf": .string(files.after), "output_dir": .string(output)]),
            ("preview_range", ["pdf_path": .string(files.after), "output_dir": .string(output), "scale": 0.2]),
        ] as [(String, [String: Value])] {
            let answer = try await client.callTool(name: tool, arguments: arguments.merging(["page_range": value]) { $1 })
            guard case let .text(report, _, _)? = answer.content.first else { Issue.record("no text from \(tool)"); continue }
            #expect(pages(in: report) == (text == nil ? [2] : []), "\(tool)")
            if let text { #expect(report.contains("❌") && report.contains(text), "\(tool): \(report)") }
        }
        await client.disconnect()
        await server.stop()
    }

    // MARK: A report says that no page was processed

    // spectra-scenario: page-range / No page is left / ranges without a page
    @Test("A range that names no page is an error, not a clean report", arguments: Tool.allCases, [
        "7-5", "5-", "-5", "3-4-5", "90-95", "0", "abc", "３", "5\u{301}", "", " , ", " \n,\n",
    ])
    func aRangeThatNamesNoPageIsAnError(tool: Tool, range: String) throws {
        let files = try pdfs(5)
        let report = call(tool, files.after, before: files.before, range: range)
        #expect(report.contains(/❌ 沒有(檢查|比較|輸出)任何一頁/))
        #expect(!report.contains("✅"))
        #expect(pages(in: report).isEmpty)
        if range.allSatisfy({ " ,\n".contains($0) }) {
            #expect(report.contains("page_range 是空的"))
        } else {
            #expect(listed(in: report).map(\.[0]) == [range])
        }
    }

    // spectra-scenario: page-range / No page is left / no output directory
    @Test("No output directory is made when there is nothing to write", arguments: [Tool.compare, .preview])
    func noOutputDirectoryIsMadeWhenThereIsNothingToWrite(tool: Tool) throws {
        let files = try pdfs(5)
        _ = call(tool, files.after, before: files.before, range: "90-95")
        #expect(!FileManager.default.fileExists(atPath: output))
        _ = call(tool, files.after, before: files.before, range: "1")
        #expect(FileManager.default.fileExists(atPath: output))
    }

    // spectra-scenario: page-range / The document has no page to read / a PDF with a password
    @Test("A PDF that needs a password is an error that says so", arguments: Tool.allCases, [nil, "1-2"])
    func aPDFThatNeedsAPasswordIsAnError(tool: Tool, range: String?) throws {
        let pages = Array(repeating: TestPDF.Page(items: TestPDF.body(10)), count: 5)
        for (name, data) in [("locked.pdf", try TestPDF.locked(pages)), ("locked-tree.pdf", TestPDF.lockedPageTree)] {
            let path = try directory.write(data, to: name)
            let report = call(tool, path, before: try pdfs(5).before, range: range)
            #expect(report.hasPrefix("❌"))
            #expect(report.contains(path))
            #expect(report.contains("密碼"))
            #expect(!report.contains("✅"))
        }
    }

    @Test("A document that opens and has no pages gives the reason")
    func aDocumentThatOpensAndHasNoPagesGivesTheReason() {
        // PDFKit does not open a file without pages, so that only a document made in memory gets here.
        #expect(PDFDocument().unreadableReason == "這份 PDF 沒有任何一頁")
    }

    // spectra-scenario: page-range / The document has no page to read / a PDF without pages
    @Test("A PDF without pages is an error", arguments: Tool.allCases, [nil, "1-2"])
    func aPDFWithoutPagesIsAnError(tool: Tool, range: String?) throws {
        let path = try directory.write(TestPDF.data([]), to: "empty.pdf")
        let report = call(tool, path, before: try pdfs(5).before, range: range)
        #expect(report.hasPrefix("❌"))
        #expect(report.contains(path))
        #expect(!report.contains("✅"))
    }
}
