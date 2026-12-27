import CoreGraphics
import Foundation

enum Greeting {
  static func clean(_ value: String) -> String {
    let line = value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    let cleaned = line.unicodeScalars.filter {
      !CharacterSet.controlCharacters.contains($0) && !(0x202A...0x202E).contains($0.value)
    }
    return String(String(cleaned).prefix(24)).trimmingCharacters(in: .whitespacesAndNewlines)
  }
  static func text(_ nickname: String) -> String {
    let name = clean(nickname)
    return name.isEmpty ? "Welcome back" : "Welcome back, " + name
  }
}

// Points are relative to the screen's top left. Only the final drawing step
// converts to Core Animation's bottom-left coordinate space.
struct Flight {
  let size: CGSize
  let target: CGPoint
  static let duration = 1.15
  static let startTime = 9.48
  var scale: CGFloat { min(size.width / 1920, size.height / 1200) }
  static func windowTarget(window: CGRect, screen: CGRect) -> CGPoint? {
    let point = CGPoint(x: window.minX + 56 - screen.minX, y: window.minY + 69.5 - screen.minY)
    guard window.width >= 550, window.height >= 315, point.x >= 42, point.x < screen.width - 42,
      point.y >= 10, point.y < screen.height - 10
    else { return nil }
    return point
  }
  struct Pose {
    let center: CGPoint
    let diameter, mark, title, backdrop: CGFloat
  }
  func sample(_ t: CGFloat) -> Pose {
    func ease(_ low: CGFloat, _ high: CGFloat) -> CGFloat {
      let f = min(1, max(0, (t - low) / (high - low)))
      return f * f * (3 - 2 * f)
    }
    let q = ease(0.02, 0.86)
    let size0 = 148 * scale
    let origin = CGPoint(x: size.width / 2, y: size.height / 2 - 102 * scale)
    let arc = min(82 * scale, abs(origin.y - target.y) * 0.18)
    let x = origin.x + (target.x - origin.x) * q
    let y = origin.y + (target.y - origin.y) * q - 4 * arc * q * (1 - q)
    return Pose(
      center: CGPoint(x: x, y: y), diameter: size0 + (23 - size0) * ease(0.04, 0.86),
      mark: 1 - ease(0.82, 1), title: 1 - ease(0, 0.32), backdrop: 1 - ease(0.36, 0.93))
  }
}
