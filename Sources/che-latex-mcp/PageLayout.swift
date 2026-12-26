import AppKit
import Foundation
import PDFKit

/// One line of a page: everything PDFKit gives at the same height.
struct PageRow {
    /// `mixed`: some of it is bold, as in a bold heading that holds a formula.
    enum Weight { case regular, bold, mixed, unknown }

    let text: String
    let bounds: CGRect
    /// The font size of most of its characters.
    let size: Double
    let weight: Weight
}

/// Reads the rows of a page with their font size and weight.
enum PageRowReader {
    /// The rows from the top of the page to the bottom.
    static func rows(of page: PDFPage) -> [PageRow] {
        guard let text = page.attributedString,
              let selection = page.selection(for: page.bounds(for: .mediaBox)) else { return [] }
        let fonts = PageFonts(page: page, text: text)
        let pieces = selection.selectionsByLine().compactMap { line -> Piece? in
            let string = (line.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !string.isEmpty else { return nil }
            let ranges = (0..<line.numberOfTextRanges(on: page)).map { line.range(at: $0, on: page) }
            return Piece(text: string, bounds: line.bounds(for: page), characters: ranges.flatMap {
                fonts.characters(in: $0)
            })
        }
        return grouped(pieces).map(row).sorted { $0.bounds.midY > $1.bounds.midY }
    }

    private struct Piece {
        let text: String
        let bounds: CGRect
        let characters: [StyledCharacter]
    }

    fileprivate struct StyledCharacter {
        let isLetter: Bool
        let size: Double
        let weight: PageRow.Weight
    }

    /// Pieces at the same height belong to one row: a section number and its title, or the parts of a formula.
    private static func grouped(_ pieces: [Piece]) -> [[Piece]] {
        pieces.reduce([[Piece]]()) { rows, piece in
            let joins = rows.map { row in row.contains { shareHeight($0.bounds, piece.bounds) } }
            let joined = zip(rows, joins).filter(\.1).flatMap(\.0)
            return zip(rows, joins).filter { !$0.1 }.map(\.0) + [joined + [piece]]
        }
    }

    private static func shareHeight(_ a: CGRect, _ b: CGRect) -> Bool {
        let overlap = min(a.maxY, b.maxY) - max(a.minY, b.minY)
        return overlap > 0.6 * min(a.height, b.height)
    }

    private static func row(_ pieces: [Piece]) -> PageRow {
        let pieces = pieces.sorted { $0.bounds.minX < $1.bounds.minX }
        let characters = pieces.flatMap(\.characters)
        let letters = characters.filter(\.isLetter)
        return PageRow(
            text: pieces.map(\.text).joined(separator: " "),
            bounds: pieces.dropFirst().reduce(pieces[0].bounds) { $0.union($1.bounds) },
            size: mostCommon(characters.map(\.size)) ?? 0,
            weight: weight(ofLetters: letters.isEmpty ? characters : letters, in: characters))
    }

    /// A row is bold when no letter in it is known to be regular and at least half of them are known to be bold.
    /// It is regular only when nothing in it is bold and the weight of every letter is known.
    private static func weight(ofLetters letters: [StyledCharacter], in row: [StyledCharacter]) -> PageRow.Weight {
        let bold = letters.count { $0.weight == .bold }
        let unknown = letters.count { $0.weight == .unknown }
        if bold > 0, bold + unknown == letters.count, bold >= unknown { return .bold }
        if unknown > 0 { return .unknown }
        return row.contains { $0.weight == .bold } ? .mixed : .regular
    }

    static func mostCommon(_ values: [Double]) -> Double? {
        Dictionary(values.map { ($0, 1) }, uniquingKeysWith: +)
            .max { ($0.value, $0.key) < ($1.value, $1.key) }?.key
    }
}

/// The fonts of one page. PDFKit replaces a font it cannot find by another one: the size is kept, the weight is lost.
private struct PageFonts {
    private let text: NSAttributedString
    private let string: NSString
    /// The fonts the PDF names on this page, without the subset prefix (`ABCDEF+`).
    private let named: Set<String>
    /// Whether the page uses a bold font that PDFKit replaced, so that a replaced character may be bold.
    private let hasLostBold: Bool

