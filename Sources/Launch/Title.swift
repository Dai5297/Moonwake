import AVFoundation
import AppKit
import QuartzCore

func readArt(_ name: String, in folder: URL? = nil) -> CGImage? {
  guard
    let url = folder?.appendingPathComponent(name + ".png")
      ?? Bundle.main.url(forResource: name, withExtension: "png"),
    let source = CGImageSourceCreateWithURL(url as CFURL, nil)
  else { return nil }
  return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

final class Landing {
  let mark = CALayer()
  let title = CALayer()
  private let track = CALayer()
  private let design: Flight
  init?(root: CALayer, nickname: String, artwork: URL? = nil) {
    guard let logo = readArt("Moonwake", in: artwork) else { return nil }
    design = Flight(size: root.bounds.size, target: .zero)
    let size = design.size
    let scale = design.scale
    let start = design.sample(0)
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    mark.contents = logo
    mark.minificationFilter = .trilinear
    mark.bounds = CGRect(x: 0, y: 0, width: start.diameter, height: start.diameter)
    mark.position = CGPoint(x: start.center.x, y: size.height - start.center.y)
    title.frame = root.bounds
    for layer in [title, mark] {
      layer.opacity = 0
      root.addSublayer(layer)
    }
    func line(
      _ string: String, y: CGFloat, pt: CGFloat, tracking: CGFloat, color: NSColor,
      weight: NSFont.Weight
    ) {
      let font = NSFont.systemFont(ofSize: pt * scale, weight: weight)
      let text = NSAttributedString(
        string: string,
        attributes: [
          .font: font, .kern: tracking * scale, .foregroundColor: color,
        ])
      let layer = CATextLayer()
      layer.string = text
      layer.contentsScale = 2
      layer.alignmentMode = .center
      let width = max(1, ceil(text.size().width + 8))
      let height = ceil(text.size().height + 4)
      layer.bounds = CGRect(x: 0, y: 0, width: width, height: height)
      layer.position = CGPoint(
        x: size.width / 2 + tracking * scale / 2, y: size.height / 2 - y * scale)
      let fit = min(1, size.width * 0.84 / width)
      layer.setAffineTransform(CGAffineTransform(scaleX: fit, y: fit))
      title.addSublayer(layer)
    }
    line(
      "MOONWAKE", y: 46, pt: 47, tracking: 12,
      color: NSColor(srgbRed: 0.06, green: 0.08, blue: 0.24, alpha: 1), weight: .medium)
    line(
      Greeting.text(nickname), y: 119, pt: 34, tracking: 1,
      color: NSColor(srgbRed: 0.26, green: 0.35, blue: 0.47, alpha: 1), weight: .regular)
    CATransaction.commit()
  }

  // Use the player's timebase so the progress bar stops when decoding stalls.
  func addProgress(over root: CALayer, item: AVPlayerItem) {
    let sync = AVSynchronizedLayer(playerItem: item)
    sync.frame = root.bounds
    let fill = progressLayer(in: sync)
    root.addSublayer(sync)
    let advance = CABasicAnimation(keyPath: "transform.scale.x")
    advance.beginTime = AVCoreAnimationBeginTimeAtZero
    advance.fromValue = 0
    advance.toValue = 1
    advance.duration = Flight.startTime
    advance.fillMode = .both
    advance.isRemovedOnCompletion = false
    fill.add(advance, forKey: "advance")
  }

  func progressLayer(in parent: CALayer) -> CALayer {
    let size = design.size
    track.frame = CGRect(
      x: size.width * 0.18, y: max(24, size.height * 0.058), width: size.width * 0.64,
      height: max(2, design.scale * 3))
    track.cornerRadius = track.bounds.height / 2
    track.backgroundColor = NSColor(srgbRed: 0.45, green: 0.57, blue: 0.70, alpha: 0.18).cgColor
    track.masksToBounds = true
    let fill = CAGradientLayer()
    fill.anchorPoint = CGPoint(x: 0, y: 0.5)
    fill.frame = track.bounds
    fill.colors = [
      NSColor(srgbRed: 0.08, green: 0.12, blue: 0.32, alpha: 1).cgColor,
      NSColor(srgbRed: 0.08, green: 0.78, blue: 0.95, alpha: 1).cgColor,
    ]
    fill.startPoint = CGPoint(x: 0, y: 0.5)
    fill.endPoint = CGPoint(x: 1, y: 0.5)
    track.addSublayer(fill)
    parent.addSublayer(track)
    return fill
  }

  func reveal() {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    for layer in [mark, title] {
      layer.opacity = 1
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = 0
      fade.toValue = 1
      fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      fade.duration = layer === mark ? 0.48 : 0.70
      layer.add(fade, forKey: "reveal")
    }
    CATransaction.commit()
  }

  func begin(over root: CALayer, surface: AVPlayerLayer, layout: Flight) {
    let data = (0...120).map { layout.sample(CGFloat($0) / 120) }
    func keyframes(_ layer: CALayer, _ key: String, _ values: [Any]) {
      let anim = CAKeyframeAnimation(keyPath: key)
      anim.values = values
      anim.duration = Flight.duration
      anim.calculationMode = .linear
      anim.isRemovedOnCompletion = false
      anim.fillMode = .both
      layer.add(anim, forKey: key)
    }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    // The final movie frames are a white field. Keeping a solid cover also
    // avoids letterbox flashes on portrait and ultrawide displays.
    surface.isHidden = true
    track.isHidden = true
    let cover = CALayer()
    cover.frame = root.bounds
    cover.backgroundColor = NSColor.white.cgColor
    root.insertSublayer(cover, at: 0)
    root.backgroundColor = NSColor.clear.cgColor
    keyframes(
      mark, "position",
      data.map { NSValue(point: CGPoint(x: $0.center.x, y: layout.size.height - $0.center.y)) })
    keyframes(
      mark, "transform.scale", data.map { NSNumber(value: Double($0.diameter / mark.bounds.width)) }
    )
    keyframes(mark, "opacity", data.map { NSNumber(value: Double($0.mark)) })
    keyframes(title, "opacity", data.map { NSNumber(value: Double($0.title)) })
    keyframes(cover, "opacity", data.map { NSNumber(value: Double($0.backdrop)) })
    CATransaction.commit()
  }
}
