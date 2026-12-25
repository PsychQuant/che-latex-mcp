import Foundation

/// Finds the parts of a LaTeX source that `punct_check` leaves out: comments, mathematics and URLs.
///
/// An opening mark without its closing mark hides nothing. A source that is misread then gives a finding
/// too many, never a clean report for text that was not checked.
struct LatexSourceMask {
    /// Environments whose content is mathematics.
    static let mathEnvironments: Set<String> = [
        "math", "displaymath", "equation", "equation*", "align", "align*", "alignat", "alignat*",
        "flalign", "flalign*", "gather", "gather*", "multline", "multline*", "eqnarray", "eqnarray*",
    ]
    /// Environments in which `%` and `$` are ordinary characters. Their content is checked as text.
    static let verbatimEnvironments: Set<String> = [
        "verbatim", "verbatim*", "Verbatim", "Verbatim*", "BVerbatim", "LVerbatim", "spverbatim", "alltt",
        "lstlisting", "minted", "tcblisting", "filecontents", "filecontents*",
    ]
    /// Commands whose last argument is verbatim text, with the number of ordinary arguments before it.
    static let verbatimCommands = ["verb": 0, "Verb": 0, "spverb": 0, "lstinline": 0, "mintinline": 1, "mint": 1]
    /// Commands whose first argument is an address, where `%` and `$` are ordinary characters.
    /// It stands in braces or between two `|`. TikZ has its own `\path`, which goes on with a coordinate or an option.
    static let addressCommands: Set<String> = ["url", "nolinkurl", "path", "href"]

    private enum Kind {
        case plain
        /// The `\` of a control symbol, such as `\$`, `\%`, `\\` or `\(`. The character after it is hidden.
        case controlSymbol
        /// An ordinary character, whatever it means elsewhere.
        case literal
        case hidden
    }

    private let characters: [Character]
    private var kinds: [Kind]
    /// For each `{`, the index of its `}` in the same paragraph.
    private let closingBraces: [Int: Int]

    /// For each character of `characters`, whether it is left out of the check.
    static func hidden(in characters: [Character]) -> [Bool] {
        var mask = LatexSourceMask(characters)
        mask.readVerbatimAndComments()
        mask.hideMathematics()
        return mask.kinds.map { $0 == .hidden || $0 == .controlSymbol }
    }

    private init(_ characters: [Character]) {
        self.characters = characters
        kinds = Array(repeating: .plain, count: characters.count)
        closingBraces = Self.closingBraces(in: characters)
    }

    private static func closingBraces(in characters: [Character]) -> [Int: Int] {
        var result: [Int: Int] = [:]
        var open: [Int] = []
        var i = 0
        while i < characters.count {
            switch characters[i] {
            case "\\": i += 1
            case "{": open.append(i)
            case "}": if let start = open.popLast() { result[start] = i }
            default: if endsParagraph(at: i, in: characters) { open = [] }
            }
            i += 1
        }
        return result
    }

    // MARK: Pass 1 — what each character means

    /// What is known of the source at the place that is read.
    private struct Place {
        /// Environments that have no `\end` in the rest of the source.
        var unclosed: Set<String> = []
        /// The number of `{` whose `}` has not come yet.
        var openGroups = 0
        /// The `}` that ends the group of a `\begin{comment}` before its `\end{comment}`. Up to here, no other
        /// `\begin{comment}` has its end in its own group.
        var groupEnd = 0
    }

    private mutating func readVerbatimAndComments() {
        var place = Place()
        var i = 0
        while i < characters.count {
            switch characters[i] {
            case "%":
                let end = endOfLine(from: i)
                mark(i..<end, .hidden)
                i = end
            case "\\":
                i = readCommand(at: i, place: &place)
            case let character:
                if character == "{" { place.openGroups += 1 }
                if character == "}" { place.openGroups = max(0, place.openGroups - 1) }
                i += 1
            }
        }
    }

