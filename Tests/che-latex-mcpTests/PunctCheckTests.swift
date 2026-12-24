import Foundation
import Testing
@testable import che_latex_mcp

/// The lines `SourceCheck` reports, as "line:found".
private func found(_ source: String) -> [String] {
    SourceCheck.halfwidthPunctuation(in: source).map { "\($0.line):\($0.found)" }
}

struct PunctScanTests {
    @Test(arguments: [
        ("例如:乙", ["1::"]),
        ("甲,乙", ["1:,"]),
        ("甲,乙 $a,b$ 丙;丁", ["1:,", "1:;"]),
        ("(甲) 乙", []),
    ])
    func `Half-width punctuation next to CJK text is reported`(source: String, expected: [String]) {
        #expect(found(source) == expected)
    }

    // spectra-scenario: punct-check / Marks that open nothing / an escaped dollar sign
    @Test(arguments: [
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
    func `Nothing before a line hides it`(source: String) {
        #expect(found(source).last?.hasSuffix("::") == true)
    }

    // spectra-scenario: punct-check / Text that is skipped / display mathematics and a comment at the end of a line
    @Test(arguments: [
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
        "甲\\,乙\\;丙",
    ])
    func `Mathematics, comments and URLs are not checked`(source: String) {
        #expect(found(source) == [])
    }

    // spectra-scenario: punct-check / Text that is skipped / text after skipped text
    @Test(arguments: [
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
    func `The text after what is skipped is still checked`(source: String, expected: [String]) {
        #expect(found(source) == expected)
    }

    @Test
    func `Line and column refer to the source, also with CRLF`() {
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

    // spectra-scenario: punct-check / A single file / a file that is not LaTeX source
    @Test(arguments: ["paper.docx", "notes.md", "paper"])
    func `A single file that is not a .tex file is refused`(name: String) throws {
        let path = try directory.write("例如:乙", to: name)
        let report = punctCheck(sourcePath: path)
        #expect(report.hasPrefix("❌"))
        #expect(report.contains(name))
        #expect(!report.contains(clean))
    }

    // spectra-scenario: punct-check / A single file / a source that is not UTF-8
    @Test
    func `A .tex file that is not UTF-8 text is reported as unreadable`() throws {
        let path = try directory.write(Data([0x50, 0x4B, 0x03, 0xFF, 0xFE, 0x00]), to: "a.tex")
        let report = punctCheck(sourcePath: path)
        #expect(report.hasPrefix("❌"))
        #expect(report.contains("無法讀取"))
        #expect(!report.contains(clean))
    }

    @Test(arguments: ["a.tex", "A.TEX"])
    func `A readable .tex file is checked`(name: String) throws {
        let path = try directory.write("甲,乙", to: name)
        #expect(punctCheck(sourcePath: path).contains("總計 1 處（1 個檔案掃過）"))
        try directory.write("甲，乙", to: name)
        #expect(punctCheck(sourcePath: path).contains("✅ 沒有發現半形標點 issue"))
    }

    // spectra-scenario: punct-check / A directory / one unreadable file
    @Test
    func `A directory report names the files it could not read`() throws {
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

    // spectra-scenario: punct-check / A directory / no LaTeX source
    @Test
    func `A directory without .tex files is not reported as clean`() throws {
        try directory.write("甲,乙", to: "notes.md")
        try directory.write("甲,乙", to: "99_archive/old.tex")
        let report = punctCheck(sourcePath: directory.url.path)
        #expect(!report.contains(clean))
        #expect(report.contains("沒有掃到"))
        #expect(report.contains("_archive"))
    }

    @Test
    func `A directory where no file could be read is not reported as clean`() throws {
        try directory.write(Data([0xFF, 0xFE, 0x00]), to: "bad.tex")
        #expect(!punctCheck(sourcePath: directory.url.path).contains(clean))
    }
}
