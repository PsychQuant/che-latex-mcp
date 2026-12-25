import Foundation
import PDFKit
import Testing
@testable import che_latex_mcp

struct PageSizeTests {
    /// Every tool that uses the size of a page.
    enum Tool: CaseIterable { case metrics, blocks, info, detect, overlaps, preview, previewRange, compare }

    static let nines = String(repeating: "9", count: 40)

    let directory: TemporaryDirectory

    init() throws { directory = try TemporaryDirectory() }

    private var output: String { directory.url.appendingPathComponent("output").path }

    /// Page 1 is ordinary, and page 2 has the box. `get_document_info` reads the first page only, so there it is alone.
    private func document(_ box: String, alone: Bool = false) throws -> String {
        let odd = TestPDF.Page(items: TestPDF.body(10), mediaBox: box)
        let pages = alone ? [odd] : [TestPDF.Page(items: TestPDF.body(10)), odd]
        return try directory.write(TestPDF.data(pages), to: "main.pdf")
    }

    private func call(_ tool: Tool, _ path: String, before: String? = nil, range: String? = nil) -> String {
        switch tool {
        case .metrics: getPageMetrics(pdfPath: path, pageNumber: 2)
        case .blocks: extractBlocks(pdfPath: path, pageNumber: 2)
        case .info: getDocumentInfo(projectPath: directory.url.path, mainFile: "main")
        case .detect: detectLayoutIssues(pdfPath: path, pageRange: range)
        case .overlaps: findOverlaps(pdfPath: path, pageRange: range, threshold: 4)
        case .preview: previewPage(pdfPath: path, pageNumber: 2, outputPath: output + ".png")
        case .previewRange: previewRange(pdfPath: path, pageRange: range ?? "1-2", outputDir: output, scale: 0.2)
        case .compare:
            comparePdfs(beforePdf: before ?? path, afterPdf: path, pageRange: range, outputDir: output, saveDiffImages: true)
        }
    }

    // spectra-scenario: page-size / The size of a page cannot be used / boxes and reasons
    @Test("A page whose size cannot be used is an error with the reason", arguments: Tool.allCases, [
        ("0 0 \(nines) 842", "頁面尺寸不合理（1e+40 × 842 pt）"),
        ("0 0 595 \(nines)", "頁面尺寸不合理（595 × 1e+40 pt）"),
        ("-\(nines) -\(nines) 595 842", "頁面尺寸不合理"),
        ("0 0 595 10000001", "頁面尺寸不合理（595 × 1e+07 pt）"),
        ("20000000 0 20000595 842", "頁面尺寸不合理"),
        ("0 0 595 0", "頁面的寬或高是 0"),
    ])
    func aPageWhoseSizeCannotBeUsedIsAnError(tool: Tool, page: (box: String, reason: String)) throws {
        try directory.write("\\documentclass{article}", to: "main.tex")
        let report = call(tool, try document(page.box, alone: tool == .info))
        let line = try #require(report.components(separatedBy: "\n").first { $0.contains(page.reason) }, "\(report)")
        #expect(tool == .info || line.contains("第 2 頁"))
        #expect(tool == .info || report.contains("❌") || report.contains("⚠️ 有 1 頁沒有"))
    }

    // spectra-scenario: page-size / The size of a page cannot be used / the other pages
    @Test("The other pages are processed, and a clean report speaks of the checked pages", arguments: [
        (Tool.overlaps, "✅ 檢查過的頁面無重疊"), (.compare, "✅ 檢查過的頁面無視覺差異"),
    ])
    func theOtherPagesAreProcessed(tool: Tool, sentence: String) throws {
        let report = call(tool, try document("0 0 \(Self.nines) 842"))
        #expect(report.contains(sentence), "\(report)")
        #expect(!call(tool, try document("0 0 595 842")).contains("檢查過的頁面"))
    }

    @Test("Layout issues of the other pages are reported")
    func layoutIssuesOfTheOtherPagesAreReported() throws {
        let report = call(.detect, try document("0 0 \(Self.nines) 842"))
        #expect(report.contains("- p.1: 留白") && !report.contains("- p.2:"), "\(report)")
    }