    init(page: PDFPage, text: NSAttributedString) {
        self.text = text
        string = text.string as NSString
        named = Self.baseFonts(of: page.pageRef)
        var found: Set<String> = []
        text.enumerateAttribute(.font, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if let font = value as? NSFont { found.insert(font.fontName) }
        }
        hasLostBold = named.subtracting(found).contains(where: Self.isBoldName)
    }

    func characters(in range: NSRange) -> [PageRowReader.StyledCharacter] {
        var result: [PageRowReader.StyledCharacter] = []
        text.enumerateAttribute(.font, in: range) { value, run, _ in
            guard let font = value as? NSFont else { return }
            let size = (Double(font.pointSize) * 10).rounded() / 10
            let weight = weight(of: font)
            for character in string.substring(with: run) where !character.isWhitespace {
                result.append(.init(isLetter: character.isLetter, size: size, weight: weight))
            }
        }
        return result
    }

    private func weight(of font: NSFont) -> PageRow.Weight {
        if font.fontDescriptor.symbolicTraits.contains(.bold) || Self.isBoldName(font.fontName) { return .bold }
        // Helvetica is the replacement PDFKit uses, so it can stand for the lost font even when the page also names it.
        let mayBeReplacement = font.fontName == "Helvetica" || !named.contains(font.fontName)
        return hasLostBold && mayBeReplacement ? .unknown : .regular
    }

    /// Names such as `LMRoman10-Bold`, `NotoSerifCJKtc-Black`, `CMBX12` and `SFBX1000`.
    private static func isBoldName(_ name: String) -> Bool {
        let name = name.lowercased()
        return ["bold", "black", "heavy", "demi", "cmbx", "cmssbx", "sfbx", "ecbx"].contains { name.contains($0) }
    }

    private static func baseFonts(of page: CGPDFPage?) -> Set<String> {
        // Resources can be inherited from a parent node of the page tree.
        var node = page?.dictionary
        var fonts: CGPDFDictionaryRef?
        while let current = node, fonts == nil {
            var resources: CGPDFDictionaryRef?
            if CGPDFDictionaryGetDictionary(current, "Resources", &resources), let resources {
                CGPDFDictionaryGetDictionary(resources, "Font", &fonts)
                break
            }
            var parent: CGPDFDictionaryRef?
            node = CGPDFDictionaryGetDictionary(current, "Parent", &parent) ? parent : nil
        }
        guard let fonts else { return [] }
        var names: Set<String> = []
        CGPDFDictionaryApplyBlock(fonts, { _, object, _ in
            var font: CGPDFDictionaryRef?
            var name: UnsafePointer<CChar>?
            if CGPDFObjectGetValue(object, .dictionary, &font), let font,
               CGPDFDictionaryGetName(font, "BaseFont", &name), let name {
                let full = String(cString: name)
                names.insert(full.firstMatch(of: /^[A-Z]{6}\+(.+)$/).map { String($0.1) } ?? full)
            }
            return true
        }, nil)
        return names
    }
}

/// What the body text of a document looks like.
private struct BodyText {
    let size: Double
    let isBold: Bool
    /// The width of a full line.
    let lineWidth: Double
    /// Every size in which three or more lines follow each other. A document with long listings in small type
    /// has text in two sizes, and a line in the larger one is not a heading for that reason.
    private let textSizes: Set<Double>

    init(pages: [[PageRow]]) {
        let rows = pages.flatMap { $0 }
        textSizes = Set(pages.flatMap { rows in
            rows.indices.dropFirst(2).filter { rows[$0].size == rows[$0 - 1].size && rows[$0].size == rows[$0 - 2].size }
                .map { rows[$0].size }
        })
        size = PageRowReader.mostCommon(rows.flatMap { Array(repeating: $0.size, count: $0.text.count) }) ?? 0
        let lines = rows.filter { [size] in $0.size == size }
        isBold = lines.count { $0.weight == .bold } * 2 > lines.count
        // Most lines are full; a few, such as tables, can be wider.
        let widths = lines.map { Double($0.bounds.width) }.sorted()
        lineWidth = widths.isEmpty ? 0 : widths[widths.count * 9 / 10]
    }

    /// Whether `row` is larger than the body text, in a size in which the document also has text.
    func isLargerText(_ row: PageRow) -> Bool {
        row.size >= 1.07 * size && row.weight != .bold && textSizes.contains(row.size)
    }
}

/// Finds headings that are the last thing on a page, short first lines, and the part of a page below its text.
final class PageLayout {
    enum Bottom: Equatable {
        case fine
        case widowHeading(String)
        case undecided(text: String?, reason: String)
    }

