import Foundation
import PDFKit
import Testing

/// A directory of its own for one test, removed when the test ends.
final class TemporaryDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("che-latex-mcp-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func write(_ text: String, to name: String) throws -> String {
        try write(Data(text.utf8), to: name)
    }

    @discardableResult
    func write(_ data: Data, to name: String) throws -> String {
        let file = url.appendingPathComponent(name)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file)
        return file.path
    }
}

/// Writes small PDFs by hand, so that the tests do not depend on TeX or on the fonts of the machine.
struct TestPDF {
    enum Font: String, CaseIterable {
        case regular = "Helvetica"
        case bold = "Helvetica-Bold"
        /// On every Mac, and never the font PDFKit puts in the place of another one.
        case times = "Times-Roman"
        /// Not embedded and on no machine: PDFKit substitutes it, and its weight is lost.
        case missing = "NoSuchTestFont-Bold"
        /// The default fonts of beamer. Not embedded here, and PDFKit substitutes them too.
        case slide = "CMSS10", slideBold = "CMSSBX10"
        /// Bold. Some of its characters are read as marks and Chinese characters, see `markMap`.
        case marks = "Courier-Bold"
    }

    enum Item {
        case text(String, y: Double, size: Double = 11, font: Font = .regular, x: Double = 72)
        case box(x: Double, y: Double, width: Double, height: Double)
        /// Operators as they are written in the file. `/F0` is the regular font.
        case raw(String)
    }

    struct Page {
        var items: [Item]
        var rotation = 0
        /// The width and the height, when they are not those of A4 paper.
        var side: Double?
        /// The `MediaBox` as it is written in the file, in the place of `side`.
        var mediaBox: String?
        var cropBox: String?
    }

    /// A full line of body text. Its first word is replaced by another one on each page, because a line that is the
    /// same on two pages is a running header.
    static let bodyLine = "This line of made up body text runs from the left margin to the right margin of the page"

    /// Body lines from y = 700 downwards.
    static func body(_ count: Int, from top: Double = 700) -> [Item] {
        (0..<count).map { .text(bodyLine, y: top - Double($0) * 14) }
    }