    /// Reads the command at `start` and returns where to go on.
    private mutating func readCommand(at start: Int, place: inout Place) -> Int {
        guard let (name, afterName) = commandName(at: start) else {
            guard start + 1 < characters.count, !characters[start + 1].isNewline else { return start + 1 }
            kinds[start] = .controlSymbol
            kinds[start + 1] = .hidden
            return start + 2
        }
        if let arguments = Self.verbatimCommands[name],
           let end = verbatimEnd(from: afterName, after: arguments, options: name != "verb") {
            mark(afterName..<end, .literal)
            return end
        }
        if Self.addressCommands.contains(name),
           let end = verbatimEnd(from: afterName, after: 0, options: name == "href", delimiters: name == "href" ? [] : ["|"]) {
            mark(afterName..<end, .hidden)
            return end
        }
        guard name == "begin", let (environment, contentStart) = environmentName(at: afterName) else { return afterName }
        if environment == "comment" {
            guard let end = commentEnd(begin: start, contentStart: contentStart, place: &place) else { return afterName }
            mark(contentStart..<end, .hidden)
            return end
        }
        guard Self.verbatimEnvironments.contains(environment), !place.unclosed.contains(environment) else { return afterName }
        guard let end = firstIndex(of: "\\end{\(environment)}", from: contentStart) else {
            place.unclosed.insert(environment)
            return afterName
        }
        mark(contentStart..<end, .literal)
        return end
    }

    /// The index of the `\end{comment}` for the `\begin{comment}` at `begin`, or nil when that hides nothing: it stands
    /// within a line, or the group that holds it ends first, as in the definition of a macro.
    private func commentEnd(begin: Int, contentStart: Int, place: inout Place) -> Int? {
        guard startsLine(at: begin), begin >= place.groupEnd, !place.unclosed.contains("comment") else { return nil }
        let end = Array("\\end{comment}")
        var inner = 0
        var i = contentStart
        while i < characters.count {
            switch characters[i] {
            case "\\":
                if characters[i...].starts(with: end) { return i }
                // The brace of `\{` and `\}` is an ordinary character.
                if i + 1 < characters.count, "{}".contains(characters[i + 1]) { i += 1 }
            case "{": inner += 1
            case "}" where inner > 0: inner -= 1
            case "}" where place.openGroups > 0:
                place.groupEnd = i
                return nil
            default: break
            }
            i += 1
        }
        place.unclosed.insert("comment")
        return nil
    }

    /// The index after `[options]`, `count` arguments in braces, and `{text}` or `|text|`; nil when one is missing.
    /// Without `delimiters`, any mark can stand for `|`.
    private func verbatimEnd(
        from start: Int, after count: Int, options: Bool, delimiters: Set<Character>? = nil
    ) -> Int? {
        var i = skippingSpaces(from: start)
        if i < characters.count, characters[i] == "*" { i += 1 }
        if options, let end = optionsEnd(at: i) { i = skippingSpaces(from: end) }
        for _ in 0..<count {
            guard let close = closingBraces[i] else { return nil }
            i = skippingSpaces(from: close + 1)
        }
        if let close = closingBraces[i] { return close + 1 }
        guard i < characters.count, characters[i].isASCII, !characters[i].isLetter, !characters[i].isNewline,
              characters[i] != "{", delimiters?.contains(characters[i]) ?? true else { return nil }
        let close = characters[(i + 1)...].firstIndex { $0 == characters[i] || $0.isNewline }
        return close.flatMap { characters[$0].isNewline ? nil : $0 + 1 }
    }

    /// The index after the `[…]` at `start`, of at most 1000 characters. A `]` in braces does not end it.
    private func optionsEnd(at start: Int) -> Int? {
        guard start < characters.count, characters[start] == "[" else { return nil }
        var i = start + 1
        while i < min(characters.count, start + 1000), !Self.endsParagraph(at: i, in: characters) {
            if characters[i] == "]" { return i + 1 }
            i = (closingBraces[i] ?? i) + 1
        }
        return nil
    }

    // MARK: Pass 2 — mathematics

    private enum Closing: Hashable {
        case dollar
        case doubleDollar
        case controlSymbol(Character)
        case environment(String)
    }

    private mutating func hideMathematics() {
        let ends = mathEnds()
        var i = 0
        while i < characters.count {
            if let end = ends[i] {
                mark(i..<end, .hidden)
                i = end
            } else {
                i += isPlain("$", at: i) && isPlain("$", at: i + 1) ? 2 : 1
            }
        }
    }

