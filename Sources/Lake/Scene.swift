import AppKit
import QuartzCore

struct PanelLayout {
  let panel: CGRect
  let canvas: CGRect
  init(_ box: CGRect, _ screen: CGFloat, _ large: Bool) {
    let width =
      floor(
        min(
          box.width * (large ? 0.84 : 0.56), max(0, box.height - 128) * 4 / 3, large ? 1720 : 1040)
          / 4) * 4
    let h = width * 0.75
    let crop = large ? floor(width * 0.102) : 0
    let padding = max(58, floor((box.height - h) * 0.36))
    panel = CGRect(
      x: box.maxX - (width - crop) - 2, y: screen - box.minY - padding - h, width: width - crop,
      height: h)
    canvas = CGRect(x: 0, y: 0, width: width, height: h)
  }
  static let levels: [CGFloat] = [0, 0.28, 0.45, 0.62, 0.78]
  static func opacity(_ mode: Int, _ w: CGFloat) -> CGFloat {
    levels[mode] * (w < 780 ? 0.82 : 1)
  }
  static func falloff(_ x: Double, _ y: Double) -> Double {
    // Top-down texture coordinates. Keep the focal plane bright above the
    // central controls and roll off toward the text column below it.
    func ramp(_ a: Double, _ b: Double, _ t: Double) -> Double {
      let z = min(1.0, max(0.0, (t - a) / (b - a)))
      return z * z * (3 - 2 * z)
    }
    let palm = 0.53 * ramp(0.02, 0.16, x) * ramp(0.39, 0.21, x)
    let right = 0.35 + 0.65 * ramp(0.585, 0.84, x)
    let portrait = ramp(0.27, 0.53, x) * ramp(0.55, 0.37, y)
    return min(1, max(palm, portrait, right * ramp(0, 0.26, x)))
  }
  static func texture(mist: Bool) -> CGImage {
    let w = 480
    let h = 360
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    for j in 0..<h {
      for i in 0..<w {
        let x = (Double(i) + 0.5) / Double(w)
        let y = (Double(j) + 0.5) / Double(h)
        let d = pow((x - 0.638) / 0.40, 2) + pow((y - 0.45) / 0.45, 2)
        let a = mist ? 0.31 * pow(max(0, 1 - d), 1.65) : falloff(x, y)
        let p = (j * w + i) * 4
        pixels[p] = UInt8(a * (mist ? 231 : 255))
        pixels[p + 1] = UInt8(a * (mist ? 244 : 255))
        pixels[p + 2] = UInt8(a * 255)
        pixels[p + 3] = UInt8(a * 255)
      }
    }
    return CGImage(
      width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: CGDataProvider(data: Data(pixels) as CFData)!, decode: nil, shouldInterpolate: true,
      intent: .defaultIntent)!
  }
  static let veil = texture(mist: true)
  static let mask = texture(mist: false)
}