    static func data(_ pages: [Page]) -> Data {
        let fonts = Font.allCases
        let firstPage = 3 + fonts.count
        var objects = ["<< /Type /Catalog /Pages 2 0 R >>"]
        let kids = pages.indices.map { "\(firstPage + $0 * 2) 0 R" }.joined(separator: " ")
        objects.append("<< /Type /Pages /Kids [\(kids)] /Count \(pages.count) >>")
        for font in fonts {
            // A font outside the standard 14 needs widths and a descriptor, or PDFKit gives no text for it.
            let metrics = ![Font.missing, .slide, .slideBold].contains(font) ? "" : """
                /FirstChar 32 /LastChar 126 /Widths [\(Array(repeating: "500", count: 95).joined(separator: " "))] \
                /FontDescriptor << /Type /FontDescriptor /FontName /\(font.rawValue) /Flags 32 /ItalicAngle 0 \
                /FontBBox [0 -200 1000 800] /Ascent 800 /Descent -200 /CapHeight 700 /StemV 80 >>
                """
            let toUnicode = font == .marks ? "/ToUnicode \(firstPage + pages.count * 2) 0 R" : ""
            objects.append("""
                << /Type /Font /Subtype /Type1 /BaseFont /\(font.rawValue) /Encoding /WinAnsiEncoding \(metrics) \
                \(toUnicode) >>
                """)
        }
        for (index, page) in pages.enumerated() {
            let content = page.items.map { stream($0, page: index) }.joined(separator: "\n")
            // Only the fonts the page uses, as TeX engines write them.
            let used = fonts.enumerated().filter { content.contains("/F\($0.offset) ") }
                .map { "/F\($0.offset) \(3 + $0.offset) 0 R" }.joined(separator: " ")
            let size = page.side.map { String(format: "%.0f %.0f", $0, $0) } ?? "595 842"
            let boxes = "/MediaBox [\(page.mediaBox ?? "0 0 \(size)")]" + (page.cropBox.map { " /CropBox [\($0)]" } ?? "")
            objects.append("""
                << /Type /Page /Parent 2 0 R \(boxes) /Rotate \(page.rotation) \
                /Resources << /Font << \(used) >> >> /Contents \(firstPage + index * 2 + 1) 0 R >>
                """)
            objects.append("<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream")
        }
        objects.append("<< /Length \(markMap.utf8.count) >>\nstream\n\(markMap)\nendstream")

        var pdf = "%PDF-1.4\n"
        var offsets: [Int] = []
        for (index, object) in objects.enumerated() {
            offsets.append(pdf.utf8.count)
            pdf += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let xref = pdf.utf8.count
        pdf += "xref\n0 \(objects.count + 1)\n0000000000 65535 f \n"
        pdf += offsets.map { String(format: "%010d 00000 n \n", $0) }.joined()
        pdf += "trailer\n<< /Size \(objects.count + 1) /Root 1 0 R >>\nstartxref\n\(xref)\n%%EOF\n"
        return Data(pdf.utf8)
    }

    /// The pages in a PDF that needs a password to open. PDFKit still says how many there are.
    static func locked(_ pages: [Page]) throws -> Data {
        let document = try #require(PDFDocument(data: data(pages)))
        return try #require(document.dataRepresentation(options: [
            PDFDocumentWriteOption.userPasswordOption: "reader", PDFDocumentWriteOption.ownerPasswordOption: "owner",
        ]))
    }

    /// One empty page in a PDF that needs a password to open, with the page tree in an encrypted object stream, as
    /// `qpdf --object-streams=generate --encrypt` writes it. PDFKit says that it has no pages.
    static let lockedPageTree = Data(base64Encoded: """
        JVBERi0xLjYKJb/3ov4KMSAwIG9iago8PCAvUGFnZXMgMyAwIFIgL1R5cGUgL0NhdGFsb2cgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUg
        L09ialN0bSAvTGVuZ3RoIDExMiAvRmlsdGVyIC9GbGF0ZURlY29kZSAvTiAyIC9GaXJzdCA5ID4+CnN0cmVhbQpedBm6ajMvgqp9fWhtKdRY
        2CicECVfaBdm35mBNdAGULSp8vJZaKxQ0iBPfLxvnLBC91mZuvWhvatQtlRrn4a6CQc+yKUK2yH/YlZO1SopetWATnIQTWOS6kQr9YIC41B8
        tDYTwWJLso/GO5h+TOdRZW5kc3RyZWFtCmVuZG9iago1IDAgb2JqCjw8IC9DRiA8PCAvU3RkQ0YgPDwgL0F1dGhFdmVudCAvRG9jT3BlbiAv
        Q0ZNIC9BRVNWMiAvTGVuZ3RoIDE2ID4+ID4+IC9GaWx0ZXIgL1N0YW5kYXJkIC9MZW5ndGggMTI4IC9PIDwwY2I1ODc0OWM1MzQ2NTY5ZTc2
        NTkwNmNhZjY0ZTQ0MjlhNGMyMGQ2ZTk5NmZkZWY5NjNlOWI1MDgwZjllMDgzPiAvT0UgPD4gL1AgLTQgL1IgNCAvU3RtRiAvU3RkQ0YgL1N0
        ckYgL1N0ZENGIC9VIDxlODMzMjUzNDBhYjNlZmJmZTdlNzI3MGI0ZmRkNzMwMzAwMjE0NDY5OTBiOWU0MTE0MDcxYTRkOTEwNDk4NGMxPiAv
        VUUgPD4gL1YgNCA+PgplbmRvYmoKNiAwIG9iago8PCAvVHlwZSAvWFJlZiAvTGVuZ3RoIDM3IC9GaWx0ZXIgL0ZsYXRlRGVjb2RlIC9EZWNv
        ZGVQYXJtcyA8PCAvQ29sdW1ucyA0IC9QcmVkaWN0b3IgMTIgPj4gL1cgWyAxIDIgMSBdIC9Sb290IDEgMCBSIC9TaXplIDcgL0lEIFs8ZDY5
        OTg5Y2JiYWJmZDBlMTIxNmRhMzg3MGM5ODBlNzE+PGQ2OTk4OWNiYmFiZmQwZTEyMTZkYTM4NzBjOTgwZTcxPl0gL0VuY3J5cHQgNSAwIFIg
        Pj4Kc3RyZWFtCnicY2IAAiZGBn4GJgYGQxDrEIjFwMj0n1HwPxMDoyUDACQIA14KZW5kc3RyZWFtCmVuZG9iagpzdGFydHhyZWYKNTg4CiUl
        RU9GCg==
        """, options: .ignoreUnknownCharacters)!

    /// `>#^` are read as `▶■△`, and `abcdefgh` as `研究目的外心項目`.
    private static let markMap = """
        /CIDInit /ProcSet findresource begin 12 dict begin begincmap
        /CMapName /Marks def /CMapType 2 def
        1 begincodespacerange <00> <FF> endcodespacerange
        11 beginbfchar
        <3E> <25B6> <23> <25A0> <5E> <25B3>
        <61> <7814> <62> <7A76> <63> <76EE> <64> <7684> <65> <5916> <66> <5FC3> <67> <9805> <68> <76EE>
        endbfchar
        endcmap CMapName currentdict /CMap defineresource pop end end
        """

    private static func stream(_ item: Item, page: Int) -> String {
        switch item {
        case let .text(text, y, size, font, x):
            let index = Font.allCases.firstIndex(of: font)!
            let word = "Page" + String(repeating: "x", count: page + 1)
            let text = text == bodyLine ? text.replacing("This", with: word, maxReplacements: 1) : text
            return "BT /F\(index) \(size) Tf \(x) \(y) Td (\(text.replacing("•", with: "\\225"))) Tj ET"
        case let .box(x, y, width, height):
            return "\(x) \(y) \(width) \(height) re f"
        case let .raw(operators):
            return operators
        }
    }
}

/// SplitMix64, so that a random test has the same cases in every run.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension String {
    /// The lines under the `## ` heading that contains `title`, or nil when the report has no such section.
    func section(_ title: String) -> [String]? {
        let lines = components(separatedBy: "\n")
        guard let start = lines.firstIndex(where: { $0.hasPrefix("## ") && $0.contains(title) }) else { return nil }
        return Array(lines[(start + 1)...].prefix { !$0.hasPrefix("## ") }).filter { !$0.isEmpty }
    }
}
