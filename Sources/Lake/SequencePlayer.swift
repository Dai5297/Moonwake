import CoreGraphics
import Foundation

@_silgen_name("expand") func expand(
  _ src: UnsafeRawPointer, _ n: Int32, _ prev: UnsafeMutableRawPointer,
  _ out: UnsafeMutableRawPointer, _ size: Int32
) -> Int32

final class SequencePlayer {
  let data: Data
  let count = 960 * 720 * 4
  var position = 0
  var frame = 0
  var previous = Data(count: 960 * 720 * 4)
  init?(url: URL? = Bundle.main.url(forResource: "Aurora", withExtension: "frames")) {
    guard let u = url,
      let d = try? Data(contentsOf: u, options: .mappedIfSafe)
    else { return nil }
    data = d
  }
  func next() -> CGImage? {
    if frame == 180 {
      guard position == data.count else { return nil }
      position = 0
      frame = 0
      previous.resetBytes(in: 0..<count)
    }
    guard position + 4 <= data.count else { return nil }
    let n = Int(
      data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: position, as: UInt32.self) })
    position += 4
    guard n > 0 && n <= count + 8192 && position + n <= data.count else { return nil }
    var rgba = Data(count: count)
    let ok = data.withUnsafeBytes { raw in
      previous.withUnsafeMutableBytes { p in
        rgba.withUnsafeMutableBytes { o in
          expand(
            raw.baseAddress!.advanced(by: position), Int32(n), p.baseAddress!, o.baseAddress!,
            Int32(count))
        }
      }
    }
    guard ok == 1, let provider = CGDataProvider(data: rgba as CFData) else { return nil }
    position += n
    frame += 1
    return CGImage(
      width: 960, height: 720, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 3840,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: [
        .byteOrder32Little, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue),
      ], provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }
}
