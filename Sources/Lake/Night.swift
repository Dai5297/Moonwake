import AppKit
import ImageIO
import QuartzCore

// Geometry shared by the preview and the live compositor. All rectangles are in
// bottom-left AppKit coordinates. Art is clipped only at the window boundary.
struct SkyLayout {
  let frame: CGRect
  let sparks: CGRect
  let extended: CGRect
  init(_ bounds: CGRect) {
    let h = min(bounds.height * 1.14, max(bounds.height, bounds.width / 1.92))
    let w = h * 1586 / 992
    let x = w > bounds.width ? (bounds.width - w) * 0.275 : 0
    let y = (bounds.height - h) * 0.56
    frame = CGRect(x: x, y: y, width: w, height: h)
    sparks = CGRect(x: x, y: y, width: w * 832 / 1586, height: h)
    extended = CGRect(
      x: frame.maxX - 0.5, y: y, width: max(0, bounds.width - frame.maxX + 1), height: h)
  }
  // Makeup for the right edge on ultrawides. The far shoreline continues
  // beyond the portrait, without stretching the moon or repeating it.
  var tailFraction: CGFloat { min(0.44, extended.width / frame.width) }
}
enum Night {
  static let lake: CGImage? = {
    guard let u = Bundle.main.url(forResource: "Lake", withExtension: "png"),
      let src = CGImageSourceCreateWithURL(u as CFURL, nil)
    else { return nil }
    return CGImageSourceCreateImageAtIndex(
      src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
  }()
  static let skyMask: CGImage = {
    let w = 640
    let h = 400
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    func ramp(_ a: Double, _ b: Double, _ t: Double) -> Double {
      let z = min(1.0, max(0.0, (t - a) / (b - a)))
      return z * z * (3 - 2 * z)
    }
    for j in 0..<h {
      for i in 0..<w {
        let x = (Double(i) + 0.5) / Double(w)
        let y = (Double(j) + 0.5) / Double(h)
        let mid = ramp(0.35, 0.48, y) * ramp(0.71, 0.60, y)
        let focus =
          ramp(0.135, 0.238, x) * ramp(0.48, 0.28, x) * (1.0 - 0.52 * mid * ramp(0.29, 0.39, x))
        let high = ramp(0.44, 0.14, y)
        let low = ramp(0.67, 1.04, y)
        let sidebar = ramp(0.175, 0.095, x)
        let right = ramp(0.66, 0.97, x)
        let roof = ramp(0.0, 0.105, y)
        let v =
          (0.163 + 0.31 * focus + 0.055 * sidebar + 0.095 * high + 0.062 * low + 0.062 * right)
          * (0.66 + 0.34 * roof)
        let alpha = UInt8(255 * min(0.59, v))
        let p = (j * w + i) * 4
        for k in p..<p + 4 { pixels[k] = alpha }
      }
    }
    return CGImage(
      width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: CGDataProvider(data: Data(pixels) as CFData)!, decode: nil, shouldInterpolate: true,
      intent: .defaultIntent)!
  }()
  static func strength(_ level: Int, _ width: CGFloat) -> Float {
    let m: [Float] = [0, 0.55, 0.78, 1, 1]
    return m[level] * (width < 800 ? 0.78 : 1)
  }
  // Moon clock, moving pinpoints and the specular highlights on the lake.
  static func lights(_ frame: Int) -> CGImage {
    let v = CGContext(
      data: nil, width: 832, height: 992, bitsPerComponent: 8, bytesPerRow: 3328,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    v.translateBy(x: 0, y: 992)
    v.scaleBy(x: 1, y: -1)
    let t = Double(frame % 180) * Double.pi / 90
    let tau = Double.pi * 2
    let ice = CGColor(red: 0.26, green: 0.67, blue: 1, alpha: 1)
    let white = CGColor(red: 0.93, green: 0.99, blue: 1, alpha: 1)
    let blue = CGColor(red: 0.11, green: 0.40, blue: 0.84, alpha: 1)
    func shine(_ x: Double, _ y: Double, _ r: Double, _ a: Double) {
      v.saveGState()
      v.translateBy(x: x, y: y)
      v.setAlpha(a * 0.22)
      v.setFillColor(ice)
      v.fillEllipse(in: CGRect(x: -r * 0.67, y: -r * 0.67, width: r * 1.34, height: r * 1.34))
      v.setAlpha(a)
      v.setStrokeColor(blue)
      v.setFillColor(white)
      v.setLineWidth(0.55)
      v.move(to: CGPoint(x: 0, y: -r))
      v.addQuadCurve(to: CGPoint(x: r * 0.78, y: 0), control: CGPoint(x: 0.09 * r, y: -0.08 * r))
      v.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: 0.09 * r, y: 0.08 * r))
      v.addQuadCurve(to: CGPoint(x: -r * 0.78, y: 0), control: CGPoint(x: -0.09 * r, y: 0.08 * r))
      v.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: -0.09 * r, y: -0.08 * r))
      v.closePath()
      v.drawPath(using: .fillStroke)
      v.restoreGState()
    }
    let moon = CGPoint(x: 432.5, y: 250.5)
    for k in 0...1 {
      let r = Double(106 + 22 * k)
      let start = Double(k) * 2.2 + (k == 0 ? t : -t)
      v.setStrokeColor(k == 0 ? white : ice)
      v.setAlpha(0.48)
      v.setLineWidth(k == 0 ? 0.95 : 0.78)
      for i in 0..<3 {
        let a = start + tau * Double(i) / 3
        v.addArc(
          center: moon, radius: r, startAngle: a + 0.11, endAngle: a + 1.64, clockwise: false)
        v.strokePath()
        shine(432.5 + r * cos(a), 250.5 + r * sin(a), i == 0 ? 10.8 : 4.5, 0.9)
      }
    }
    for i in 0..<90 {
      let z = Double(i)
      let u = (z * 0.61803).truncatingRemainder(dividingBy: 1)
      let y = 67 + 510 * ((z * 0.7947 + t / tau).truncatingRemainder(dividingBy: 1))
      let x = 72 + u * 721 + 15 * cos(3 * t + z)
      let a = (0.22 + 0.71 * pow(sin(t + 5.6 * z), 2)) * min(1, min(y - 67, 577 - y) / 58)
      if i % 9 == 0 {
        shine(x, y, 5.6 + 2.2 * sin(2 * t + z), a)
      } else {
        let r = 0.66 + u * 1.2
        v.setAlpha(a * 0.86)
        v.setFillColor(i % 3 == 0 ? ice : white)
        v.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
      }
    }
    v.setLineCap(.round)
    for i in 0..<88 {
      let z = Double(i)
      let u = (z * 0.754877).truncatingRemainder(dividingBy: 1)
      let y = 685 + u * 288 + 2 * sin(3 * t + z * 2.9)
      let x = 431 + sin(34.21 * z) * (28 + u * 121) + 11 * cos(3 * t + z)
      let r = (1 + u * 8) * (1.4 + sin(t * 2 + z * 8.4))
      let a = pow(0.5 + 0.5 * sin(t * 4 + z * 19.7), 2) * 0.83
      v.setAlpha(a)
      v.setStrokeColor(i % 3 == 0 ? ice : white)
      v.setLineWidth(0.7 + u)
      v.move(to: CGPoint(x: x - r, y: y))
      v.addLine(to: CGPoint(x: x + r, y: y))
      v.strokePath()
    }
    return v.makeImage()!
  }
}
