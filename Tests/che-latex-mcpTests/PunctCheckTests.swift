import Foundation
import Testing
@testable import che_latex_mcp

/// The lines `SourceCheck` reports, as "line:found".
private func found(_ source: String) -> [String] {
    SourceCheck.halfwidthPunctuation(in: source).map { "\($0.line):\($0.found)" }
}

struct PunctScanTests {
    @Test("Half-width punctuation next to CJK text is reported", arguments: [
        ("例如:乙", ["1::"]),
        ("甲,乙", ["1:,"]),
        ("甲,乙 $a,b$ 丙;丁", ["1:,", "1:;"]),
        ("(甲) 乙", []),
    ])
    func halfWidthPunctuationNextToCJKTextIsReported(source: String, expected: [String]) {
        #expect(found(source) == expected)
    }

    // spectra-scenario: punct-check / Marks that open nothing / an escaped dollar sign
    @Test("Nothing before a line hides it", arguments: [
        "這是\\$100的例子\n例如:乙",
        "價格\\$5\n\\$6\n例如:乙",
        "一個沒有成對的 $ 記號\n例如:乙",
        "寫法是 \\verb|$|\n例如:乙",
        "\\begin{verbatim}\n$\n\\end{verbatim}\n例如:乙",
        "見 \\url{https://example.org/a%20b$c}\n例如:乙",
        "這行後面 % 註解裡有 $ 與 \\[ 與 \\begin{equation}\n例如:乙",
        "沒有關上的 \\( 與 \\[ 與 $$\n例如:乙",
        "\\begin{equation} 沒有關上\n例如:乙",
        "換行\\\\[2pt]\n例如:乙",
    ])
    func nothingBeforeALineHidesIt(source: String) {
        #expect(found(source).last == "\(source.components(separatedBy: "\n").count)::")
    }

    // spectra-scenario: punct-check / Text that is skipped / display mathematics and a comment at the end of a line
    @Test("Mathematics, comments and URLs are not checked", arguments: [
        "式 $甲,乙$ 完",
        "式 $甲\n,乙$ 完",
        "式 $$甲,乙$$ 完",
        "式\n$$\n甲,乙\n$$\n完",
        "式 \\(甲,乙\\) 完",
        "式 \\[甲,乙\\] 完",
        "\\[\n甲,乙\n\\]",
        "$\\text{若 $a$,則}$",
        "$$\\text{若 $a$,則}$$",
        "$x$$甲,乙$",
        "$a \\$ 甲,乙$",
        "$a % $ 註解\n甲,乙$",
        "\\begin{equation}\n甲,乙\n\\end{equation}",
        "\\begin{align*}\n甲,乙 \\\\[2pt]\n丙,丁\n\\end{align*}",
        "\\begin{equation}\n% \\end{equation}\n甲,乙\n\\end{equation}",
        "內容 % 註:說明",
        "內容% 註:說明",
        "   % 註:說明",
        "網址 \\url{https://example.org/甲,乙}",
        "甲\\,乙\\;丙\\:丁",
        "\\begin{comment}\n註:說明\n\\end{comment}",
        "網址 \\url|https://example.org/甲,乙|",
    ])
    func mathematicsCommentsAndURLsAreNotChecked(source: String) {
        #expect(found(source) == [])
    }

    // spectra-scenario: punct-check / Text that is skipped / a control symbol and the comment environment
    @Test("Control symbols and the comment environment are not checked")
    func controlSymbolsAndTheCommentEnvironmentAreNotChecked() {
        #expect(found("甲\\,乙") == [])
        #expect(found("\\begin{comment}\n註:說明\n\\end{comment}\n甲,乙") == ["4:,"])
        #expect(found("  \\begin{comment} 註:說明 \\end{comment}") == [])
    }

    // spectra-scenario: punct-check / Marks that open nothing / a comment environment in the definition of a macro
    @Test("The comment environment begins only at the start of a line")
    func theCommentEnvironmentBeginsOnlyAtTheStartOfALine() {
        let macro = "\\newcommand{\\note}{\\begin{comment}}\n甲,乙\n\\begin{comment}\n註:說明\n\\end{comment}\n例如:乙"
        #expect(found(macro) == ["2:,", "6::"])
        #expect(found("甲 \\begin{comment} 註:說明 \\end{comment}") == ["1::"])
    }

