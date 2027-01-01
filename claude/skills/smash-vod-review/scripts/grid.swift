// 動画の区間を等間隔で切り出し、再生位置（秒）のラベルを付けた格子状の JPEG にする。
// usage: grid VIDEO OUT.jpg START END STEP [COLS=3]
// COLS=3 で 1 コマ 960x540、COLS=4 で 640x360。ヒット直前の確認は STEP=0.25 前後。
import AVFoundation
import AppKit

let a = CommandLine.arguments
guard a.count >= 6, let s = Double(a[3]), let e = Double(a[4]), let st = Double(a[5]), st > 0 else {
  FileHandle.standardError.write("usage: grid VIDEO OUT.jpg START END STEP [COLS=3]\n".data(using: .utf8)!); exit(2)
}
let cols = a.count > 6 ? max(1, Int(a[6]) ?? 3) : 3
let w = 2880.0 / Double(cols), h = w * 9 / 16
let gen = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: a[1])))
gen.maximumSize = CGSize(width: w, height: h)
gen.requestedTimeToleranceBefore = .zero
gen.requestedTimeToleranceAfter = CMTime(seconds: 0.05, preferredTimescale: 600)
var ts: [Double] = []; var t = s
while t <= e + 1e-6 { ts.append(t); t += st }
let rows = Int(ceil(Double(ts.count) / Double(cols)))
let img = NSImage(size: NSSize(width: w * Double(cols), height: h * Double(rows)))
img.lockFocus()
for (i, t) in ts.enumerated() {
  guard let cg = try? gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil) else { continue }
  let r = NSRect(x: Double(i % cols) * w, y: Double(rows - 1 - i / cols) * h, width: w, height: h)
  NSImage(cgImage: cg, size: r.size).draw(in: r)
  (String(format: "%.1fs", t) as NSString).draw(at: NSPoint(x: r.minX + 6, y: r.maxY - 34),
    withAttributes: [.font: NSFont.boldSystemFont(ofSize: 28), .foregroundColor: NSColor.yellow, .backgroundColor: NSColor.black])
}
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try rep.representation(using: .jpeg, properties: [.compressionFactor: 0.7])!.write(to: URL(fileURLWithPath: a[2]))