    private let document: PDFDocument
    private var rowsByPage: [Int: [PageRow]] = [:]
    private typealias Steps = (gain: Bool, lose: Bool)
    private var otherPagesByPage: [Int: [Int]] = [:]
    private var stepsByPage: [Int: Steps] = [:]
    private lazy var body = BodyText(pages: samplePages.map(allRows(ofPage:)))

    init(document: PDFDocument) {
        self.document = document
    }

    /// The pages that show what body text looks like: up to 24, spread evenly. They do not depend on the pages that
    /// are checked, so a page gets the same answer in any page range.
    private var samplePages: [Int] {
        let count = min(24, document.pageCount)
        return (0..<count).map { $0 * document.pageCount / count }
    }

    private func allRows(ofPage index: Int) -> [PageRow] {
        if let rows = rowsByPage[index] { return rows }
        let rows = document.page(at: index).map(PageRowReader.rows) ?? []
        rowsByPage[index] = rows
        return rows
    }

    /// The first line under the running header, when it has at most `limit` characters.
    func shortFirstLine(page number: Int, limit: Int = 8) -> String? {
        content(ofPage: number - 1).rows.first.map(\.text).flatMap { $0.count <= limit ? $0 : nil }
    }

    /// Whether the last line above the running footer is a heading. A heading with a caption, a table or any other line
    /// below it is not the last line, and the answer does not speak of it.
    func bottom(page number: Int) -> Bottom {
        let index = number - 1
        guard let page = document.page(at: index) else { return .fine }
        guard page.rotation % 360 == 0 else { return .undecided(text: nil, reason: "頁面旋轉過") }
        let (rows, footer, footerTop) = content(ofPage: index)
        guard !rows.isEmpty else {
            // Only running lines, or nothing: look between them.
            let bounds = page.bounds(for: .mediaBox)
            let lines = allRows(ofPage: index).map(\.bounds)
            let low = lines.filter { $0.midY < bounds.midY }.map(\.maxY).max().map { $0 + 3 } ?? bounds.minY
            let high = lines.filter { $0.midY >= bounds.midY }.map(\.minY).min().map { $0 - 3 } ?? bounds.maxY
            return PageInk.hasInk(page, from: low, to: high)
                ? .undecided(text: nil, reason: "這一頁沒有可讀的文字") : .fine
        }
        if let line = footer.dropLast().first(where: isProminent) {
            return .undecided(text: line.text, reason: "前後幾頁在同一個高度有同樣的一行，可能是標題，也可能是頁尾")
        }

        // Small type at the bottom is a note or a caption, unless it fills a good part of the page.
        let small = rows.reversed().prefix { $0.size < 0.93 * body.size }
        let smallHeight = (small.last?.bounds.maxY ?? 0) - (small.first?.bounds.minY ?? 0)
        let isText = smallHeight > page.bounds(for: .mediaBox).height / 3
        let above = isText ? rows : Array(rows.dropLast(small.count))
        guard let last = above.last else { return .fine }
        guard isProminent(last) else {
            guard !isFullLine(last), Self.canBeHeading(last.text), last.size >= 0.93 * body.size
            else { return .fine }
            let isItem = Self.startsWithBullet(last.text)
            if last.weight == .unknown, !isItem {
                return .undecided(text: last.text, reason: "字型不在這台機器上，看不出粗細")
            }
            if last.weight == .mixed, !body.isBold, !isItem {
                return .undecided(text: last.text, reason: "只有一部分是粗體，可能是含數學式的標題")
            }
            return body.isLargerText(last)
                ? .undecided(text: last.text, reason: "字級比大部分的文字大，但別處的內文也用這個字級") : .fine
        }

        guard above.contains(where: {
            (!isProminent($0) || Self.startsWithListMark($0.text)) && $0.size >= 0.93 * body.size
        }) else {
            return .undecided(text: last.text, reason: "這一頁沒有內文可以比較")
        }
        if last.bounds.width > 0.95 * body.lineWidth {
            return .undecided(text: last.text, reason: "這一行排滿整行，可能是大字或粗體段落的一部分")
        }
        if !small.isEmpty {
            return .undecided(text: last.text, reason: "下面只有小字，可能是註腳，也可能是圖表說明")
        }
        if PageInk.hasInk(page, from: footerTop, to: last.bounds.minY - 3) {
            return .undecided(text: last.text, reason: "下面還有圖形或底色")
        }
        if Self.startsWithListMark(last.text) {
            return .undecided(text: last.text, reason: "開頭是項目記號，可能是清單項目，也可能是標題")
        }
        return .widowHeading(last.text)
    }

