// Render the same layers off-screen without capturing any desktop or conversation.
import AppKit
import QuartzCore

let w = 1152
let h = 720
let box = CGRect(x: 0, y: 0, width: w, height: h)
let assets = URL(fileURLWithPath: "Assets", isDirectory: true)
let lake = readArt("Lake", in: assets)!
let player = SequencePlayer(url: URL(fileURLWithPath: ".build/Aurora.frames"))!
let layout = PanelLayout(box, CGFloat(h), true)
let art = layout.canvas.offsetBy(dx: layout.panel.minX, dy: layout.panel.minY)
let sky = SkyLayout(box)
let flight = Flight(size: box.size, target: Flight.windowTarget(window: box, screen: box)!)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let format = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
let bytes = w * h * 4
let input = FileHandle.standardInput
let output = FileHandle.standardOutput
let root = CALayer()
root.frame = box
let greeting = Landing(root: root, nickname: "", artwork: assets)!
let bar = CALayer()
bar.frame = box
let fill = greeting.progressLayer(in: bar)
var lastFrame = -1
var scene: CGImage?
func canvas() -> CGContext {
  CGContext(
    data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
    bitmapInfo: format)!
}
func frame(_ i: Int) -> CGImage {
  if i == lastFrame { return scene! }
  let c = canvas()
  c.setFillColor(CGColor(red: 0.058, green: 0.09, blue: 0.158, alpha: 1))
  c.fill(box)
  c.saveGState()
  c.clip(to: box, mask: Night.skyMask)
  c.setAlpha(CGFloat(Night.strength(3, box.width)))
  c.beginTransparencyLayer(auxiliaryInfo: nil)
  c.draw(lake, in: sky.frame)
  c.draw(Night.lights(i), in: sky.sparks)
  c.endTransparencyLayer()
  c.restoreGState()
  c.clip(to: layout.panel)
  c.clip(to: art, mask: PanelLayout.mask)
  c.setAlpha(PanelLayout.opacity(3, box.width))
  c.beginTransparencyLayer(auxiliaryInfo: nil)
  c.draw(PanelLayout.veil, in: art)
  c.interpolationQuality = .high
  c.draw(player.next()!, in: art)
  c.endTransparencyLayer()
  scene = c.makeImage()!
  lastFrame = i
  return scene!
}
func ease(_ elapsed: Double, _ duration: Double) -> Float {
  let t = min(1, max(0, elapsed / duration))
  return Float(t * t * (3 - 2 * t))
}
for i in 0..<450 {
  autoreleasepool {
    let time = Double(i) / 30
    let flightTime = time - Flight.startTime
    let pose = flight.sample(flightTime / Flight.duration)
    let c = canvas()
    if flightTime < 0 {
      let data = input.readData(ofLength: bytes)
      precondition(data.count == bytes)
      _ = data.withUnsafeBytes { memcpy(c.data!, $0.baseAddress!, bytes) }
    } else {
      c.draw(frame((i - 285) / 2), in: box)
      c.setFillColor(CGColor(gray: 1, alpha: pose.backdrop))
      c.fill(box)
    }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    if flightTime < 0 {
      fill.setAffineTransform(CGAffineTransform(scaleX: max(0.0001, time / Flight.startTime), y: 1))
      bar.render(in: c)
    }
    if time >= 7.48 && flightTime < Flight.duration {
      greeting.title.opacity = ease(time - 7.48, 0.70) * Float(pose.title)
      greeting.mark.opacity = ease(time - 7.48, 0.48) * Float(pose.mark)
      greeting.mark.position = CGPoint(x: pose.center.x, y: box.height - pose.center.y)
      let ratio = pose.diameter / greeting.mark.bounds.width
      greeting.mark.setAffineTransform(CGAffineTransform(scaleX: ratio, y: ratio))
      root.render(in: c)
    }
    CATransaction.commit()
    output.write(Data(bytesNoCopy: c.data!, count: bytes, deallocator: .none))
  }
}
