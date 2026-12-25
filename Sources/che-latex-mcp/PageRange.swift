import Foundation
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
        pages = Set(read.compactMap(\.pages).joined()).sorted()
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
        guard first <= last else { return (nil, "起頁比終頁大") }
        // Cut to the document before anything counts through the numbers.
        let low = max(first, 1), high = min(last, pageCount)
        let isInside = low == first && high == last
        return (low <= high ? low...high : nil, isInside ? nil : "超出範圍，\(owner)是 1 到 \(pageCount)")
    }

    /// A number too large for `Int` is a page that no document has.
    private static func number(_ text: Substring) -> Int? {
        let digits = text.trimmingCharacters(in: .whitespaces)
        guard !digits.isEmpty, digits.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        return Int(digits) ?? .max
    }

    /// What a report says about the range before its findings: nothing when every part was used and no page was
    /// excluded. `action` is what the tool does with a page.
    func notes(_ action: String) -> [String] {
        let list = unused.map { "- 「\($0.text.prefix(40))」：\($0.reason)" }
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

extension PDFDocument {
    /// Why no page of this document can be read, or nil when its pages can be.
    var unreadableReason: String? {
        if isLocked { return "這份 PDF 要密碼才能開啟" }
        return pageCount == 0 ? "這份 PDF 沒有任何一頁" : nil
    }
}
