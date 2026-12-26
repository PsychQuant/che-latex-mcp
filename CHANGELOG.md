# Changelog

All notable changes to che-latex-mcp will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.7.0] - 2026-12-26

### Added

- 支援 MCP 2026-07-28，舊版本照常可用。

### Changed

- **需要 macOS 15 以上**，因為 swift-sdk 1.0 要求它。macOS 14 請留在 0.6.0。
- 閒置時不再每 10 毫秒醒來一次。以前每個開著的 session 都有一個在醒。
- 以 `data:` 開頭並含逗號的文字會照原樣收到。以前 MCP 函式庫會把它當成二進位資料。
- 改用 swift-sdk 1.x（經由 [che-mcp-kit-swift](https://github.com/PsychQuant/che-mcp-kit-swift)）。從原始碼建置需要 Swift 6.2.3。

## [0.6.0] - 2026-12-26

這一版修正檢查工具的報告：寫錯的頁碼範圍、讀不到的檔案、要密碼的 PDF，都會寫明沒有檢查與原因，不再回報成沒有問題，也不再讓 server 結束。報告的文字、會檢查哪些檔案、會列出哪些頁都有改變。

### Fixed

- `punct_check` 不再把沒有檢查的內容回報成「沒有發現」（#1）：
  - 單檔模式只收 `.tex`（不分大小寫）；其他檔案、讀不到或不是 UTF-8 的檔案回報 ❌。目錄模式列出讀不到的檔案、讀不到或以符號連結指到的資料夾；一個 `.tex` 都沒掃到時明說。
  - `\$` 不再切換數學模式；沒有成對的數學記號或環境不隱藏任何內容，也影響不到別的段落。
  - 跳過 `\(…\)`、`\[…\]`、`$$…$$`、`equation` 類環境、行尾 `%` 註解、`comment` 環境、`\,` 這類控制符號，以及 `\url`、`\href` 等命令的網址。`\verb`、`\lstinline`、`\mintinline` 等逐字指令裡的 `%` 不是註解。
  - CRLF 檔案的行號不再多算一倍。
  - 給目錄時有略過的檔案（底下路徑含 `_archive`），報告一律寫出總數與位置，不再只在一個檔都沒掃到時才說；有略過時，沒有發現問題的那一句改成「檢查過的 N 個檔案…」（#5）。
  - 只看給的目錄底下的路徑：目錄本身在 `99_archive` 這類資料夾裡時，不再整個略過（#5）。
  - 沒有檢查與略過的清單各最多列 20 個，並寫出總數與還有幾個沒有列出（#14）。
  - 檔案與資料夾的名稱在報告裡只佔一行，換行與控制字元寫成 `\n` 這類跳脫（#14）。

- `detect_layout_issues` 的 widow heading 改看頁底（#2）：
  - 扣掉頁首、頁尾與頁碼之後，最後一行是標題（字級比內文大，或整行粗體）就報，並印出標題。
  - 判斷不了的頁面另列「無法判斷」並寫原因，不當成沒有問題。
  - 粗體或大字、開頭是項目記號（如 `▶`、`■`）的行列為無法判斷：可能是清單項目，也可能是標題。
  - 標題下面接著圖或表的頁面沒有檢查；頁底若是表格的粗體列或圖裡的粗體字，會被報成標題。每一份報告都會寫明。
  - 原本的「首 block ≤ 8 字」改列為「頁首短行」，不再叫 widow heading；`get_page_metrics` 的提示一併改名。兩者都先扣掉頁首再看第一行。
  - `page_range` 不從第 1 頁開始時，以及文件的最後一頁，都會檢查。

- `page_range` 寫錯時不再讓 server 結束，也不再回報成「沒有發現」（#3）。`detect_layout_issues`、`find_overlaps`、`preview_range`、`compare_pdfs`、`compile_diff` 都適用：
  - 起頁比終頁大、超出頁數、不是頁碼的那幾段，報告會列出來並寫原因；其他段照常處理。超出頁數的範圍仍會處理 PDF 裡有的頁，例如 5 頁的 PDF 寫 `4-90` 會處理第 4、5 頁。
  - 寫成數字或陣列時照頁碼讀，不再被忽略；其他不是文字的值會回報寫錯（#12）。
  - 頁碼只收 0 到 9；頁碼與段落前後的空白、換行都沒有意義。頁碼再大也能分辨起頁是不是比終頁大（#12）。
  - 列出的每一段只佔一行，最多列 20 段，並寫出總數與還有幾段沒有列出（#12）。
  - 很多段寫到同樣的頁時，讀取的時間不再隨頁數增加（#12）。
  - 一頁都沒有對到時回報 ❌，不顯示 ✅，也不建立輸出資料夾。
  - 有幾段沒有照寫的檢查時，沒有發現問題的那一句改成「檢查過的頁面…」。
  - 要密碼才能開啟的 PDF 回報 ❌ 與原因；原本會讓 server 結束，或回報成沒有問題。

### 已知問題

- 頁尾留白從頁面最下面的一行量起，有頁碼的頁面會量到頁碼，所以正文很短的那一頁不會列在「頁尾大量留白」。`get_page_metrics` 的「末 block 距離頁底」也是（#4）。
- 頁面的寬或高極大（例如 40 位數）時，`get_page_metrics`、`extract_blocks`、`get_document_info`、`preview_page`、`preview_range`、`compare_pdfs` 會讓 server 結束；`preview_range` 的 `scale` 極大時也是。一般的 PDF 不會碰到（#16）。
- 兩個 PDF 的同一頁大小不同，或畫不出圖時，`compare_pdfs` 會略過那一頁，報告看起來像沒有差異（#11）。
- 旋轉的頁面（例如 `pdflscape` 的橫頁）畫出來少一部分，`compare_pdfs` 看不到那裡的改動（#18）。
- 頁面下緣的座標不是 0 時，「距離頁底」不正確；其他讀 PDF 的小問題也記在 #19。
- `punct_check` 不檢查假名旁邊的標點（#6）；寫滿的一頁也會報成整頁留白（#7）；`find_overlaps` 會把一些正常的數學式報成字疊（#8）。
- 傳給工具的 JSON 參數過深時 server 會結束，數字大到讀不出來時沒有回應（#21）。

### Internal

- 新增 test target，用 `swift test` 執行；測試用的 .tex 與 PDF 都由測試自己產生。
- 發布的執行檔不再含有建置電腦的路徑；`make release-signed` 在簽章前後各檢查一次，並確認同時有 arm64 與 x86_64、不需要舊版 macOS 沒有的函式庫。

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
