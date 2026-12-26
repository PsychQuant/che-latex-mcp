import Foundation

/// The parts of a report that hold text from outside the program, such as names of files.
enum ReportList {
    /// The number of items a list shows.
    static let limit = 20

    /// The items, one on each line. When there are more than `limit`, the last line says how many there are
    /// and how many are not shown.
    static func lines(_ items: [String], unit: String) -> [String] {
        let shown = items.prefix(limit).map { "- \($0)" }
        return items.count > limit ? shown + ["- ... 共 \(items.count) \(unit)，還有 \(items.count - limit) \(unit)沒有列出"] : shown
    }

    /// The text on one line: a character that ends a line, or that controls the terminal, is written as an escape.
    static func oneLine(_ text: some StringProtocol) -> String {
        String(text.unicodeScalars.map { scalar in
            switch scalar.properties.generalCategory {
            case .control, .lineSeparator, .paragraphSeparator: scalar.escaped(asASCII: true)
            default: String(scalar)
            }
        }.joined())
    }
}
