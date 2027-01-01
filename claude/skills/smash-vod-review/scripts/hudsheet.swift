// 画面下のダメージ表示の帯だけを等間隔で切り出し、再生位置（秒）のラベルを付けて 4 列に並べる。
// ％の動き（増え方・0 に戻った所）を目で追うための画像。1 試合を STEP 2 で作ると 1 枚に収まる。
// ％の数字は斜体で縁取りがあり、Vision の OCR では 2 割ほどのコマしか読めないので、OCR せずに目で読む。
// usage: hudsheet VIDEO OUT.jpg START END STEP [Y0=0.80] [Y1=0.95] [X0=0.15] [X1=0.80]
//   （画面左上を 0 とする比率。既定は 1 対 1 の表示位置。4 人対戦などでは X を広げる）
import AVFoundation
import AppKit

let a = CommandLine.arguments
guard a.count >= 6, let s = Double(a[3]), let e = Double(a[4]), let st = Double(a[5]), st > 0 else {
  FileHandle.standardError.write("usage: hudsheet VIDEO OUT.jpg START END STEP [Y0] [Y1]\n".data(using: .utf8)!); exit(2)
}
func arg(_ i: Int, _ d: Double) -> Double { a.count > i ? Double(a[i]) ?? d : d }
let y0 = arg(6, 0.80), y1 = arg(7, 0.95), x0 = arg(8, 0.15), x1 = arg(9, 0.80)
let gen = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: a[1])))
gen.maximumSize = CGSize(width: 1152, height: 648)
gen.requestedTimeToleranceBefore = .zero
gen.requestedTimeToleranceAfter = CMTime(seconds: 0.05, preferredTimescale: 600)
var ts: [Double] = []; var t = s
while t <= e + 1e-6 { ts.append(t); t += st }
let cols = 4, w = 1152.0 * (x1 - x0), h = 648.0 * (y1 - y0)
let rows = Int(ceil(Double(ts.count) / Double(cols)))
let img = NSImage(size: NSSize(width: w * Double(cols), height: h * Double(rows)))
img.lockFocus()
for (i, t) in ts.enumerated() {
  guard let cg = try? gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil),
        let band = cg.cropping(to: CGRect(x: Double(cg.width) * x0, y: Double(cg.height) * y0, width: Double(cg.width) * (x1 - x0), height: Double(cg.height) * (y1 - y0)))
  else { continue }
  let r = NSRect(x: Double(i % cols) * w, y: Double(rows - 1 - i / cols) * h, width: w, height: h)
  NSImage(cgImage: band, size: r.size).draw(in: r)
  (String(format: "%.1fs", t) as NSString).draw(at: NSPoint(x: r.minX + 4, y: r.maxY - 28),
    withAttributes: [.font: NSFont.boldSystemFont(ofSize: 22), .foregroundColor: NSColor.yellow, .backgroundColor: NSColor.black])
}
img.unlockFocus()
try NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .jpeg, properties: [.compressionFactor: 0.7])!
  .write(to: URL(fileURLWithPath: a[2]))
