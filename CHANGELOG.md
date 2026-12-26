# Changelog

All notable changes to che-latex-mcp will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- `punct_check` 不再把沒有檢查的內容回報成「沒有發現」（#1）：
  - 單檔模式只收 `.tex`（不分大小寫）；其他檔案、讀不到或不是 UTF-8 的檔案回報 ❌。目錄模式列出讀不到的檔案、讀不到或以符號連結指到的資料夾；一個 `.tex` 都沒掃到時明說。
  - `\$` 不再切換數學模式；沒有成對的數學記號或環境不隱藏任何內容，也影響不到別的段落。
  - 跳過 `\(…\)`、`\[…\]`、`$$…$$`、`equation` 類環境、行尾 `%` 註解、`comment` 環境、`\,` 這類控制符號，以及 `\url`、`\href` 等命令的網址。`\verb`、`\lstinline`、`\mintinline` 等逐字指令裡的 `%` 不是註解。
  - CRLF 檔案的行號不再多算一倍。
  - 給目錄時略過的檔案（底下路徑含 `_archive`）一律列在報告裡，不再只在一個檔都沒掃到時才說；有略過時，沒有發現問題的那一句改成「檢查過的 N 個檔案…」（#5）。
  - 只看給的目錄底下的路徑：目錄本身在 `99_archive` 這類資料夾裡時，不再整個略過（#5）。

- `detect_layout_issues` 的 widow heading 改看頁底（#2）：
  - 扣掉頁首、頁尾與頁碼之後，最後一行是標題（字級比內文大，或整行粗體）就報，並印出標題。
  - 判斷不了的頁面另列「無法判斷」並寫原因，不當成沒有問題。
  - 粗體或大字、開頭是項目記號（如 `▶`、`■`）的行列為無法判斷：可能是清單項目，也可能是標題。
  - 標題下面接著圖或表的頁面沒有檢查；頁底若是表格的粗體列或圖裡的粗體字，會被報成標題。每一份報告都會寫明。
  - 原本的「首 block ≤ 8 字」改列為「頁首短行」，不再叫 widow heading；`get_page_metrics` 的提示一併改名。兩者都先扣掉頁首再看第一行。
  - `page_range` 不從第 1 頁開始時，以及文件的最後一頁，都會檢查。

- `page_range` 寫錯時不再讓 server 結束，也不再回報成「沒有發現」（#3）。`detect_layout_issues`、`find_overlaps`、`preview_range`、`compare_pdfs`、`compile_diff` 都適用：
  - 起頁比終頁大、超出頁數、不是頁碼的那幾段，報告會列出來並寫原因；其他段照常處理。
  - 一頁都沒有對到時回報 ❌，不顯示 ✅，也不建立輸出資料夾。
  - 有幾段沒有照寫的檢查時，沒有發現問題的那一句改成「檢查過的頁面…」。
  - 要密碼才能開啟的 PDF 回報 ❌ 與原因；原本會讓 server 結束，或回報成沒有問題。

- `detect_layout_issues` 與 `get_page_metrics` 的頁尾留白改從正文的最後一行量起，不再量到頁碼（#4）：
  - 有頁碼或頁尾的短頁，現在會列在「頁尾大量留白」。`get_page_metrics` 的「末 block 距離頁底」改名為「最後一行距離頁底」。「超過三行」數的是行，同一個高度的文字算一行。
  - 頁尾只在頁面最下面五分之一找，而且要和不是同一張投影片的頁面比；逐步加上內容的投影片與連續兩頁相同的頁面，內文與每一步都有的註腳不會被當成頁尾。分不清的情形寫在 README。
  - 最後一行下面還有圖形或底色時註明「不一定是空白」。
  - 旋轉過的頁面不量；頁面的左下角不在原點時，數字也正確。

### Internal

- 新增 test target，用 `swift test` 執行；測試用的 .tex 與 PDF 都由測試自己產生。

## [0.5.0] - 2026-05-18

### Added — Pillar 5: Annotation-driven workflow

通用的 PDF review 工作流支援。MCP 從 18 → 20 tools。

- `extract_annotations(pdf_path)` — 從 reviewed PDF 抽出所有 annotations（FreeText / Text / Note / Highlight），含 page + bbox + comment + surrounding text，JSON 結構化回傳
- `annotation_to_source(surrounding_text, source_dir)` — 給 annotation surrounding text，grep source 找對應 file:line 候選，支援 `exclude_dirs` / `file_extensions` caller-supplied 參數

設計原則：MCP 只做 **generic primitive**（抽 raw annotation + grep source），**不做 classification / verification**。專案特有的分類規則由 caller skill / script 處理。

### Fixed

- **Server `waitUntilCompleted()` 缺失（CRITICAL）**：v0.4.0 起 `LatexMCPApp.main()` 缺 `await server.waitUntilCompleted()`，stdio MCP server 在 `server.start()` return 後 process 立刻 exit，連 plugin 不穩。v0.5.0 修正

### Internal

- 新增 `Sources/che-latex-mcp/Pillar5Tools.swift`
- 擴充 `Helpers.swift`：`PDFAnnotationData` / `AnnotationExtractor` / `SourceLine` / `SourceIndex`（全 generic，無 project-specific 假設）
- `SourceIndex.load()` 接 caller-supplied `excludeDirs` + `fileExtensions`

## [0.4.0] - 2026-05-18

### Added — 11 個 visual / layout / source-check tools

- `compile_diff(git_ref)` — git worktree checkout + 編譯 + 跟當前 PDF 視覺 diff（一次 call 完成 baseline + compare）
- `compare_pdfs` — 兩 PDF 像素級 diff，紅色高亮變動 region
- `compile_chunk` — standalone class 編譯片段（vocabbox / tikz / 公式），不必編整本
- `preview_range` — 批次截多頁 PDF → PNG
- `get_page_metrics` — 單頁 layout 數據（留白比例、block 數、widow 風險）
- `extract_blocks` — 抽頁面所有 text block（bbox + text + 字數）
- `find_overlaps` — block 重疊偵測（字疊 / box 重疊 bug）
- `detect_layout_issues` — 綜合 audit：widow / empty page / overlap
- `fonts_check` — `.log` 字型缺字偵測
- `box_warnings` — `.log` overfull / underfull box
- `punct_check` — 半形標點夾在 CJK 中間（source-level，CJK 上下文偵測）

### Changed

- swift-sdk 0.10.0 → 0.12.1（Swift 6 strict concurrency 修正）
- `main.swift` rename → `LatexMCPApp.swift`（為了 @main 屬性）
- 拆 `Helpers.swift` + `NewTools.swift` modules

### Internal

- 加 `Makefile` 含 `release-signed` / `release-github` 等 targets，跟 che-mcps/ umbrella 其他 repo 對齊

## [0.3.0] - 2026-05-01

### Added

- 初始 7 個基本 tool（compile_latex / check_errors / get_document_info / analyze_pages / get_page_content / find_pagebreaks / preview_page）

## [0.2.0] - 2026-04-15

### Added

- 編譯和錯誤檢查功能初版
