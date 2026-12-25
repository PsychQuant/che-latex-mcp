import Foundation
import PDFKit

extension PDFPage {
    /// Why the size of this page cannot be used, or nil when it can. The sizes in a PDF are free text, and a number too
    /// large for `Int` ends the program, so every tool that turns a size into an `Int` asks here first.
    var sizeProblem: String? {
        let box = bounds(for: .mediaBox)
        // PDFKit gives this size also when the two corners are too far away to be told apart.
        guard box.width > 0, box.height > 0 else { return "頁面的寬或高是 0" }
        // About 3.5 km, far above the size of any page.
        let limit: CGFloat = 10_000_000
        guard [box.minX, box.minY, box.maxX, box.maxY].allSatisfy({ abs($0) <= limit }) else {
            return "頁面尺寸不合理（\(String(format: "%g × %g", box.width, box.height)) pt）"
        }
        return nil
    }

    /// Why no image of this page can be made at `scale`, or nil when one can.
    func drawingProblem(scale: CGFloat) -> String? {
        if let sizeProblem { return sizeProblem }
        let box = bounds(for: .mediaBox)
        let width = box.width * scale, height = box.height * scale
        guard width >= 1, height >= 1 else { return "輸出的圖不到 1 像素" }
        // The largest page of the PDF format, 14,400 points on each side, at the usual scale of 2: about 3.3 GB.
        guard width * height <= 28_800 * 28_800 else {
            return "輸出的圖太大（\(String(format: "%g × %g", width, height)) 像素）"
        }
        return nil
    }
}