    // MARK: The part below the text

    /// How far the last line above the running footer stands from the lower edge of the page, from 0 to 1.
    /// Nil for a rotated page: its text does not end at that edge.
    func emptyBottom(page number: Int) -> Double? {
        guard let page = document.page(at: number - 1), page.rotation % 360 == 0 else { return nil }
        let bounds = page.bounds(for: .mediaBox)
        let end = belowText(ofPage: number - 1, bounds: bounds).high ?? bounds.maxY
        return min(1, max(0, Double((end - bounds.minY) / bounds.height)))
    }

    /// Whether something other than a thin horizontal rule is drawn between the last line and the running footer.
    func hasDrawingBelowText(page number: Int) -> Bool {
        guard let page = document.page(at: number - 1) else { return false }
        let bounds = page.bounds(for: .mediaBox)
        let (low, high) = belowText(ofPage: number - 1, bounds: bounds)
        return PageInk.hasInk(page, from: low ?? bounds.minY, to: high.map { $0 - 3 } ?? bounds.maxY)
    }

    /// How many lines a page has. Pieces of text at the same height are one line.
    func lineCount(page number: Int) -> Int { allRows(ofPage: number - 1).count }

    /// The top of the running footer, and the lower edge of the last line above it.
    /// Only the lowest fifth of the page can hold the footer: a line that stands higher is text, although nearby pages
    /// have it. Page numbers of the usual classes and paper sizes stand in that part, but not on every page size.
    private func belowText(ofPage index: Int, bounds: CGRect) -> (low: CGFloat?, high: CGFloat?) {
        let rows = Array(allRows(ofPage: index).reversed())
        let lowest = rows.prefix { $0.bounds.midY < bounds.minY + bounds.height / 5 }
        let footer = runningCount(Array(lowest), page: index, nearby: otherPages)
        return (rows.prefix(footer).map(\.bounds.maxY).max().map { $0 + 1 },
                rows.dropFirst(footer).map(\.bounds.minY).min())
    }

    /// The two nearest pages on each side that show another page. Pages in a row that have more and more lines, or fewer
    /// and fewer, show the same page, as slides do that show one more item at a time: what they repeat need not be a
    /// footer.
    private func otherPages(near index: Int) -> [Int] {
        if let pages = otherPagesByPage[index] { return pages }
        let pages = [-1, 1].flatMap { direction -> [Int] in
            var found: [Int] = [], steps: Steps = (gain: true, lose: true)
            for other in stride(from: index + direction, through: index + 40 * direction, by: direction)
            where (0..<document.pageCount).contains(other) && found.count < 2 {
                let next = self.steps(after: min(other, other - direction))
                steps = (gain: steps.gain && next.gain, lose: steps.lose && next.lose)
                if !steps.gain && !steps.lose { found.append(other) }
            }
            return found
        }
        otherPagesByPage[index] = pages
        return pages
    }

    /// Whether the page after `index` has every line of it, or the other way round, and at most twice as many lines.
    private func steps(after index: Int) -> Steps {
        if let steps = stepsByPage[index] { return steps }
        let (page, next) = (allRows(ofPage: index), allRows(ofPage: index + 1))
        let steps: Steps = (gain: Self.isPart(page, of: next, pagesApart: 1), lose: Self.isPart(next, of: page, pagesApart: -1))
        stepsByPage[index] = steps
        return steps
    }

    private static func isPart(_ rows: [PageRow], of others: [PageRow], pagesApart: Int) -> Bool {
        (rows.count...2 * rows.count).contains(others.count) && rows.allSatisfy { row in
            others.contains { isSame(row, $0, pagesApart: pagesApart) }
        }
    }

    // MARK: Headings

    /// Larger than the body text, or bold in a document whose body text is not.
    private func isProminent(_ row: PageRow) -> Bool {
        guard Self.canBeHeading(row.text), !body.isLargerText(row) else { return false }
        return row.size >= 1.07 * body.size || (row.weight == .bold && !body.isBold && row.size >= 0.93 * body.size)
    }

