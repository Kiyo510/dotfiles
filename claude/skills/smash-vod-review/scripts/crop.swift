// 保存したコマ（ocr の OUTDIR）から同じ範囲を切り抜いて並べる。結果画面の数字を見比べるときに使う。
// usage: crop OUT.jpg COLS X0 X1 Y0 Y1 FILES...   （X・Y は画面左上を 0 とする比率）
import AppKit

let a = CommandLine.arguments
guard a.count >= 8, let cols = Int(a[2]), let x0 = Double(a[3]), let x1 = Double(a[4]),
      let y0 = Double(a[5]), let y1 = Double(a[6]) else {
  FileHandle.standardError.write("usage: crop OUT.jpg COLS X0 X1 Y0 Y1 FILES...\n".data(using: .utf8)!); exit(2)
}
let files = Array(a[7...])
guard let first = NSImage(contentsOfFile: files[0]) else { exit(1) }
let W = first.size.width, H = first.size.height, cw = W * (x1 - x0), ch = H * (y1 - y0)
let rows = Int(ceil(Double(files.count) / Double(cols)))
let img = NSImage(size: NSSize(width: cw * Double(cols), height: ch * Double(rows)))
img.lockFocus()
for (i, f) in files.enumerated() {
  let dst = NSRect(x: Double(i % cols) * cw, y: Double(rows - 1 - i / cols) * ch, width: cw, height: ch)
  NSImage(contentsOfFile: f)?.draw(in: dst, from: NSRect(x: W * x0, y: H * (1 - y1), width: cw, height: ch), operation: .copy, fraction: 1)
  (((f as NSString).lastPathComponent as NSString).deletingPathExtension as NSString).draw(at: NSPoint(x: dst.minX + 4, y: dst.maxY - 24),
    withAttributes: [.font: NSFont.boldSystemFont(ofSize: 20), .foregroundColor: NSColor.yellow, .backgroundColor: NSColor.black])
}
img.unlockFocus()
try NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .jpeg, properties: [.compressionFactor: 0.8])!
  .write(to: URL(fileURLWithPath: a[1]))
