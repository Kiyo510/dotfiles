// 動画を等間隔で OCR し、「再生位置<TAB>認識した文字列を | でつないだもの」を 1 行ずつ出す。
// usage: ocr VIDEO STEP [START=0] [END=末尾] [MAXW=960] [OUTDIR|-]
//   MAXW: 切り出す幅。タイマーや試合の区切りは 960 で足りる。結果画面の戦闘力など小さい数字は 1920。
//   OUTDIR: コマを JPEG でも保存する（ファイル名は再生位置の秒）。"-" か省略で保存しない。
// 環境変数 OCR_BOXES=1 で、各文字列の後ろに @x,y（画面左上を 0,0 とする比率）を付ける。
import AVFoundation
import AppKit
import Vision

let a = CommandLine.arguments
guard a.count >= 3, let step = Double(a[2]), step > 0 else {
  FileHandle.standardError.write("usage: ocr VIDEO STEP [START] [END] [MAXW] [OUTDIR|-]\n".data(using: .utf8)!); exit(2)
}
let asset = AVURLAsset(url: URL(fileURLWithPath: a[1]))
let dur = CMTimeGetSeconds(asset.duration)
let start = a.count > 3 ? Double(a[3]) ?? 0 : 0
let end = a.count > 4 ? min(Double(a[4]) ?? dur, dur) : dur
let maxw = a.count > 5 ? Double(a[5]) ?? 960 : 960
let outDir = a.count > 6 && a[6] != "-" ? a[6] : nil
let boxes = ProcessInfo.processInfo.environment["OCR_BOXES"] == "1"
let gen = AVAssetImageGenerator(asset: asset)
gen.appliesPreferredTrackTransform = true
gen.maximumSize = CGSize(width: maxw, height: maxw * 9 / 16)
let tol = CMTime(seconds: min(0.5, step / 4), preferredTimescale: 600)
gen.requestedTimeToleranceBefore = tol; gen.requestedTimeToleranceAfter = tol
var t = start
while t < end {
  autoreleasepool {
    guard let img = try? gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil) else { return }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate; req.recognitionLanguages = ["ja-JP", "en-US"]
    try? VNImageRequestHandler(cgImage: img).perform([req])
    let txt = (req.results ?? []).compactMap { o -> String? in
      guard let s = o.topCandidates(1).first?.string else { return nil }
      return boxes ? String(format: "%@@%.2f,%.2f", s, o.boundingBox.midX, 1 - o.boundingBox.midY) : s
    }.joined(separator: " | ")
    print(String(format: "%.2f\t%@", t, txt)); fflush(stdout)
    if let d = outDir {
      try? NSBitmapImageRep(cgImage: img).representation(using: .jpeg, properties: [.compressionFactor: 0.7])!
        .write(to: URL(fileURLWithPath: String(format: "%@/%08.2f.jpg", d, t)))
    }
  }
  t += step
}