    /// Neither the end of a sentence nor the caption of a figure or a table.
    static func canBeHeading(_ text: String) -> Bool {
        !endsSentence(text) && !text.starts(with: /(圖|表|Figure|Fig\.|Table)\s*\d/)
    }

    /// The marks that can stand before a list item: blocks of Unicode, and single marks of blocks that hold more.
    static let listMarks: [ClosedRange<Unicode.Scalar>] = [
        "\u{2190}"..."\u{21FF}", // Arrows
        "\u{25A0}"..."\u{25FF}", // Geometric Shapes
        "\u{2600}"..."\u{26FF}", // Miscellaneous Symbols
        "\u{2700}"..."\u{2775}", "\u{2794}"..."\u{27BF}", // Dingbats, without the circled numbers
        "\u{27F0}"..."\u{27FF}", // Supplemental Arrows-A
        "\u{2900}"..."\u{297F}", // Supplemental Arrows-B
        "\u{2980}"..."\u{29FF}", // Miscellaneous Mathematical Symbols-B
        "\u{2B00}"..."\u{2BFF}", // Miscellaneous Symbols and Arrows
        "\u{1F300}"..."\u{1FAFF}", // From Miscellaneous Symbols and Pictographs to Symbols and Pictographs Extended-A
        "•"..."‣", "⁃"..."⁃", "·"..."·", "・"..."・", "※"..."※", "»"..."»", "\u{20DD}"..."\u{20DD}",
        "∗"..."∙", "⊕"..."⊙", "⊲"..."⊵", "⋄"..."⋆",
    ]

    /// Whether the line starts with a mark, or with an asterisk or a dash and a space. PDFKit often gives no space
    /// after a mark, and some headings start with one, so this does not tell a list item from a heading.
    static func startsWithListMark(_ text: String) -> Bool {
        guard let first = text.unicodeScalars.first else { return false }
        return listMarks.contains { $0.contains(first) } || startsWithBullet(text)
    }

    /// Whether the line starts with one of the marks LaTeX or beamer itself puts before list items. They stand before
    /// headings so seldom that such a line is listed only when it is known to be bold or larger than the body text.
    private static func startsWithBullet(_ text: String) -> Bool {
        let start = Array(text.unicodeScalars.prefix(2))
        guard let first = start.first else { return false }
        return "•·∗▶".unicodeScalars.contains(first)
            || ("*-–—－−".unicodeScalars.contains(first) && start.count == 2 && start[1].properties.isWhitespace)
    }

    /// The last mark before closing quotes and brackets. PDFKit gives some full stops in their vertical form.
    static func endsSentence(_ text: String) -> Bool {
        text.last { !"」』）)”’\"'".contains($0) }.map { "。．.，,、；;：:︒︐︑︔︓".contains($0) } ?? false
    }

    private func isFullLine(_ row: PageRow) -> Bool {
        row.size >= 0.93 * body.size && row.bounds.width >= 0.9 * body.lineWidth
    }

    // MARK: Running headers and footers

    /// The rows of a page without its running header and footer, the footer, and the height at which it begins.
    private func content(ofPage index: Int) -> (rows: [PageRow], footer: [PageRow], footerTop: CGFloat) {
        let all = allRows(ofPage: index)
        let rest = Array(all.dropFirst(runningCount(all, page: index, nearby: neighbours)))
        let footer = runningCount(rest.reversed(), page: index, nearby: neighbours)
        let bottom = document.page(at: index)?.bounds(for: .mediaBox).minY ?? 0
        return (rest.dropLast(footer), rest.suffix(footer), footer > 0 ? rest[rest.count - footer].bounds.maxY + 1 : bottom)
    }

    /// How many of `rows`, from the first, are running lines. At most one of them is a bare page number.
    /// More than four repeated lines are content, as on slides that show one more item at a time.
    /// `nearby` gives the pages that a page is compared with.
    private func runningCount(_ rows: [PageRow], page: Int, nearby: (Int) -> [Int]) -> Int {
        var numbers = 0
        let count = rows.prefix { row in
            if isRepeated(row, page: page, nearby: nearby) || standsWhereLinesRepeat(row, page: page, nearby: nearby) { return true }
            numbers += 1
            return numbers == 1 && Self.isPageNumber(row.text)
        }.count
        return count <= 4 ? count : (Self.isPageNumber(rows[0].text) ? 1 : 0)
    }

