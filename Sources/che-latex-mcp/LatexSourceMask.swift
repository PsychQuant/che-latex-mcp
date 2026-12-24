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
    /// Environments in which `\`, `%` and `$` are ordinary characters. Their content is checked as text.
    static let verbatimEnvironments: Set<String> = [
        "verbatim", "verbatim*", "Verbatim", "lstlisting", "minted", "comment",
    ]
    static let verbatimCommands: Set<String> = ["verb", "lstinline"]
    /// Commands whose first argument is an address, where `%` and `$` are ordinary characters.
    static let addressCommands: Set<String> = ["url", "nolinkurl", "path", "href"]

    private enum Kind {
        case plain
        /// `\` with the one character after it, such as `\$`, `\%`, `\\` or `\(`.
        case controlSymbol
        /// An ordinary character, whatever it means elsewhere.
        case literal
        case hidden
    }

    private let characters: [Character]
    private var kinds: [Kind]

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
    }

    // MARK: Pass 1 — what each character means

    private mutating func readVerbatimAndComments() {
        var i = 0
        while i < characters.count {
            switch characters[i] {
            case "%":
                let end = endOfLine(from: i)
                mark(i..<end, .hidden)
                i = end
            case "\\":
                i = readCommand(at: i)
            default:
                i += 1
            }
        }
    }

    /// Reads the command at `start` and returns where to go on.
    private mutating func readCommand(at start: Int) -> Int {
        guard let (name, afterName) = commandName(at: start) else {
            guard start + 1 < characters.count, !characters[start + 1].isNewline else { return start + 1 }
            mark(start..<(start + 2), .controlSymbol)
            return start + 2
        }
        if Self.verbatimCommands.contains(name), let content = inlineVerbatim(at: afterName) {
            mark(content, .literal)
            return content.upperBound
        }
        if Self.addressCommands.contains(name), let argument = address(at: afterName) {
            mark(argument, .hidden)
            return argument.upperBound
        }
        if name == "begin", let (environment, contentStart) = environmentName(at: afterName),
           Self.verbatimEnvironments.contains(environment),
           let end = firstIndex(of: "\\end{\(environment)}", from: contentStart) {
            mark(contentStart..<end, .literal)
            return end
        }
        return afterName
    }

    /// `|text|` after `\verb`, or `[options]{text}` after `\lstinline`; on one line.
    private func inlineVerbatim(at start: Int) -> Range<Int>? {
        var open = start
        if open < characters.count, characters[open] == "*" { open += 1 }
        let lineEnd = endOfLine(from: start)
        if open < lineEnd, characters[open] == "[",
           let close = characters[open..<lineEnd].firstIndex(of: "]") {
            open = close + 1
        }
        guard open < lineEnd, !characters[open].isWhitespace else { return nil }
        let mark: Character = characters[open] == "{" ? "}" : characters[open]
        guard let close = characters[(open + 1)..<lineEnd].firstIndex(of: mark) else { return nil }
        return start..<(close + 1)
    }

    /// The `{…}` of an address, with the braces inside it in pairs.
    private func address(at start: Int) -> Range<Int>? {
        guard start < characters.count, characters[start] == "{" else { return nil }
        var depth = 0
        for i in start..<characters.count {
            switch characters[i] {
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return start..<(i + 1) }
            default:
                if endsParagraph(at: i) { return nil }
            }
        }
        return nil
    }

    // MARK: Pass 2 — mathematics

    private enum Closing: Equatable {
        case dollar
        case doubleDollar
        case controlSymbol(Character)
        case environment(String)
    }

    private mutating func hideMathematics() {
        var i = 0
        while i < characters.count {
            guard let (closing, contentStart) = mathOpening(at: i) else {
                i += kinds[i] == .controlSymbol ? 2 : 1
                continue
            }
            if let end = end(of: closing, from: contentStart) {
                mark(i..<end, .hidden)
                i = end
            } else {
                i = contentStart
            }
        }
    }

    private func mathOpening(at i: Int) -> (Closing, Int)? {
        switch kinds[i] {
        case .controlSymbol where characters[i + 1] == "(": return (.controlSymbol(")"), i + 2)
        case .controlSymbol where characters[i + 1] == "[": return (.controlSymbol("]"), i + 2)
        case .plain where characters[i] == "$":
            return isPlain("$", at: i + 1) ? (.doubleDollar, i + 2) : (.dollar, i + 1)
        case .plain where characters[i] == "\\":
            guard let (name, afterName) = commandName(at: i), name == "begin",
                  let (environment, contentStart) = environmentName(at: afterName),
                  Self.mathEnvironments.contains(environment) else { return nil }
            return (.environment(environment), contentStart)
        default: return nil
        }
    }

    /// The index after the closing mark. As in TeX, a paragraph end or the end of the surrounding group ends the
    /// search; an environment is closed by its name, so nothing else ends that search.
    private func end(of closing: Closing, from start: Int) -> Int? {
        if case let .environment(name) = closing {
            let mark = Array("\\end{\(name)}")
            return characters.indices[start...].first {
                kinds[$0] == .plain && characters[$0...].starts(with: mark)
            }.map { $0 + mark.count }
        }
        var depth = 0
        var i = start
        while i < characters.count {
            if endsParagraph(at: i) { return nil }
            switch kinds[i] {
            case .hidden, .literal:
                i += 1
            case .controlSymbol:
                if depth == 0, closing == .controlSymbol(characters[i + 1]) { return i + 2 }
                i += 2
            case .plain:
                if characters[i] == "$", depth == 0 {
                    if closing == .dollar { return i + 1 }
                    if closing == .doubleDollar, isPlain("$", at: i + 1) { return i + 2 }
                } else if characters[i] == "{" {
                    depth += 1
                } else if characters[i] == "}" {
                    depth -= 1
                    if depth < 0 { return nil }
                }
                i += 1
            }
        }
        return nil
    }

    // MARK: Reading helpers

    private mutating func mark(_ range: Range<Int>, _ kind: Kind) {
        for i in range { kinds[i] = kind }
    }

    private func isPlain(_ character: Character, at i: Int) -> Bool {
        i < characters.count && kinds[i] == .plain && characters[i] == character
    }

    private func endOfLine(from i: Int) -> Int {
        characters[i...].firstIndex(where: \.isNewline) ?? characters.count
    }

    /// Whether the line after the newline at `i` is blank. A line that holds only a comment is not.
    private func endsParagraph(at i: Int) -> Bool {
        guard characters[i].isNewline else { return false }
        return characters[(i + 1)..<endOfLine(from: i + 1)].allSatisfy(\.isWhitespace)
    }

    /// The letters after the `\` at `i`, and the index after them; nil for a control symbol.
    private func commandName(at i: Int) -> (String, Int)? {
        let letters = characters[(i + 1)...].prefix { $0.isASCII && $0.isLetter }
        return letters.isEmpty ? nil : (String(letters), letters.endIndex)
    }

    /// The name in the `{…}` at `i`, and the index after it.
    private func environmentName(at i: Int) -> (String, Int)? {
        guard i < characters.count, characters[i] == "{",
              let close = characters[i..<endOfLine(from: i)].firstIndex(of: "}") else { return nil }
        return (String(characters[(i + 1)..<close]), close + 1)
    }

    private func firstIndex(of text: String, from start: Int) -> Int? {
        let text = Array(text)
        return characters.indices[start...].first { characters[$0...].starts(with: text) }
    }
}
