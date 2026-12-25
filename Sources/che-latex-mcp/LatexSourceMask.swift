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
    /// Commands that define a macro or an environment, or add to one, with the number of their arguments.
    /// 0 stands for the form of `\def`, whose definition is the next group in braces.
    static let definitionCommands = [
        "def": 0, "gdef": 0, "edef": 0, "xdef": 0,
        "newcommand": 2, "renewcommand": 2, "providecommand": 2, "DeclareRobustCommand": 2,
        "newrobustcmd": 2, "renewrobustcmd": 2, "providerobustcmd": 2,
        "newenvironment": 3, "renewenvironment": 3,
        "NewDocumentCommand": 3, "RenewDocumentCommand": 3, "ProvideDocumentCommand": 3, "DeclareDocumentCommand": 3,
        "NewDocumentEnvironment": 4, "RenewDocumentEnvironment": 4, "ProvideDocumentEnvironment": 4,
        "DeclareDocumentEnvironment": 4,
        "AtBeginEnvironment": 2, "AtEndEnvironment": 2, "BeforeBeginEnvironment": 2, "AfterEndEnvironment": 2,
    ]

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
        /// The end of the last definition that was found. Before it, `\begin{comment}` is a part of a definition.
        var definitionEnd = 0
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
            default:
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
        if let groups = Self.definitionCommands[name], start >= place.definitionEnd {
            place.definitionEnd = definitionEnd(from: afterName, groups: groups)
        }
        guard name == "begin", let (environment, contentStart) = environmentName(at: afterName) else { return afterName }
        let isComment = environment == "comment"
        // Within a line or in a definition, `\begin{comment}` may open nothing.
        guard isComment ? startsLine(at: start) && start >= place.definitionEnd
                : Self.verbatimEnvironments.contains(environment),
              !place.unclosed.contains(environment) else { return afterName }
        guard let end = firstIndex(of: "\\end{\(environment)}", from: contentStart) else {
            place.unclosed.insert(environment)
            return afterName
        }
        mark(contentStart..<end, isComment ? .hidden : .literal)
        return end
    }

    /// The index after a definition whose arguments begin at `start`. A definition without its `}` goes on to the end.
    private func definitionEnd(from start: Int, groups: Int) -> Int {
        guard groups > 0 else {
            var i = start
            while i < min(characters.count, start + 200), characters[i] != "{" { i += characters[i] == "\\" ? 2 : 1 }
            return i < characters.count && characters[i] == "{" ? groupEnd(at: i) : start
        }
        var i = start
        for _ in 0..<groups {
            i = skippingBlanks(from: i)
            if i < characters.count, characters[i] == "*" { i = skippingBlanks(from: i + 1) }
            while let end = optionsEnd(at: i) { i = skippingBlanks(from: end) }
            guard i < characters.count else { return i }
            switch characters[i] {
            case "{": i = groupEnd(at: i)
            case "\\": i = commandName(at: i)?.1 ?? i + 2
            default: return i
            }
        }
        return i
    }

    /// The index after the group in braces at `start`, across paragraphs. As in TeX, a brace in a comment or after a
    /// `\` does not count.
    private func groupEnd(at start: Int) -> Int {
        var open = 0
        var i = start
        while i < characters.count {
            switch characters[i] {
            case "\\": i += 1
            case "%": i = endOfLine(from: i)
            case "{": open += 1
            case "}":
                open -= 1
                if open == 0 { return i + 1 }
            default: break
            }
            i += 1
        }
        return characters.count
    }

    /// The index of the next character that is neither white space nor in a comment.
    private func skippingBlanks(from start: Int) -> Int {
        var i = start
        while i < characters.count, characters[i].isWhitespace || characters[i] == "%" {
            i = characters[i] == "%" ? endOfLine(from: i) : i + 1
        }
        return i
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