    /// Two pages on each side: headers of left and right pages can differ.
    private func neighbours(of page: Int) -> [Int] {
        (page - 2...page + 2).filter { $0 != page && (0..<document.pageCount).contains($0) }
    }

    /// Whether a page nearby has the same line at the same height, with numbers that are equal or count the pages.
    private func isRepeated(_ row: PageRow, page: Int, nearby: (Int) -> [Int]) -> Bool {
        nearby(page).contains { other in
            allRows(ofPage: other).contains { Self.isSame(row, $0, pagesApart: other - page) }
        }
    }

    /// A header that names the section changes from page to page, but stands where other pages repeat theirs.
    private func standsWhereLinesRepeat(_ row: PageRow, page: Int, nearby: (Int) -> [Int]) -> Bool {
        nearby(page).contains { other in
            [allRows(ofPage: other).first, allRows(ofPage: other).last].compactMap { $0 }.contains {
                Self.sameHeight($0, row) && isRepeated($0, page: other, nearby: nearby)
            }
        }
    }

    private static func sameHeight(_ a: PageRow, _ b: PageRow) -> Bool {
        abs(a.bounds.midY - b.bounds.midY) <= 2
    }

    private static func isSame(_ row: PageRow, _ other: PageRow, pagesApart: Int) -> Bool {
        sameHeight(row, other) && isSame(row.text, other.text, pagesApart: pagesApart)
    }

    static func isSame(_ text: String, _ other: String, pagesApart: Int) -> Bool {
        let number = /\d+/
        guard text.replacing(number, with: "#") == other.replacing(number, with: "#") else { return false }
        return zip(text.matches(of: number), other.matches(of: number)).allSatisfy { a, b in
            guard let a = Int(a.output), let b = Int(b.output) else { return a.output == b.output }
            return a == b || b - a == pagesApart
        }
    }

    /// `12`, `- 12 -`, `xii`, `12 / 30`, `第 12 頁`, `第 12 頁，共 30 頁`, `Page 12 of 30`.
    static func isPageNumber(_ text: String) -> Bool {
        let roman = /m{0,3}(cm|cd|d?c{0,3})(xc|xl|l?x{0,3})(ix|iv|v?i{0,3})/
        let core = text.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "-–—· ").union(.whitespaces))
        guard !core.isEmpty else { return false }
        // `xii` or `XII`; `Mix` is a word.
        let isOneCase = [text.lowercased(), text.uppercased()].contains(text)
        return (isOneCase && core.wholeMatch(of: roman) != nil)
            || core.wholeMatch(of: /(page\s*)?\d{1,4}(\s*(\/|of)\s*\d{1,4})?/) != nil
            || core.wholeMatch(of: /第\s*\d{1,4}\s*頁([，,\s]*共\s*\d{1,4}\s*頁)?/) != nil
    }
}

enum PageInk {
    /// Whether something other than a thin horizontal rule is drawn between two heights of a page.
    static func hasInk(_ page: PDFPage, from low: CGFloat, to high: CGFloat) -> Bool {
        // The image of the page is freed here and not at the end of the call, which can check many pages.
        autoreleasepool { drawnInk(page, from: low, to: high) }
    }

    private static func drawnInk(_ page: PDFPage, from low: CGFloat, to high: CGFloat) -> Bool {
        let bounds = page.bounds(for: .mediaBox)
        guard high > low else { return false }
        // The largest page the PDF format has. A larger one is not drawn, so what stands there is not known.
        guard bounds.width <= 14_400, bounds.height <= 14_400 else { return true }
        let width = Int(bounds.width), height = Int(bounds.height)
        guard width > 0, height > 0, let image = PDFHelper.renderPage(page, scale: 1) else { return false }
        var pixels = [UInt8](repeating: 255, count: width * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return true }

        let top = max(0, Int((bounds.maxY - high).rounded(.up)))
        let bottom = min(height, Int((bounds.maxY - low).rounded(.down)))
        var thickness = 0
        for line in top..<max(top, bottom) {
            let hasInk = pixels[(line * width)..<((line + 1) * width)].contains { $0 < 250 }
            thickness = hasInk ? thickness + 1 : 0
            if thickness > 2 { return true }
        }
        return false
    }
}