    /// For each opening mark that has a closing mark, the index after the closing mark.
    ///
    /// As in TeX, the two stand in the same paragraph and the same group. The source is read once, from the end:
    /// each open group keeps the nearest closing mark of each kind.
    private func mathEnds() -> [Int: Int] {
        var ends: [Int: Int] = [:]
        var groups: [[Closing: Int]] = [[:]]
        // The closing `$$` before the nearest one: in `$$$`, the last two are not free for the first.
        var secondDouble: [Int?] = [nil]
        for i in characters.indices.reversed() {
            if Self.endsParagraph(at: i, in: characters) {
                groups = [[:]]
                secondDouble = [nil]
                continue
            }
            let group = groups.count - 1
            switch kinds[i] {
            case .hidden, .literal: break
            case .controlSymbol:
                switch characters[i + 1] {
                case "(": ends[i] = groups[group][.controlSymbol(")")].map { $0 + 2 }
                case "[": ends[i] = groups[group][.controlSymbol("]")].map { $0 + 2 }
                case let symbol: groups[group][.controlSymbol(symbol)] = i
                }
            case .plain:
                switch characters[i] {
                case "}":
                    groups.append([:])
                    secondDouble.append(nil)
                case "{":
                    groups.removeLast()
                    secondDouble.removeLast()
                    if groups.isEmpty {
                        groups = [[:]]
                        secondDouble = [nil]
                    }
                case "$":
                    if isPlain("$", at: i + 1) {
                        let nearest = groups[group][.doubleDollar]
                        ends[i] = (nearest == i + 1 ? secondDouble[group] : nearest).map { $0 + 2 }
                        secondDouble[group] = nearest
                        groups[group][.doubleDollar] = i
                    } else {
                        ends[i] = groups[group][.dollar].map { $0 + 1 }
                    }
                    groups[group][.dollar] = i
                case "\\":
                    guard let (name, afterName) = commandName(at: i), name == "begin" || name == "end",
                          let (environment, afterEnvironment) = environmentName(at: afterName),
                          Self.mathEnvironments.contains(environment) else { break }
                    if name == "end" {
                        groups[group][.environment(environment)] = afterEnvironment
                    } else {
                        ends[i] = groups[group][.environment(environment)]
                    }
                default: break
                }
            }
        }
        return ends
    }

    // MARK: Reading helpers

    private mutating func mark(_ range: Range<Int>, _ kind: Kind) {
        for i in range { kinds[i] = kind }
    }

    private func isPlain(_ character: Character, at i: Int) -> Bool {
        i < characters.count && kinds[i] == .plain && characters[i] == character
    }

    private func startsLine(at i: Int) -> Bool {
        characters[..<i].last { !$0.isWhitespace || $0.isNewline }?.isNewline ?? true
    }

    private func endOfLine(from i: Int) -> Int {
        characters[i...].firstIndex(where: \.isNewline) ?? characters.count
    }

    /// Whether the line after the newline at `i` is blank. A line that holds only a comment is not.
    private static func endsParagraph(at i: Int, in characters: [Character]) -> Bool {
        guard characters[i].isNewline else { return false }
        return characters[(i + 1)...].first { !$0.isWhitespace || $0.isNewline }?.isNewline ?? true
    }

    private func skippingSpaces(from i: Int) -> Int {
        characters[i...].firstIndex { !$0.isWhitespace || $0.isNewline } ?? characters.count
    }

    /// The letters after the `\` at `i`, and the index after them; nil for a control symbol.
    private func commandName(at i: Int) -> (String, Int)? {
        let letters = characters[(i + 1)...].prefix { $0.isASCII && $0.isLetter }
        return letters.isEmpty ? nil : (String(letters), letters.endIndex)
    }

    /// The name in the `{…}` at `i`, and the index after it.
    private func environmentName(at i: Int) -> (String, Int)? {
        guard i < characters.count, characters[i] == "{" else { return nil }
        let name = characters[(i + 1)...].prefix(40).prefix { $0 != "}" && !$0.isNewline }
        guard name.endIndex < characters.count, characters[name.endIndex] == "}" else { return nil }
        return (String(name), name.endIndex + 1)
    }

    private func firstIndex(of text: String, from start: Int) -> Int? {
        let text = Array(text)
        return characters.indices[start...].first { characters[$0...].starts(with: text) }
    }
}
