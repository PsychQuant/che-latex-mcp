import Foundation
import MCP
import PDFKit

/// The pages of a document that a `page_range` names, and the parts of it that were not used as they are written.
struct PageSelection {
    struct UnusedPart: Equatable {
        let text: String
        let reason: String
    }

    /// Each page once, in the order of the document.
    private(set) var pages: [Int]
    let unused: [UnusedPart]
    /// The pages the range names that cannot be processed.
    private(set) var excluded: [(page: Int, reason: String)] = []

    /// `range` is nil when the caller gave none, which means every page. `owner` names whose pages these are.
    init(_ range: String?, pageCount: Int, owner: String = "這份 PDF 的頁") {
        guard let range else {
            pages = Array(stride(from: 1, through: pageCount, by: 1))
            unused = []
            return
        }
        let parts = range.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let read = parts.map { Self.read($0, pageCount: pageCount, owner: owner) }
        // A set of ranges: many parts that name the same pages cost no more than their number.
        pages = read.compactMap(\.pages).reduce(into: IndexSet()) { $0.insert(integersIn: $1) }.map { $0 }
        unused = zip(parts, read).compactMap { part, read in read.problem.map { UnusedPart(text: part, reason: $0) } }
    }

    /// The selection without the pages for which `problem` gives a reason.
    func excluding(_ problem: (Int) -> String?) -> PageSelection {
        var selection = self
        let found = pages.compactMap { page in problem(page).map { (page: page, reason: $0) } }
        selection.excluded = (excluded + found).sorted { $0.page < $1.page }
        let gone = Set(found.map(\.page))
        selection.pages = pages.filter { !gone.contains($0) }
        return selection
    }

    private static func read(
        _ part: String, pageCount: Int, owner: String
    ) -> (pages: ClosedRange<Int>?, problem: String?) {
        let ends = part.split(separator: "-", omittingEmptySubsequences: false).map(number)
        guard ends.count <= 2, let first = ends[0], let last = ends[ends.count - 1] else {
            return (nil, "不是頁碼，也不是「起頁-終頁」")
        }
        // As text, because a number can be larger than any `Int`: the longer one is larger.
        guard (first.count, first) <= (last.count, last) else { return (nil, "起頁比終頁大") }
        // Cut to the document before anything counts through the numbers. What does not fit in `Int` is a page that no
        // document has.
        let low = Int(first) ?? .max, high = Int(last) ?? .max
        let isInside = low >= 1 && high <= pageCount
        let pages = max(low, 1) <= min(high, pageCount) ? max(low, 1)...min(high, pageCount) : nil
        return (pages, isInside ? nil : "超出範圍，\(owner)是 1 到 \(pageCount)")
    }

    /// The digits of a page number without leading zeros.
    private static func number(_ text: Substring) -> String? {
        let digits = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // By scalar: a digit with a combining mark is one `Character` that lies between "0" and "9".
        guard !digits.isEmpty, digits.unicodeScalars.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        let significant = digits.drop { $0 == "0" }
        return significant.isEmpty ? "0" : String(significant)
    }

    /// What a report says about the range before its findings: nothing when every part was used and no page was
    /// excluded. `action` is what the tool does with a page.
    func notes(_ action: String) -> [String] {
        let list = ReportList.lines(unused.map { part in
            "「\(ReportList.oneLine(String(part.text.unicodeScalars.prefix(40))))」：\(part.reason)"
        }, unit: "段")
        let excludedList = excluded.map { "- 第 \($0.page) 頁：\($0.reason)" }
        if pages.isEmpty {
            let isEmpty = unused.isEmpty && excluded.isEmpty
            return ["❌ 沒有\(action)任何一頁" + (isEmpty ? "：page_range 是空的" : "")] + list + excludedList
        }
        return (unused.isEmpty ? [] : ["⚠️ page_range 有 \(unused.count) 段沒有照寫的\(action)："] + list + [""])
            + (excluded.isEmpty ? [] : ["⚠️ 有 \(excluded.count) 頁沒有\(action)："] + excludedList + [""])
    }

    /// Stands before the sentence of a report without findings, when it does not speak of the whole range.
    var scope: String { unused.isEmpty && excluded.isEmpty ? "" : "檢查過的頁面" }
}

extension Value {
    /// This argument as the text of a page range, or nil when the caller gave none. A number is a page, and the elements
    /// of a list are parts. Any other value becomes text that names no page, so that it is reported and not passed over.
    var pageRange: String? {
        switch self {
        case .null: nil
        case let .string(text): text
        case let .int(number): String(number)
        // A whole number too large for `Int` arrives here, and is written without an exponent.
        case let .double(number): number == number.rounded() ? String(format: "%.0f", number) : String(number)
        case let .array(parts): parts.map { $0.pageRange ?? "null" }.joined(separator: ",")
        case let .bool(isTrue): String(isTrue)
        case .object: "不是文字的值"
        // The library reads a text such as "data:,5" as data, and the text itself is gone.
        case .data: "data:"
        }
    }
}

extension PDFDocument {
    /// Why no page of this document can be read, or nil when its pages can be.
    var unreadableReason: String? {
        if isLocked { return "這份 PDF 要密碼才能開啟" }
        return pageCount == 0 ? "這份 PDF 沒有任何一頁" : nil
    }
}