    // spectra-scenario: page-size / The size of a page cannot be used / the other pages
    @Test("Only the pages that can be drawn are written")
    func onlyThePagesThatCanBeDrawnAreWritten() throws {
        let report = call(.previewRange, try document("0 0 \(Self.nines) 842"))
        #expect(report.contains("總計 1/1 成功"), "\(report)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output) == ["p1.png"])
    }

    // spectra-scenario: page-size / The size of a page cannot be used / no other page
    @Test("A report on no other page is an error, and makes no directory",
          arguments: [Tool.detect, .overlaps, .previewRange, .compare])
    func aReportOnNoOtherPageIsAnError(tool: Tool) throws {
        let report = call(tool, try document("0 0 \(Self.nines) 842"), range: "2")
        #expect(report.contains("❌ 沒有") && report.contains("任何一頁"), "\(report)")
        #expect(report.contains("- 第 2 頁：") && report.contains("頁面尺寸不合理"))
        #expect(!report.contains("✅"))
        #expect(!FileManager.default.fileExists(atPath: output))
    }

    // spectra-scenario: page-size / The size of a page cannot be used / one of two PDFs
    @Test("A page that is odd in one of two PDFs is not compared, and the report says in which", arguments: [true, false])
    func aPageThatIsOddInOneOfTwoPDFs(isBefore: Bool) throws {
        let odd = try document("0 0 \(Self.nines) 842")
        let good = try directory.write(
            TestPDF.data(Array(repeating: TestPDF.Page(items: TestPDF.body(10)), count: 2)), to: "good.pdf")
        let report = isBefore ? call(.compare, good, before: odd) : call(.compare, odd, before: good)
        #expect(report.contains("第 2 頁：\(isBefore ? "before" : "after") 裡，頁面尺寸不合理"), "\(report)")
    }

    // spectra-scenario: page-size / A large page is measured / long and far pages
    @Test("A large page that is not odd is measured", arguments: ["0 0 595 20000", "9000000 0 9000595 842"])
    func aLargePageIsMeasured(box: String) throws {
        let report = call(.metrics, try document(box))
        #expect(report.contains("- 頁面尺寸：595 × \(box.hasSuffix("20000") ? 20000 : 842) pt"), "\(report)")
    }

    // spectra-scenario: page-size / An image is too large or empty / scales
    @Test("An image that would be too large or has no pixel is not made", arguments: [
        (1e300, "輸出的圖太大"), (-1e300, "輸出的圖不到 1 像素"), (1e18, "輸出的圖太大"), (50, "輸出的圖太大"),
        (0, "輸出的圖不到 1 像素"), (-1, "輸出的圖不到 1 像素"), (.nan, "輸出的圖不到 1 像素"),
        (.infinity, "輸出的圖太大"),
    ])
    func anImageThatWouldBeTooLargeIsNotMade(scale: Double, reason: String) throws {
        let report = previewRange(
            pdfPath: try document("0 0 595 842"), pageRange: "1", outputDir: output, scale: CGFloat(scale))
        #expect(report.contains("❌ 沒有輸出任何一頁") && report.contains("第 1 頁：\(reason)"), "\(report)")
    }

    // spectra-scenario: page-size / A page has a crop box / the same page with and without one
    @Test("Sizes and ratios are those of the whole sheet, not of the crop box")
    func sizesAndRatiosAreThoseOfTheWholeSheet() throws {
        let page = TestPDF.Page(items: TestPDF.body(10))
        var cropped = page
        cropped.cropBox = "0 300 595 842"
        let path = try directory.write(TestPDF.data([page, page]), to: "whole.pdf")
        let other = try directory.write(TestPDF.data([page, cropped]), to: "cropped.pdf")
        #expect(call(.metrics, path) == call(.metrics, other))
        #expect(call(.metrics, path).contains("- 頁面尺寸：595 × 842 pt"))
        #expect(call(.detect, path) == call(.detect, other))
    }
}
