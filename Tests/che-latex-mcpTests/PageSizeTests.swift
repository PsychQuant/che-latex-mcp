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
        ("0 0 595 10000001", "頁面尺寸不合理（595 × 10000001 pt）"),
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
        (.detect, "✅ 檢查過的頁面沒有發現明顯排版 issue"),
    ])
    func theOtherPagesAreProcessed(tool: Tool, sentence: String) throws {
        let full = TestPDF.Page(items: TestPDF.body(56, from: 805))
        var odd = full
        odd.mediaBox = "0 0 \(Self.nines) 842"
        let report = call(tool, try directory.write(TestPDF.data([full, odd]), to: "main.pdf"))
        #expect(report.contains(sentence), "\(report)")
        #expect(report.contains("- 第 2 頁："))
        #expect(!call(tool, try directory.write(TestPDF.data([full, full]), to: "main.pdf")).contains("檢查過的頁面"))
    }

    // spectra-scenario: page-size / The size of a page cannot be used / the other pages
    @Test("Findings on the other pages are reported", arguments: [Tool.detect, .overlaps, .compare])
    func findingsOnTheOtherPagesAreReported(tool: Tool) throws {
        let page = TestPDF.Page(items: TestPDF.body(10) + [.text("Another line over it", y: 695)])
        var odd = page
        odd.mediaBox = "0 0 \(Self.nines) 842"
        let path = try directory.write(TestPDF.data([page, odd]), to: "main.pdf")
        let plain = TestPDF.Page(items: TestPDF.body(10))
        let before = try directory.write(TestPDF.data([plain, plain]), to: "before.pdf")
        let report = call(tool, path, before: before)
        let named = report.components(separatedBy: "\n").filter { $0.contains(/^(?:- |## )p\.\d/) }
        #expect(!named.isEmpty && named.allSatisfy { $0.contains("p.1") }, "\(report)")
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
        #expect(report.contains("✅ 檢查過的頁面無視覺差異"))
        let both = call(.compare, odd, before: odd)
        #expect(both.contains("before 裡，頁面尺寸不合理") && both.contains("after 裡，頁面尺寸不合理"), "\(both)")
    }

    // spectra-scenario: page-size / Two pages have different sizes / a longer page
    @Test("Pages of different sizes are listed as different, not as unchanged")
    func pagesOfDifferentSizesAreListed() throws {
        let long = try directory.write(TestPDF.data([
            TestPDF.Page(items: TestPDF.body(10)), TestPDF.Page(items: TestPDF.body(10), mediaBox: "0 0 595 900"),
        ]), to: "long.pdf")
        let report = call(.compare, long, before: try document("0 0 595 842"))
        #expect(report.contains("## 有差異頁面（1 頁）") && report.contains("- p.2: 頁面尺寸不同（595 × 842 → 595 × 900 pt）"), "\(report)")
        #expect(!report.contains("✅"))
    }

    // spectra-scenario: page-size / Text is far larger than the page / a glyph of 1.8e19 points
    @Test("Text far larger than its page does not end the program")
    func textFarLargerThanItsPageDoesNotEndTheProgram() throws {
        let glyph = "q 1 0 0 1 306 396 cm BT /F0 18014398509481984000 Tf -7502996979199246336 -4864239441281024000 Td (M) Tj ET Q"
        let page = TestPDF.Page(items: TestPDF.body(5) + [.raw(glyph)])
        let path = try directory.write(TestPDF.data([page, page]), to: "main.pdf")
        #expect(call(.blocks, path).contains("| 18014398509481984000 |"))
        #expect(call(.metrics, path).contains("- 頁面尺寸：595 × 842 pt"))
        for tool in [Tool.detect, .overlaps] { #expect(call(tool, path).hasPrefix("# ")) }
    }

    // spectra-scenario: page-size / An image is too large or empty / a fragment larger than an image can be
    @Test("The report on a compiled fragment says why there is no image")
    func theReportOnACompiledFragmentSaysWhyThereIsNoImage() throws {
        // Stands for a TeX engine: it hands over a PDF that is already there.
        let engine = try directory.write("#!/bin/sh\ncp ../made.pdf chunk.pdf\n", to: "engine")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: engine)
        func report(_ side: Double) throws -> String {
            try directory.write(TestPDF.data([TestPDF.Page(items: [], side: side)]), to: "made.pdf")
            return compileChunk(texFragment: "x", preamblePath: nil, outputDir: output, engine: engine)
        }
        let large = try report(10_000)
        #expect(large.contains("沒有輸出 PNG：輸出的圖太大（30000 × 30000 像素）") && large.contains("chunk.pdf"), "\(large)")
        #expect(!FileManager.default.fileExists(atPath: output + "/chunk.png"))
        #expect(try report(100).contains("- PNG: "))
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
        (0.001, "輸出的圖不到 1 像素"),
        (0, "輸出的圖不到 1 像素"), (-1, "輸出的圖不到 1 像素"), (.nan, "輸出的圖不到 1 像素"),
        (.infinity, "輸出的圖太大"),
    ])
    func anImageThatWouldBeTooLargeIsNotMade(scale: Double, reason: String) throws {
        let report = previewRange(
            pdfPath: try document("0 0 595 842"), pageRange: "1", outputDir: output, scale: CGFloat(scale))
        #expect(report.contains("❌ 沒有輸出任何一頁") && report.contains("第 1 頁：\(reason)"), "\(report)")
    }

    // spectra-scenario: page-size / A page has a crop box / a line outside the crop box
    @Test("Sizes and ratios are those of the whole sheet, and text outside the crop box is not read")
    func sizesAndRatiosAreThoseOfTheWholeSheet() throws {
        let visible = TestPDF.Page(items: TestPDF.body(10))
        var cropped = TestPDF.Page(items: TestPDF.body(10) + [.text("Below the crop box", y: 150)])
        cropped.cropBox = "0 300 595 842"
        let path = try directory.write(TestPDF.data([visible, visible]), to: "whole.pdf")
        let other = try directory.write(TestPDF.data([visible, cropped]), to: "cropped.pdf")
        for tool in [Tool.metrics, .blocks, .detect] { #expect(call(tool, path) == call(tool, other)) }
        #expect(call(.metrics, path).contains("- 頁面尺寸：595 × 842 pt"))
        cropped.cropBox = nil
        let whole = try directory.write(TestPDF.data([visible, cropped]), to: "uncropped.pdf")
        #expect(call(.blocks, whole).contains("Below the crop box"))
    }

    // spectra-scenario: page-size / A page has a crop box / a heading above a line outside the crop box
    @Test("What is drawn outside the crop box does not stand below a heading", arguments: [
        TestPDF.Item.text("Below the crop box", y: 150), .box(x: 72, y: 100, width: 300, height: 150),
    ])
    func whatIsDrawnOutsideTheCropBoxDoesNotStandBelowAHeading(hidden: TestPDF.Item) throws {
        let heading = TestPDF.body(10) + [.text("Made up heading", y: 400, size: 16, font: .bold)]
        let plain = TestPDF.Page(items: heading)
        var cropped = TestPDF.Page(items: heading + [hidden])
        cropped.cropBox = "0 300 595 842"
        let next = TestPDF.Page(items: TestPDF.body(10))
        let expected = call(.detect, try directory.write(TestPDF.data([plain, next]), to: "plain.pdf"))
        #expect(expected.contains("「Made up heading」") && expected.contains("widow heading（"))
        #expect(call(.detect, try directory.write(TestPDF.data([cropped, next]), to: "cropped.pdf")) == expected)
    }

    // spectra-scenario: page-size / A page has a crop box / a crop box that shows nothing of the page
    @Test("A crop box larger than the page changes nothing, and one that shows nothing leaves no text", arguments: [
        ("-50 -50 700 900", "- p.1: 「Made up heading」"), ("0.4 0.4 594.6 841.6", "- p.1: 「Made up heading」"),
        ("1000 1000 1200 1200", "- p.1: 這一頁沒有可讀的文字"), ("100 100 100 100", "- p.1: 這一頁沒有可讀的文字"),
        ("595 0 1000 842", "- p.1: 這一頁沒有可讀的文字"),
    ])
    func anOddCropBoxDoesNotEndTheServer(cropBox: String, line: String) throws {
        var page = TestPDF.Page(items: TestPDF.body(10) + [.text("Made up heading", y: 400, size: 16, font: .bold)])
        page.cropBox = cropBox
        let path = try directory.write(TestPDF.data([page, .init(items: TestPDF.body(10))]), to: "odd.pdf")
        let report = call(.detect, path)
        #expect(report.contains(line), "\(report)")
        #expect(call(.metrics, path).contains("- 頁面尺寸：595 × 842 pt"))
    }
}
