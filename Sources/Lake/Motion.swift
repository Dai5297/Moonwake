import AppKit
import QuartzCore

// A click on a normal-level window must not reorder its decoration.
// A single missing WindowServer sample is not proof of minimization.
struct PanelTracking {
  enum Action { case show, hold, hide }
  static let level = NSWindow.Level(rawValue: NSWindow.Level.normal.rawValue + 1)
  var missingSince: TimeInterval?
  mutating func onSample(front: Bool?, found: Bool, visible: Bool, now: TimeInterval) -> Action {
    if front == false {
      missingSince = nil
      return .hide
    }
    if front == true && found {
      missingSince = nil
      return visible ? .hold : .show
    }
    if !visible {
      missingSince = nil
      return .hide
    }
    if missingSince == nil { missingSince = now }
    return now - (missingSince ?? now) < 0.13 ? .hold : .hide
  }
}

// A precomputed, feathered hole. One translation moves all five pieces together.
// The four white tiles extend the opaque edge of the small texture indefinitely.
final class PointerShade {
  private let viewport = CALayer()
  private let tiles = CALayer()
  private let spot = CALayer()
  private let sides = (0..<4).map { _ in CALayer() }
  private var previous: CGPoint?
  private var radius: CGFloat = 0
  private var clock: AnyObject?
  private var fallback: Timer?
  private var began: CFTimeInterval = 0
  private var previousTime: CFTimeInterval = 0
  private var intervals = 0
  private var totalTime = 0.0
  private weak var panel: NSWindow?
  private weak var layer: CALayer?
  private static let texture: CGImage = {
    let side = 384
    var b = [UInt8](repeating: 255, count: side * side * 4)
    for y in 0..<side {
      for x in 0..<side {
        let d = hypot((Double(x) + 0.5) / 192 - 1, (Double(y) + 0.5) / 192 - 1)
        let t = max(0, min(1, d))
        // Derivative vanishes at the rim, no stepping at panel edges.
        let a = 0.32 + 0.68 * t * t * (3 - 2 * t)
        let idx = (side * y + x) * 4
        for i in idx..<idx + 4 { b[i] = UInt8((a * 255).rounded()) }
      }
    }
    return CGImage(
      width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32,
      bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: CGDataProvider(data: Data(b) as CFData)!, decode: nil, shouldInterpolate: true,
      intent: .defaultIntent)!
  }()
  init() {
    viewport.masksToBounds = true
    viewport.addSublayer(tiles)
    tiles.anchorPoint = .zero
    tiles.addSublayer(spot)
    spot.contents = Self.texture
    for tile in sides {
      tile.backgroundColor = CGColor(gray: 1, alpha: 1)
      tiles.addSublayer(tile)
    }
  }
  func layout(_ size: CGSize) {
    if viewport.bounds.size == size { return }
    disableAnimation {
      previous = nil
      viewport.frame = CGRect(origin: .zero, size: size)
      let r = round(min(148, max(85, size.height * 0.19)))
      radius = r
      let w = size.width + r + 4
      let h = size.height + r + 4
      tiles.bounds = CGRect(origin: .zero, size: CGSize(width: 2 * w, height: 2 * h))
      spot.frame = CGRect(x: w - r, y: h - r, width: 2 * r, height: 2 * r)
      sides[0].frame = CGRect(x: 0, y: 0, width: w - r + 1, height: 2 * h)
      sides[1].frame = CGRect(x: w + r - 1, y: 0, width: w - r + 1, height: 2 * h)
      sides[2].frame = CGRect(x: w - r - 1, y: 0, width: 2 * r + 2, height: h - r + 1)
      sides[3].frame = CGRect(x: w - r - 1, y: h + r - 1, width: 2 * r + 2, height: h - r + 1)
    }
  }
  @discardableResult
  func place(_ pt: CGPoint) -> Bool {
    let w = viewport.bounds.width
    let h = viewport.bounds.height
    let p = CGPoint(x: max(-radius, min(w + radius, pt.x)), y: max(-radius, min(h + radius, pt.y)))
    if previous == p { return false }
    previous = p
    disableAnimation {
      tiles.position = CGPoint(x: p.x - tiles.bounds.midX, y: p.y - tiles.bounds.midY)
    }
    return true
  }
  func start(_ window: NSWindow, _ scene: CALayer) {
    guard panel == nil else { return }
    panel = window
    layer = scene
    layout(scene.bounds.size)
    previousTime = 0
    readPointer()
    disableAnimation { scene.mask = viewport }
    previousTime = 0
    began = CACurrentMediaTime()
    if #available(macOS 14.0, *) {
      let link = window.displayLink(target: self, selector: #selector(frame(_:)))
      let peak = Float(min(120, max(60, window.screen?.maximumFramesPerSecond ?? 60)))
      link.preferredFrameRateRange = CAFrameRateRange(
        minimum: Float(60), maximum: peak, preferred: peak)
      link.add(to: .main, forMode: .common)
      clock = link
      prefs.set("displayLink", forKey: "pointerClock")
    } else {
      startTimer()
    }
  }
  private func startTimer() {
    let timer = Timer(timeInterval: 1 / 60.0, repeats: true) { [weak self] _ in self?.readPointer()
    }
    timer.tolerance = 0.001
    RunLoop.main.add(timer, forMode: .common)
    fallback = timer
    prefs.set("timer", forKey: "pointerClock")
  }
  func checkClock() {
    if clock != nil && CACurrentMediaTime() - max(began, previousTime) > 0.55 {
      if #available(macOS 14.0, *) { (clock as? CADisplayLink)?.invalidate() }
      clock = nil
      startTimer()
    }
  }
  @available(macOS 14.0, *)
  @objc private func frame(_ sender: CADisplayLink) { readPointer() }
  private func readPointer() {
    guard let window = panel else { return }
    let f = window.frame
    let p = NSEvent.mouseLocation
    place(CGPoint(x: p.x - f.minX, y: p.y - f.minY))
    let now = CACurrentMediaTime()
    if previousTime > 0 && intervals < 240 {
      totalTime += now - previousTime
      intervals += 1
      if intervals == 120 || intervals == 240 {
        prefs.set(Int((Double(intervals) / max(0.001, totalTime)).rounded()), forKey: "pointerHz")
      }
    }
    previousTime = now
  }
  func stop() {
    if #available(macOS 14.0, *) { (clock as? CADisplayLink)?.invalidate() }
    clock = nil
    fallback?.invalidate()
    fallback = nil
    if let layer { disableAnimation { layer.mask = nil } }
    layer = nil
    panel = nil
    previous = nil
  }

