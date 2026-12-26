# che-latex-mcp

LaTeX 專案管理 MCP Server（Swift 版本），讓 AI agent 能完整地編譯、視覺化、分析、偵測 LaTeX 專案。

## 為什麼需要這個

AI 改 LaTeX 的 painful loop 是：改 source → bash compile → python render PNG → Read PNG → 視覺判斷。
每次 ~15 秒、~3-4 個 tool call、且無法 attribute「我改了 X 是否影響到 Y 頁」。

這個 MCP server 把整條 feedback loop 壓縮成單一 tool call，並把人眼會抓的視覺 bug（widow heading、字疊、留白過多、字型缺字）變成 explicit detector。

## 功能（17 個 tool）

### 編譯與診斷

| Tool | 功能 |
|------|------|
| `compile_latex` | 編譯 LaTeX 專案（xelatex / pdflatex / lualatex） |
| `compile_chunk` | 編譯 LaTeX 片段（standalone class）→ 單頁 PDF + PNG，用於預覽 vocabbox / tikz / 公式 |
| `check_errors` | 檢查 .log 中的錯誤與警告 |
| `fonts_check` | 從 .log 抽取 `Missing character` 警告（字型缺字偵測） |
| `box_warnings` | 從 .log 抽取 Overfull / Underfull box 警告 |
| `get_document_info` | 文件基本資訊（頁數、章節數、使用套件） |
| `find_pagebreaks` | 從 .log 分析換頁發生位置 |
| `analyze_pages` | 從 .toc 讀章節對應頁碼 |

### 視覺驗證

| Tool | 功能 |
|------|------|
| `preview_page` | 將 PDF 單頁轉為 PNG |
| `preview_range` | 批次將多頁轉為 PNG（指定 range） |
| `get_page_content` | 取得 PDF 特定頁面的文字內容 |
| `compare_pdfs` | 比較兩個 PDF，找視覺差異頁面 + 輸出 diff PNG（紅色高亮變動區） |

### 排版偵測

| Tool | 功能 |
|------|------|
| `get_page_metrics` | 單頁的 layout 數據：尺寸、留白比例、block 數、頁首短行 |
| `extract_blocks` | 抽取頁面所有 text block（bbox + text + char count） |
| `find_overlaps` | 偵測 block bbox 重疊（字疊／box 重疊 bug） |
| `detect_layout_issues` | 綜合偵測：留在頁底的標題（widow heading）、頁首短行、整頁留白、頁尾留白、block 重疊 |
| `punct_check` | 掃 .tex source 找半形標點夾在 CJK 中間（`,;:?!()`）；不檢查註解、數學式與網址，不是 .tex 或讀不到的檔案會回報沒有檢查；給目錄時略過底下路徑含 `_archive` 的檔案，並在報告列出。沒有檢查與略過的清單各最多列 20 個，並寫出總數 |

`detect_layout_issues` 看每頁扣掉頁首、頁尾與頁碼之後的最後一行。字級比內文大，或整行粗體，就是標題。**標題下面接著圖或表的頁面沒有檢查**：最後一行是圖說、表格的列或圖裡的文字，看不出後面有沒有內文。報告的最後一行也會寫這件事。

下列情形判斷不了，會列出頁碼與原因，請看 PDF：

- 字型不在這台機器上，看不出粗細（LaTeX 預設字型的同字級粗體標題常是這樣）
- 最後一行只有一部分是粗體，例如含數學式的粗體標題
- 粗體或大字，而開頭是項目記號的行，例如 `▶ 項目` 與 `■研究目的`：可能是清單項目，也可能是標題
- 最後一行像標題，下面還有小字、圖形或底色
- 排滿整行的大字或粗體
- 文件的內文有兩種字級，而最後一行用的是較大的那一種
- 前後幾頁在同一個高度有同樣的一行
- 整頁沒有內文、只有圖形，或頁面旋轉過

下列情形不會提醒：

