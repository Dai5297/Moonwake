import AppKit
import ImageIO
import QuartzCore
import UniformTypeIdentifiers

let target = "com.openai.codex"
let prefs = UserDefaults.standard
final class Glass: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}
func disableAnimation(_ block: () -> Void) {
  CATransaction.begin()
  CATransaction.setDisableActions(true)
  block()
  CATransaction.commit()
}
final class Guardian: NSObject, NSApplicationDelegate {
  var bar: NSStatusItem!
  var window: Glass!
  var view = CALayer()
  let mask = CALayer()
  let group = CALayer()
  let mist = CALayer()
  let pointer = PointerShade()
  var tracking = PanelTracking()
  var orderCount = 0
  var hideCount = 0
  let container = CALayer()
  let landscape = CALayer()
  let lake = CALayer()
  let tail = CALayer()
  let lights = CALayer()
  let balance = CALayer()
  var lakeItem: NSMenuItem!
  var hasLake = true
  var mistItem: NSMenuItem!
  var softItem: NSMenuItem!
  var white = true
  var soft = true
  var observer: Timer?
  var scene: Timer?
  var presented = false
  var current: UInt32 = 0
  var mode = 3
  var isLarge = true
  var isPaused = false

  var state: NSMenuItem!
  var pauseItem: NSMenuItem!
  var scaleItem: NSMenuItem!
  var choices = [NSMenuItem]()
  var player = SequencePlayer()
  let work = DispatchQueue(label: "moonwake.silver.decode", qos: .utility)
  var busy = false
  var hasImage = false
  var ticks = 0
  var spaceHold = 0.0
  var failed = false
  func applicationDidFinishLaunching(_ note: Notification) {
    prefs.register(defaults: ["mode": 3, "large": true, "white": true, "soft": true, "lake": true])
    hasLake = prefs.bool(forKey: "lake") && Night.lake != nil
    mode = min(4, max(0, prefs.integer(forKey: "mode")))
    isLarge = prefs.bool(forKey: "large")
    white = prefs.bool(forKey: "white")
    soft = prefs.bool(forKey: "soft")
    prefs.set(
      Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString"), forKey: "version")
    isPaused = prefs.bool(forKey: "pause")
    bar = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    bar.button?.image = NSImage(
      systemSymbolName: "moon.stars", accessibilityDescription: "银甲龙娘 · 动态背景")
    bar.button?.toolTip = "Moonwake Lake · 银甲龙娘背景"
    let menu = NSMenu()
    func add(_ title: String, _ act: Selector?) -> NSMenuItem {
      let i = NSMenuItem(title: title, action: act, keyEquivalent: "")
      i.target = self
      menu.addItem(i)
      return i
    }
    _ = add("Moonwake Lake · 月光湖", nil)
    state = add("等待聊天窗口", nil)
    menu.addItem(.separator())
    for (i, name) in ["隐藏背景", "轻柔  28%", "标准  45%", "清晰  62%", "浓郁  78%"].enumerated() {
      let item = add(name, #selector(change(_:)))
      item.tag = i
      choices.append(item)
    }
    menu.addItem(.separator())
    pauseItem = add("暂停动画", #selector(pause))
    scaleItem = add("大幅构图", #selector(large))
    lakeItem = add("全窗月光湖与星轨", #selector(toggleLake))
    lakeItem.isEnabled = Night.lake != nil
    mistItem = add("半透明白雾", #selector(toggleMist))
    softItem = add("鼠标附近淡化", #selector(toggleSoft))
    menu.addItem(.separator())
    _ = add("退出动态背景", #selector(quit))
    bar.menu = menu
    window = Glass(
      contentRect: CGRect(x: 0, y: 0, width: 400, height: 300),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.ignoresMouseEvents = true
    window.hidesOnDeactivate = false
    window.isFloatingPanel = false
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary,
    ]
    window.level = PanelTracking.level
    window.animationBehavior = .none
    let host = NSView(frame: CGRect(origin: .zero, size: window.frame.size))
    host.wantsLayer = true
    window.contentView = host
    host.layer!.masksToBounds = true
    host.layer!.addSublayer(container)
    host.layer!.cornerRadius = 12
    container.addSublayer(landscape)
    landscape.addSublayer(lake)
    landscape.addSublayer(tail)
    landscape.addSublayer(lights)
    landscape.allowsGroupOpacity = true
    lake.contents = Night.lake
    tail.contents = Night.lake
    tail.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1))
    balance.contents = Night.skyMask
    landscape.mask = balance
    container.addSublayer(group)
    group.allowsGroupOpacity = true
    group.addSublayer(mist)
    group.addSublayer(view)
    mist.contents = PanelLayout.veil
    mask.contents = PanelLayout.mask
    group.mask = mask
    window.alphaValue = 1
    prefs.set(window.level.rawValue, forKey: "panelLevel")
    prefs.set(0, forKey: "showCount")
    prefs.set(0, forKey: "hideCount")
    prefs.set(0, forKey: "pointerHz")
    view.contentsGravity = .resize
    view.minificationFilter = .trilinear
    precondition(window.ignoresMouseEvents && !window.canBecomeKey && !window.canBecomeMain)
    let c = NSWorkspace.shared.notificationCenter
    for n in [
      NSWorkspace.didDeactivateApplicationNotification,
      NSWorkspace.didActivateApplicationNotification, NSWorkspace.didHideApplicationNotification,
      NSWorkspace.didTerminateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
      NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
      NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
    ] {
      c.addObserver(self, selector: #selector(event(_:)), name: n, object: nil)
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(refresh), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    prefs.set(false, forKey: "attached")
    prefs.set(0, forKey: "framesVerified")
    prefs.set("ready", forKey: "panelStatus")
    update()
  }
  @objc func event(_ n: Notification) {
    if n.name == NSWorkspace.screensDidSleepNotification { sleeping = true }
    if n.name == NSWorkspace.screensDidWakeNotification { sleeping = false }
    if n.name == NSWorkspace.activeSpaceDidChangeNotification {
      spaceHold = ProcessInfo.processInfo.systemUptime + 0.33
      hide()
    }
    if n.name == NSWorkspace.didDeactivateApplicationNotification {
      // Ask again after activation has settled, not in the middle of a click.
      DispatchQueue.main.async { [weak self] in self?.refresh() }
      return
    }
    if n.name == NSWorkspace.didActivateApplicationNotification,
      let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
      app.bundleIdentifier != target
    {
      hide()
      watch(false)
      return
    }
    refresh()
  }
  var sleeping = false
  var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
  @objc func change(_ x: NSMenuItem) {
    mode = x.tag
    prefs.set(mode, forKey: "mode")
    update()
  }
  @objc func large() {
    isLarge.toggle()
    prefs.set(isLarge, forKey: "large")
    update()
  }
  @objc func pause() {
    isPaused.toggle()
    prefs.set(isPaused, forKey: "pause")
    update()
  }
  @objc func toggleLake() {
    hasLake.toggle()
    prefs.set(hasLake, forKey: "lake")
    if hasLake, hasImage {
      disableAnimation { lights.contents = Night.lights(max(0, ticks - 1)) }
    }
    update()
  }
  @objc func toggleMist() {
    white.toggle()
    prefs.set(white, forKey: "white")
    update()
  }
  @objc func toggleSoft() {
    soft.toggle()
    prefs.set(soft, forKey: "soft")
    update()
  }
  @objc func quit() {
    hide()
    NSApp.terminate(nil)
  }
  func update() {
    for item in choices { item.state = item.tag == mode ? .on : .off }
    mistItem.state = white ? .on : .off
    softItem.state = soft ? .on : .off
    lakeItem.state = hasLake ? .on : .off
    disableAnimation {
      mist.isHidden = !white
      landscape.isHidden = !hasLake
    }
    prefs.set(hasLake, forKey: "lakeEnabled")
    prefs.set([mode, isLarge ? 1 : 0, white ? 1 : 0], forKey: "activeSettings")
    scaleItem.state = isLarge ? .on : .off
    pauseItem.title = isPaused ? "继续动画" : "暂停动画"
    refresh()
  }
  func watch(_ fast: Bool) {
    let interval = fast ? 0.065 : 0.65
    if observer?.timeInterval == interval { return }
    observer?.invalidate()
    let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.refresh() }
    timer.tolerance = interval * 0.15
    RunLoop.main.add(timer, forMode: .common)
    observer = timer
  }
  func hide() {
    scene?.invalidate()
    scene = nil
    pointer.stop()
    if current != 0 || window.isVisible {
      hideCount += 1
      prefs.set(hideCount, forKey: "hideCount")
      window.orderOut(nil)
      current = 0
      prefs.set("hidden", forKey: "panelStatus")
    }
    state.title = failed ? "无法读取动画资源" : mode == 0 ? "背景已关闭" : "等待 ChatGPT 前台窗口"
  }
  @objc func refresh() {
    let ws = NSWorkspace.shared
    let now = ProcessInfo.processInfo.systemUptime
    guard mode > 0, !failed, !sleeping, now >= spaceHold,
      let primary = NSScreen.screens.first
    else {
      hide()
      watch(false)
      return
    }
    guard let a = ws.frontmostApplication else {
      if tracking.onSample(front: nil, found: false, visible: current != 0, now: now) == .hide {
        hide()
      }
      return
    }
    guard a.bundleIdentifier == target, !a.isHidden else {
      _ = tracking.onSample(front: false, found: false, visible: current != 0, now: now)
      hide()
      watch(false)
      return
    }
    watch(true)
    let rows =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
      as? [[String: Any]] ?? []
    for row in rows {
      guard (row[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == a.processIdentifier,
        (row[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
        let id = (row[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
        let bounds = row[kCGWindowBounds as String] as? [String: Any],
        let box = CGRect(dictionaryRepresentation: bounds as CFDictionary),
        box.width >= 470, box.height >= 340,
        ((row[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1) > 0.1
      else { continue }
      let layout = PanelLayout(box, primary.frame.maxY, isLarge)
      let rect = CGRect(
        x: box.minX, y: primary.frame.maxY - box.maxY, width: box.width, height: box.height
      ).insetBy(dx: 1, dy: 1)
      let localArt = layout.canvas.offsetBy(
        dx: layout.panel.minX - rect.minX, dy: layout.panel.minY - rect.minY)
      if rect != window.frame || group.frame != localArt {
        if rect != window.frame { window.setFrame(rect, display: false) }
        disableAnimation {
          container.frame = CGRect(origin: .zero, size: rect.size)
          landscape.frame = container.bounds
          balance.frame = landscape.bounds
          let sky = SkyLayout(landscape.bounds)
          lake.frame = sky.frame
          lights.frame = sky.sparks
          tail.isHidden = sky.extended.width <= 0
          if !tail.isHidden {
            let u = sky.tailFraction
            tail.contentsRect = CGRect(x: 1 - u, y: 0, width: u, height: 1)
            tail.bounds = CGRect(origin: .zero, size: sky.extended.size)
            tail.position = CGPoint(x: sky.extended.midX, y: sky.extended.midY)
          }
          group.frame = localArt
          view.frame = group.bounds
          mist.frame = group.bounds
          mask.frame = group.bounds
          pointer.layout(rect.size)
        }
      }
      current = id
      let action = tracking.onSample(front: true, found: true, visible: window.isVisible, now: now)
      if action == .show {
        window.orderFrontRegardless()
        orderCount += 1
        prefs.set(orderCount, forKey: "showCount")
        prefs.set(window.isVisible ? "visible" : "waiting", forKey: "panelStatus")
        prefs.set(window.ignoresMouseEvents, forKey: "clickThrough")
      }
      let opacity = PanelLayout.opacity(mode, box.width)
      let strength = Night.strength(mode, box.width)

      if group.opacity != Float(opacity) || landscape.opacity != strength {
        disableAnimation {
          group.opacity = Float(opacity)
          landscape.opacity = strength
        }
      }
      if soft {
        pointer.start(window, container)
        pointer.checkClock()
      } else {
        pointer.stop()
      }
      if isPaused || reduced {
        scene?.invalidate()
        scene = nil
        if !hasImage { tick() }
        state.title = reduced ? "跟随系统减弱动态效果" : "已暂停"
      } else if scene == nil {
        state.title = "已跟随 ChatGPT 窗口"
        let timer = Timer(timeInterval: 1 / 15.0, repeats: true) { [weak self] _ in self?.tick() }
        timer.tolerance = 0.006
        RunLoop.main.add(timer, forMode: .common)
        scene = timer
        tick()
      }
      return
    }
    if tracking.onSample(front: true, found: false, visible: current != 0, now: now) == .hide {
      hide()
    }
  }
  func tick() {
    guard !busy, current != 0 else { return }
    busy = true
    let step = ticks
    let drawSky = hasLake
    work.async { [weak self] in
      guard let self else { return }
      let next = self.player?.next()
      let shimmer = drawSky ? Night.lights(step) : nil
      DispatchQueue.main.async {
        self.busy = false
        guard let next else {
          self.failed = true
          self.hide()
          return
        }
        disableAnimation {
          self.view.contents = next
          if let shimmer { self.lights.contents = shimmer }
        }
        self.hasImage = true
        self.ticks += 1
        if !self.presented && self.window.isVisible && self.view.superlayer != nil
          && !self.view.bounds.isEmpty
        {
          self.presented = true
          prefs.set(true, forKey: "attached")
          prefs.set(Int(self.view.frame.width), forKey: "canvasWidth")
          prefs.set(self.group.opacity, forKey: "opacity")
          prefs.set(
            self.landscape.frame == self.container.bounds && self.lake.contents != nil
              && self.lights.contents != nil, forKey: "fullScene")
          prefs.set(Int(self.landscape.frame.width), forKey: "skyWidth")
        }
        if self.ticks == 4 || self.ticks == 181 { prefs.set(self.ticks, forKey: "framesVerified") }
      }
    }
  }
}
if CommandLine.arguments.contains("--check") {
  PointerShade.test()
  let s = SequencePlayer()!
  var first: CGImage?
  for i in 0...180 {
    guard let v = s.next() else { fatalError("frame \(i)") }
    if i == 0 { first = v }
    if i == 180 {
      precondition((first!.dataProvider!.data! as Data) == (v.dataProvider!.data! as Data))
    }
  }
  for w in [470, 720, 1180, 1470, 2056, 3440] {
    for h in [340, 578, 956, 1160, 1440] {
      for large in [false, true] {
        let box = CGRect(x: -210, y: 12, width: w, height: h)
        let screen: CGFloat = 1440
        let layout = PanelLayout(box, screen, large)
        let sky = SkyLayout(box)
        let moonX = sky.frame.minX + sky.frame.width * 432.5 / 1586
        let moonY = sky.frame.maxY - sky.frame.height * 250.5 / 992
        precondition(moonX > 0 && moonX < box.width * 0.45 && moonY > 0 && moonY < box.height)
        precondition(
          sky.frame.minX <= 0 && sky.frame.minY <= 0 && sky.frame.maxY >= box.height
            && max(sky.frame.maxX, sky.extended.maxX) >= box.width - 0.01)
        let f = layout.panel
        precondition(
          f.width <= layout.canvas.width && f.height == layout.canvas.height && f.height > 0)
        precondition(
          f.minX > box.minX && f.maxX <= box.maxX && f.minY >= screen - box.maxY + 64
            && f.maxY <= screen - box.minY - 58)
      }
    }
  }
  precondition(PanelLayout.falloff(0.55, 0.32) > 0.98)
  precondition(PanelLayout.falloff(0.48, 0.63) < 0.40)
  precondition(PanelLayout.mask.width == 480 && PanelLayout.veil.height == 360)
  precondition(Night.lake?.width == 1586 && Night.lake?.height == 992)
  precondition(Night.skyMask.width == 640)
  let a = Night.lights(0).dataProvider!.data! as Data
  let b = Night.lights(180).dataProvider!.data! as Data
  let c = Night.lights(70).dataProvider!.data! as Data
  precondition(a == b && a != c)
  print("PASS: dragon motion, moon and lake loop, 60 layouts including ultrawide and portrait")
  exit(0)
}
let app = NSApplication.shared
let guardian = Guardian()
app.setActivationPolicy(.accessory)
app.delegate = guardian
app.run()