    // spectra-scenario: punct-check / Marks that open nothing / a macro defined over several lines
    @Test("A comment environment in the definition of a macro or an environment hides nothing", arguments: [
        "\\newcommand{\\note}{%\n\\begin{comment}}\n甲,乙\n",
        "\\newcommand*\\note[1][{]}]{%\n\\begin{comment}\n}甲,乙\n",
        "\\newcommand{\\note}{%\n\\begin{comment}\nx \\\\}\n甲,乙\n",
        "\\renewcommand{\\note}{%\n\\begin{comment}% {\n}\n甲,乙\n",
        "\\newenvironment{note}{\\par\n\\begin{comment}\n\n}{\\par}甲,乙\n",
        "\\newenvironment{note}\n  {\\par}\n  {%\n\\begin{comment}\n}甲,乙\n",
        "\\NewDocumentCommand{\\note}{O{x} m}{%\n\\begin{comment}\n}甲,乙\n",
        "\\NewDocumentEnvironment{note}{m}{\\par}{%\n\\begin{comment}\n}甲,乙\n",
        "\\def\\note#1{{\\small \\}}\n\\begin{comment}\\}{x}}\n甲,乙\n",
        "\\AtBeginEnvironment{note}{%\n\\begin{comment}}\n甲,乙\n",
    ])
    func aCommentEnvironmentInTheDefinitionOfAMacroOrAnEnvironmentHidesNothing(definition: String) {
        let source = definition + "\n\\begin{comment}\n註:說明\n\\end{comment}\n例如:乙"
        #expect(found(source).map { $0.suffix(1) } == [",", ":"])
    }

    // spectra-scenario: punct-check / Text that is skipped / braces in a comment environment
    @Test("The braces in a comment environment mean nothing", arguments: [
        "註:{說明}\n", "舊 a) } 的", "% } 舊的", "A & B \\\\{\\it c}", "\\verb|}|", "\\}", "{", "\\newcommand{\\x}{",
    ])
    func theBracesInACommentEnvironmentMeanNothing(content: String) {
        let comment = "\\begin{comment}\n\(content)\n註:說明\n\\end{comment}\n"
        #expect(found(comment + "甲,乙").map { $0.suffix(1) } == [","])
        #expect(found("{\\small\n" + comment + "}甲,乙").map { $0.suffix(1) } == [","])
        #expect(found("\\newcommand{\\x}[1]{#1}\n{\\small\n" + comment + "}甲,乙").map { $0.suffix(1) } == [","])
    }

    // spectra-scenario: punct-check / Text that is skipped / a percent sign in verbatim text
    @Test("A percent sign in verbatim text or an address is not a comment", arguments: [
        "\\verb|%|", "\\verb*|%|", "\\Verb|%|", "\\Verb[x=1]{%}", "\\spverb|%|", "\\lstinline|%|", "\\lstinline{a = {b} % c}",
        "\\lstinline[language={[LaTeX]TeX}]{%}", "\\mintinline{latex}{%}", "\\mintinline[x]{latex}|%|", "\\mint{latex}|%|",
        "\\url{a%b}", "\\url|a%b|", "\\url {a%b}", "\\nolinkurl{a%b}", "\\path|a%b|", "\\href{a%b}{乙}", "\\href[page=2]{a%b}{乙}",
    ])
    func aPercentSignInVerbatimTextOrAnAddressIsNotAComment(command: String) {
        #expect(found("甲 \(command) 之後:丙") == ["1::"])
    }

    // spectra-scenario: punct-check / Text that is skipped / a path of a drawing
    @Test("A command that shares its name with an address command has no address", arguments: [
        "\\path (0,0) node {甲,乙} (1,1);", "\\path[->] (a) edge node {甲,乙} (b);", "\\path +(1,0) node {甲,乙} +(2,0);",
        "\\path [draw] (s) -- node [above] {甲,乙} (t);", "\\path \\foreach \\x in {1} {(0,0) node {甲,乙}} \\x;", "\\let\\url\\relax 甲,乙 \\relax",
    ])
    func aCommandThatSharesItsNameWithAnAddressCommandHasNoAddress(source: String) {
        #expect(found(source) == ["1:,"])
    }