- 雙欄版面只看整頁最下面一行，看不到較高那一欄的欄底
- 用描邊做出來的假粗體（如 xeCJK 的 `AutoFakeBold`）若與內文同字級，看不出是標題
- 以句號、逗號、冒號或分號結尾的行、圖表說明（以「圖 1」「Table 2」這類文字開頭的行），以及比內文小的字，一律不當成標題
- 看不出粗細、只有一部分是粗體，或別處的內文也用的較大字級，這樣的一行排滿整行時當成內文
- 以 `•`、`·`、`∗`、`▶`，或 `*`、`-`、`–`、`—` 加空格開頭、與內文同字級的行，看不出粗細或只有一部分是粗體時當成清單項目
- 前後幾頁在同一個高度有同樣的一行，而那一行看不出粗細：當成頁尾
- 沒有頁碼的文件裡，前後幾頁重複的最後一行會當成頁尾，與它同一個高度的最後一行也是

下列情形會被報成標題，因為從 PDF 分不出來：

- 表格在頁底，最後一列是粗體或大字，例如合計列。粗體只看文字、不看數字，所以只有「合計」兩個字是粗體也算；其他只有一部分是粗體的列，列為無法判斷。報告的最後一行也會寫這件事
- 頁底的圖沒有說明文字，而圖裡最後一行是粗體或大字
- 粗體或大字的清單項目，以編號（`1.`、`(a)`）開頭，或記號在 PDF 裡沒有對應的文字（beamer 的方塊與球形記號、LuaLaTeX 排的 `▶`）

項目記號指下列 Unicode 區段裡的字元：箭頭（U+2190–21FF、27F0–27FF、2900–297F、2B00–2BFF）、幾何圖形（25A0–25FF）、雜項符號（2600–26FF）、裝飾符號（2700–27BF，圈起來的數字除外）、雜項數學符號 B（2980–29FF）、表情符號（1F300–1FAFF），另加 `•`、`‣`、`⁃`、`·`、`・`、`※`、`»`、U+20DD、`∗`、`∘`、`∙`、`⊕`–`⊙`、`⊲`–`⊵`、`⋄`–`⋆`。`*` 與 `-`、`–`、`—`、`－`、`−` 後面有空格時才算。

整本掃描要讀每一頁的字型，幾百頁的文件可能要十幾秒以上；改完一部分只想看那幾頁時，用 `page_range`。

`page_range` 寫頁碼或「起頁-終頁」，用逗號分開，例如 `1-10` 或 `5,7,9-12`。`detect_layout_issues`、`find_overlaps`、`preview_range`、`compare_pdfs`、`compile_diff` 的讀法相同：寫錯的、起頁比終頁大的、超出頁數的那幾段，報告會列出來並寫原因（最多列 20 段，並寫出總數），其他段照常處理。超出頁數的範圍仍會處理 PDF 裡有的頁：5 頁的 PDF 寫 `4-90`，會處理第 4、5 頁。寫成數字或陣列也可以，例如 `3` 或 `[1, "5-7"]`；其他不是文字的值會回報寫錯。一頁都沒有對到，或 PDF 要密碼才能開啟時，回報 ❌ 與原因。

頁面的尺寸、座標與比例都照整張紙（`MediaBox`）算，不照裁切框（`CropBox`）。裁切框外的文字讀不到，那裡的文字與圖形都不算在內。所以有裁切框的頁面，留白比例與「距離頁底」會和看到的不同。

頁面的寬或高是 0，或頁面的邊離原點超過 10,000,000 pt（約 3.5 公里）時，`get_page_metrics`、`extract_blocks`、`find_overlaps`、`detect_layout_issues` 不檢查那一頁，`preview_page`、`preview_range`、`compare_pdfs`、`compile_diff` 不輸出、不比較那一頁；報告寫出原因，其他頁照常處理。要輸出的圖不到 1 像素、像素比 28,800 × 28,800（PDF 最大的頁面放大 2 倍）還多，或有一邊超過 200,000 像素時也一樣，`compile_chunk` 則只留下 PDF。`preview_range` 可以把 `scale` 調小。