  static func test() {
    let shade = PointerShade()
    let b = Self.texture.dataProvider!.data! as Data
    precondition(b[3] == 255 && b[(192 * 384 + 192) * 4 + 3] < 90)
    for (width, height) in [(468, 338), (1468, 844), (3438, 1438)] {
      let size = CGSize(width: width, height: height)
      shade.layout(size)
      for i in 0..<240 {
        let p = CGPoint(
          x: CGFloat(i) * size.width / 239, y: (sin(Double(i) / 8) + 1) * size.height / 2)
        precondition(shade.place(p))
        precondition(!shade.place(p))
        let center = shade.tiles.position
        precondition(abs(center.x + shade.tiles.bounds.midX - p.x) < 0.01)
        precondition(abs(center.y + shade.tiles.bounds.midY - p.y) < 0.01)
        precondition(shade.tiles.frame.contains(shade.viewport.bounds))
      }
      for x in [-5000, 5000] {
        for y in [-5000, 5000] {
          shade.place(CGPoint(x: x, y: y))
          precondition(shade.tiles.frame.contains(shade.viewport.bounds))
        }
      }
    }
    // Render the mask offscreen and verify center transparency, far field,
    // seam overlap and the clipped edge when the cursor exits.
    shade.layout(CGSize(width: 468, height: 338))
    let ctx = CGContext(
      data: nil, width: 468, height: 338, bitsPerComponent: 8, bytesPerRow: 468 * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let data = ctx.data!.assumingMemoryBound(to: UInt8.self)
    func pixel(_ x: Int, _ y: Int) -> UInt8 { data[(y * 468 + x) * 4 + 3] }
    for x in [0, 57, 234, 467, 600] {
      shade.place(CGPoint(x: x, y: 169))
      ctx.clear(shade.viewport.bounds)
      shade.viewport.render(in: ctx)
      if x < 468 { precondition((79...90).contains(pixel(x, 169))) }
      for j in stride(from: 0, to: 338, by: 3) {
        for i in 0..<468 where abs(i - x) > 86 || abs(j - 169) > 86 {
          precondition(pixel(i, j) >= 253)
        }
      }
    }
    print("PASS: mask center and opaque coverage at 5 pointer positions")
    var track = PanelTracking()
    precondition(PanelTracking.level.rawValue > NSWindow.Level.normal.rawValue)
    precondition(track.onSample(front: true, found: true, visible: false, now: 0) == .show)
    for i in 1...100 {
      let time = Double(i) / 5
      precondition(track.onSample(front: true, found: true, visible: true, now: time) == .hold)
      precondition(
        track.onSample(front: nil, found: false, visible: true, now: time + 0.01) == .hold)
      precondition(
        track.onSample(front: true, found: false, visible: true, now: time + 0.06) == .hold)
      precondition(
        track.onSample(front: true, found: true, visible: true, now: time + 0.10) == .hold)
    }
    precondition(track.onSample(front: false, found: true, visible: true, now: 21) == .hide)
    precondition(track.onSample(front: true, found: false, visible: true, now: 22) == .hold)
    precondition(track.onSample(front: true, found: false, visible: true, now: 22.2) == .hide)
    print(
      "PASS: 100 transient focus changes, 720 pointer moves + stationary samples, exit, edges and minimize"
    )
  }
}