    // spectra-scenario: punct-check / Text that is skipped / a verbatim environment with a star
    @Test("The content of a verbatim environment is checked, a percent sign included", arguments: [
        "verbatim", "verbatim*", "Verbatim", "Verbatim*", "filecontents", "filecontents*", "lstlisting",
    ])
    func theContentOfAVerbatimEnvironmentIsCheckedAPercentSignIncluded(name: String) {
        #expect(found("\\begin{\(name)}\n% 註:說明\n\\end{\(name)}") == ["2::"])
    }

    // spectra-scenario: punct-check / Marks that open nothing / an environment without its end in the paragraph
    @Test("An opening mark hides nothing beyond its paragraph and its group", arguments: [
        "\\iffalse\n\\begin{equation}\n\\fi\n\n甲,乙\n\n\\begin{equation}\nx\n\\end{equation}",
        "\\newcommand{\\ee}{\\end{equation}}\n\\newcommand{\\be}{\\begin{equation}}\n\n\n甲,乙\n\\begin{equation}x\\end{equation}",
        "\\newcommand{\\bm}{\\[}\n\n\n\n甲,乙\n\n\\[x\\]",
        "{$}\n{\\(}\n\n\n甲,乙 $x$ \\(y\\)",
        "$$$$\n\n\n\n甲,乙$$x$$",
    ])
    func anOpeningMarkHidesNothingBeyondItsParagraphAndItsGroup(source: String) {
        #expect(found(source) == ["5:,"])
    }

    // spectra-scenario: punct-check / A long source / opening marks without closing marks
    @Test("The time for a long source does not grow with the square of its length", .timeLimit(.minutes(1)), arguments: [
        "\\begin{equation}\n", "\\begin{verbatim}\n", "\\begin{x} ", "\\[ x\n", "\\url{", "\\lstinline[", "{",
    ])
    func theTimeForALongSourceDoesNotGrowWithTheSquareOfItsLength(unit: String) {
        #expect(found(String(repeating: unit, count: 200_000 / unit.count) + "\n\n甲,乙").count == 1)
    }

    @Test("Many definitions are read in linear time", .timeLimit(.minutes(1)), arguments: [
        "\\def\\a{", "\\def\\a", "\\newcommand{\\a}{\n\\begin{comment}}\n", "\\newcommand{\\a}{\n\\begin{comment}\n", "\\newenvironment{a}", "\\newcommand[",
    ])
    func manyDefinitionsAreReadInLinearTime(unit: String) {
        let source = String(repeating: unit, count: 200_000 / unit.count) + "\n甲,乙\n\\end{comment}"
        #expect(found(source).count == 1)
    }

    // spectra-scenario: punct-check / Text that is skipped / text after skipped text
    @Test("The text after what is skipped is still checked", arguments: [
        ("$a$,乙", ["1:,"]),
        ("\\(a\\),乙 \\[b\\]:丙", ["1:,", "1::"]),
        ("$$a$$,乙", ["1:,"]),
        ("\\begin{equation}a\\end{equation},乙", ["1:,"]),
        ("成長 50\\%,乙", ["1:,"]),
        ("見 \\url{https://example.org/a%20b},然後", ["1:,"]),
        ("寫成 \\verb|%|,然後", ["1:,"]),
        ("換行\\\\%註:解\n甲,乙", ["2:,"]),
        ("$未成對\n\n甲,乙$", ["3:,"]),
    ])
    func theTextAfterWhatIsSkippedIsStillChecked(source: String, expected: [String]) {
        #expect(found(source) == expected)
    }

    // spectra-scenario: punct-check / A finding / a source with CRLF line ends
    @Test("Line and column refer to the source, also with CRLF")
    func lineAndColumnReferToTheSourceAlsoWithCRLF() {
        let issues = SourceCheck.halfwidthPunctuation(in: "第一行\r\n$a$ 例如:乙\r\n")
        #expect(issues.map(\.line) == [2])
        #expect(issues.map(\.col) == [7])
        #expect(issues.map(\.excerpt) == ["$a$ 例如:乙"])
    }
}