`compare_pdfs` 遇到兩邊尺寸不同的頁面時，列為有差異並寫出兩個尺寸，不逐像素比較。

`comment` 環境的 `\begin{comment}` 要是那一行的第一個內容才會略過。寫在巨集或環境定義裡的不略過；認得的定義指令是 `\def` 一類、`\newcommand`、`\newenvironment`、`\NewDocumentCommand`、`\NewDocumentEnvironment` 與它們的 `renew`、`provide`、`Declare` 寫法，以及 etoolbox 的 `\newrobustcmd`、`\AtBeginEnvironment` 一類。

`punct_check` 認得的逐字指令是 `\verb`、`\Verb`、`\spverb`、`\lstinline`、`\mintinline`、`\mint`，以及 `verbatim`、`lstlisting`、`minted` 這類環境。`\url`、`\nolinkurl`、`\path` 的網址只認大括號或兩條直線中間的內容，所以 TikZ 的 `\path` 照一般文字檢查。文件自己定義的逐字指令與環境照一般 LaTeX 讀，裡面的 `%` 會被當成註解。

## 系統需求

- macOS 14+
- Swift 6.0+（Xcode 16+）
- TeX Live 或 MacTeX（編譯功能需要）

## 編譯

```bash
git clone https://github.com/kiki830621/che-latex-mcp.git
cd che-latex-mcp
swift build
```

## 註冊到 Claude Code

```bash
claude mcp add che-latex-mcp "/path/to/che-latex-mcp/.build/debug/che-latex-mcp"
```

## 使用範例

### 基本編譯

```
compile_latex("/path/to/project", "main", "xelatex", true)
check_errors("/path/to/project", "main", true)
get_document_info("/path/to/project", "main")
```

### 視覺驗證（最常用的新工具）

```
# 改動前先 snapshot baseline PDF
cp /project/main.pdf /tmp/baseline.pdf
# 改完後跑 compare
compare_pdfs("/tmp/baseline.pdf", "/project/main.pdf", null, "/tmp/diff", true)
# → 回傳：哪幾頁有差異 + 每頁 diff PNG path（紅色高亮變動區）

# 批次截圖（review 一整章）
preview_range("/project/main.pdf", "80-95", "/tmp/preview", 2.0)

# 預覽 vocabbox 片段（不必編整本）
compile_chunk("\\begin{vocabbox}{XXX}...\\end{vocabbox}", "/project/preamble.tex", "/tmp/test", "xelatex")
```

### 排版偵測（自動 audit）

```
# 整本掃 layout 問題
detect_layout_issues("/project/main.pdf", null)
# → 報告留在頁底的標題 / 頁首短行 / 整頁留白 / block 重疊

# 偵測字疊
find_overlaps("/project/main.pdf", "44-50", 4.0)

# 字型缺字
fonts_check("/project", "main")

# 標點符號
punct_check("/project/ch04_信度/ch04.tex")
```

### 結構化資料（不必看 PNG）

```
# 看頁面 layout 指標 → JSON-like 數據比看 PNG 透明
get_page_metrics("/project/main.pdf", 187)
# → 留白 78% / 末 block 在 25% 高度 → 提示「過度 \clearpage」

# 抽 block bbox + text
extract_blocks("/project/main.pdf", 50)
# → 每個 block 的 x/y/w/h/字數，table 格式
```

## 設計哲學

1. **降低視覺驗證成本**：AI 不必走 bash → PyMuPDF → PNG → Read 那條 loop，單一 tool call 拿到視覺結果或結構化數據
2. **數據優先**：能用 metrics 表達的就不要回傳 PNG（節省 context window）
3. **explicit detector > implicit「眼睛掃」**：把人類校稿會抓的 pattern 寫成 algorithm
4. **可組合**：每個 tool 單純，可以拼成完整工作流（compile_diff = compile + compare_pdfs）

## License

MIT