struct PunctCheckToolTests {
    let directory: TemporaryDirectory
    private let clean = "✅"

    init() throws { directory = try TemporaryDirectory() }

    // Sources put together from pieces whose visible punctuation is known.
    // spectra-scenario: punct-check / Marks that open nothing / sources put together at random
    @Test("Every visible mark of a random source is reported on its line")
    func everyVisibleMarkOfARandomSourceIsReportedOnItsLine() throws {
        // Text, and whether it holds one visible comma.
        let pieces: [(String, Bool)] = [
            ("甲,乙", true), ("{甲,乙}", true), ("\\textbf{甲,乙}", true), ("\\verb|甲,%$|", true), ("\\lstinline{甲,{%}$}", true),
            ("$x,甲$", false), ("$$x,甲$$", false), ("\\(x,甲\\)", false), ("\\[x,甲\\]", false), ("$\\text{甲,$x$}$", false),
            ("\\begin{equation}x,甲\\end{equation}", false), ("甲\\,乙", false), ("\\$", false), ("\\%", false), ("\\\\", false),
            ("{$}", false), ("{\\(}", false), ("{\\begin{equation}}", false), ("{\\end{equation}}", false),
            ("\\mintinline{c}{%$}", false), ("\\Verb|%$|", false), ("\\url|a%$|", false), ("\\path (0,0) node {甲,乙} (1,1);", true), ("\\href[x]{a%$}{甲}", false),
        ]
        // What can only end a line, and what only a paragraph can hold.
        let ends = ["", "", "% 甲,乙 $ \\[ { \\begin{equation}", " %"]
        let alone = ["\\begin{equation}", "$", "$$", "\\[", "\\begin{verbatim} 沒有關上", "\\begin{comment}\n甲,乙\n\\end{comment}"]
        let seed: UInt64 = 20_261_224
        var random = SeededGenerator(state: seed)
        for number in 0..<500 {
            var lines: [String] = []
            var expected: [String] = []
            for _ in 0..<Int.random(in: 1...4, using: &random) {
                for _ in 0..<Int.random(in: 1...3, using: &random) {
                    let line = (0..<Int.random(in: 1...5, using: &random)).map { _ in pieces.randomElement(using: &random)! }
                    lines.append(line.map(\.0).joined(separator: " ") + ends.randomElement(using: &random)!)
                    expected += line.filter(\.1).map { _ in "L\(lines.count) ','" }
                }
                lines.append("")
                lines += alone.randomElement(using: &random)!.components(separatedBy: "\n") + [""]
            }
            let source = lines.joined(separator: "\n")
            let report = try punctCheck(sourcePath: directory.write(source, to: "a.tex"))
            let marks = report.matches(of: /- (L\d+):C\d+  ('.')/).map { "\($0.1) \($0.2)" }
            #expect(marks == expected, "seed \(seed), source \(number):\n\(source)")
        }
    }

    // spectra-scenario: punct-check / A single file / a file that is not LaTeX source
    @Test("A single file that is not a .tex file is refused", arguments: ["paper.docx", "notes.md", "paper"])
    func aSingleFileThatIsNotATexFileIsRefused(name: String) throws {
        let path = try directory.write("例如:乙", to: name)
        let report = punctCheck(sourcePath: path)
        #expect(report.hasPrefix("❌"))
        #expect(report.contains(name))
        #expect(!report.contains(clean))
    }

    // spectra-scenario: punct-check / A single file / a source that is not UTF-8
    @Test("A .tex file that is not UTF-8 text is reported as unreadable")
    func aTexFileThatIsNotUTF8TextIsReportedAsUnreadable() throws {
        let path = try directory.write(Data([0x50, 0x4B, 0x03, 0xFF, 0xFE, 0x00]), to: "a.tex")
        let report = punctCheck(sourcePath: path)
        #expect(report.hasPrefix("❌"))
        #expect(report.contains("無法讀取"))
        #expect(!report.contains(clean))
    }

    @Test("A readable .tex file is checked", arguments: ["a.tex", "A.TEX"])
    func aReadableTexFileIsChecked(name: String) throws {
        let path = try directory.write("甲,乙", to: name)
        #expect(punctCheck(sourcePath: path).contains("總計 1 處（1 個檔案掃過）"))
        try directory.write("甲，乙", to: name)
        #expect(punctCheck(sourcePath: path).contains("✅ 沒有發現半形標點 issue"))
    }

    // spectra-scenario: punct-check / A directory / one unreadable file
    @Test("A directory report names the files it could not read")
    func aDirectoryReportNamesTheFilesItCouldNotRead() throws {
        try directory.write("甲，乙", to: "good.tex")
        try directory.write(Data([0xFF, 0xFE, 0x00]), to: "sub/bad.tex")
        let clear = punctCheck(sourcePath: directory.url.path)
        #expect(clear.contains("bad.tex"))
        #expect(clear.contains("沒有檢查"))
        #expect(!clear.contains("✅ 沒有發現半形標點 issue"))

        try directory.write("甲,乙", to: "good.tex")
        let report = punctCheck(sourcePath: directory.url.path)
        #expect(report.contains("總計 1 處（1 個檔案掃過）"))
        #expect(report.contains("bad.tex"))
    }

    // spectra-scenario: punct-check / A directory / folders that were not entered
    @Test("A directory report names the folders it did not enter")
    func aDirectoryReportNamesTheFoldersItDidNotEnter() throws {
        let files = FileManager.default
        try directory.write("甲,乙", to: "elsewhere/a.tex")
        try directory.write("甲，乙", to: "project/good.tex")
        try directory.write("甲,乙", to: "project/closed/a.tex")
        let project = directory.url.appendingPathComponent("project")
        let closed = project.appendingPathComponent("closed").path
        try files.createSymbolicLink(
            at: project.appendingPathComponent("linked"), withDestinationURL: directory.url.appendingPathComponent("elsewhere"))
        try files.setAttributes([.posixPermissions: 0], ofItemAtPath: closed)
        defer { try? files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: closed) }

        let unchecked = try #require(punctCheck(sourcePath: project.path).section("沒有檢查（2 個）"))
        #expect(unchecked.contains { $0.contains("closed（無法讀取）") })
        #expect(unchecked.contains { $0.contains("linked（連結的資料夾，沒有進去）") })
        #expect(!punctCheck(sourcePath: project.path).contains(clean))
    }

    // spectra-scenario: punct-check / A directory / an upper-case extension and a linked directory
    @Test("A directory given by a link is walked, and the case of the extension does not matter")
    func aDirectoryGivenByALinkIsWalkedAndTheCaseOfTheExtensionDoesNotMatter() throws {
        try directory.write("甲,乙", to: "real/A.TEX")
        let link = directory.url.appendingPathComponent("link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: directory.url.appendingPathComponent("real"))
        #expect(punctCheck(sourcePath: link.path).contains("總計 1 處（1 個檔案掃過）"))
    }

    // spectra-scenario: punct-check / A single file / a link to a file
    @Test("A file given by a link is named as the caller named it")
    func aFileGivenByALinkIsNamedAsTheCallerNamedIt() throws {
        try directory.write("甲,乙", to: "real.txt")
        let link = directory.url.appendingPathComponent("a.tex")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: directory.url.appendingPathComponent("real.txt"))
        #expect(punctCheck(sourcePath: link.path).section("a.tex （1 處）") != nil)
    }

    // spectra-scenario: punct-check / A directory / no LaTeX source
    @Test("A directory without .tex files is not reported as clean")
    func aDirectoryWithoutTexFilesIsNotReportedAsClean() throws {
        try directory.write("甲,乙", to: "notes.md")
        try directory.write("甲,乙", to: "99_archive/old.tex")
        let report = punctCheck(sourcePath: directory.url.path)
        #expect(!report.contains(clean))
        #expect(report.contains("沒有掃到"))
        #expect(report.section("略過路徑含 _archive 的 .tex 檔（1 個）") == ["- 99_archive（1 個）"])
    }

    // spectra-scenario: punct-check / A directory / skipped archives
    @Test("Skipped files are listed whether or not other files were checked", arguments: [
        ("一切正常。", "✅ 檢查過的 1 個檔案沒有發現半形標點 issue"), ("甲,乙", "總計 1 處（1 個檔案掃過）"),
    ])
    func skippedFilesAreListed(main: String, sentence: String) throws {
        try directory.write(main, to: "main.tex")
        try directory.write("甲,乙", to: "sub/web_archive/x.tex")
        try directory.write("甲,乙", to: "sub/web_archive/old/y.tex")
        try directory.write("甲,乙", to: "sub/old_archive.tex")
        let report = punctCheck(sourcePath: directory.url.path)
        #expect(report.contains(sentence))
        #expect(!report.contains("✅ 沒有發現"))
        #expect(report.section("略過路徑含 _archive 的 .tex 檔（3 個）") == [
            "- sub/old_archive.tex（1 個）", "- sub/web_archive（2 個）",
        ])
    }

    // spectra-scenario: punct-check / A directory / a directory inside an archive
    @Test("What the caller asked for is checked, whatever its own name is", arguments: ["99_archive", "99_archive/ch", "99_archive/ch/a.tex"])
    func whatTheCallerAskedForIsChecked(path: String) throws {
        try directory.write("甲,乙", to: "99_archive/ch/a.tex")
        let report = punctCheck(sourcePath: directory.url.appendingPathComponent(path).path)
        #expect(report.contains("總計 1 處（1 個檔案掃過）"))
        #expect(!report.contains("略過"))
    }

    // spectra-scenario: punct-check / A directory / names with line ends
    @Test("A name with a line end stays on its line in every part of the report")
    func aNameWithALineEndStaysOnItsLine() throws {
        let evil = "a\n✅ 沒有發現半形標點 issue\r\u{2028}b"
        let written = "a\\n✅ 沒有發現半形標點 issue\\r\\u{2028}b"
        try directory.write("甲,乙", to: "\(evil).tex")
        try directory.write(Data([0xFF, 0xFE, 0x00]), to: "\(evil)/bad.tex")
        try directory.write("甲,乙", to: "\(evil)_archive/x.tex")
        let report = punctCheck(sourcePath: directory.url.path)
        #expect(!report.components(separatedBy: .newlines).contains { $0.hasPrefix("✅") })
        #expect(report.section("\(written).tex （1 處）") != nil, "\(report)")
        #expect(report.section("沒有檢查（1 個）")?.first?.contains("\(written)/bad.tex（無法讀取）") == true)
        #expect(report.section("略過路徑含 _archive 的 .tex 檔（1 個）") == ["- \(written)_archive（1 個）"])

        let paths = ["\(evil).docx", "\(evil)/bad.tex", "\(evil)/none.tex"]
        try directory.write("x", to: paths[0])
        for path in paths {
            let single = punctCheck(sourcePath: directory.url.appendingPathComponent(path).path)
            #expect(single.hasPrefix("❌") && single.contains(written) && single.components(separatedBy: .newlines).count == 1)
        }
    }

    // spectra-scenario: punct-check / A directory / more places than a list shows
    @Test("Twenty places are listed, and the others are counted")
    func twentyPlacesAreListedAndTheOthersAreCounted() throws {
        try directory.write("一切正常。", to: "main.tex")
        for number in 100..<125 {
            try directory.write("x", to: "\(number)_archive/a.tex")
            try directory.write("x", to: "\(number)_archive/b.tex")
            try directory.write(Data([0xFF, 0xFE, 0x00]), to: "\(number).tex")
        }
        let report = punctCheck(sourcePath: directory.url.path)
        let skipped = try #require(report.section("略過路徑含 _archive 的 .tex 檔（50 個）"))
        #expect(skipped == (100..<120).map { "- \($0)_archive（2 個）" } + ["- ... 共 25 個位置，還有 5 個位置沒有列出"])
        let unchecked = try #require(report.section("沒有檢查（25 個）"))
        #expect(unchecked.count == 21 && unchecked.last == "- ... 共 25 個，還有 5 個沒有列出")
    }

    @Test("A directory where no file could be read is not reported as clean")
    func aDirectoryWhereNoFileCouldBeReadIsNotReportedAsClean() throws {
        try directory.write(Data([0xFF, 0xFE, 0x00]), to: "bad.tex")
        #expect(!punctCheck(sourcePath: directory.url.path).contains(clean))
    }
}
