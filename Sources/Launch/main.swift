import AVFoundation
import AppKit
import ImageIO
import QuartzCore
import ServiceManagement

let targetID = "com.openai.codex"
func installedChatGPT() -> URL? {
  let paths = [
    URL(fileURLWithPath: "/Applications/ChatGPT.app"),
    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Applications/ChatGPT.app"),
  ]
  return paths.first { Bundle(url: $0)?.bundleIdentifier == targetID }
}

func gravity(_ size: CGSize) -> AVLayerVideoGravity {
  let ratio = size.width / max(1, size.height)
  return (1.40...1.78).contains(ratio) ? .resizeAspectFill : .resizeAspect
}

// Only window bounds belonging to the target process are used. No window titles or screenshots.
func chatWindow(on screen: NSRect, pid: pid_t) -> CGPoint? {
  guard let primary = NSScreen.screens.first,
    let list = CGWindowListCopyWindowInfo(
      [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
  else { return nil }
  let display = CGRect(
    x: screen.minX, y: primary.frame.maxY - screen.maxY, width: screen.width, height: screen.height)
  for info in list {
    guard (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
      (info[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
      let bounds = info[kCGWindowBounds as String] as? [String: Any],
      let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary),
      rect.width >= 550, rect.height >= 315
    else { continue }
    return Flight.windowTarget(window: rect, screen: display)
  }
  return nil
}

final class MovieWindow: NSWindow {
  override var canBecomeKey: Bool { true }
  var skip: (() -> Void)?
  var quit: (() -> Void)?
  var mute: (() -> Void)?
  override func sendEvent(_ event: NSEvent) {
    switch event.type {
    case .keyDown:
      if event.isARepeat { return }
      if event.keyCode == 53 || event.keyCode == 49 || event.keyCode == 36 {
        skip?()
        return
      }
      if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "q" {
        quit?()
        return
      }
      if event.charactersIgnoringModifiers?.lowercased() == "m" {
        mute?()
        return
      }
    case .leftMouseDown:
      skip?()
      return
    default: break
    }
    super.sendEvent(event)
  }
}

final class Companion: NSObject, NSApplicationDelegate {
  private var status: NSStatusItem!
  private var muteItem: NSMenuItem!
  private var movieWindow: MovieWindow?
  private var player: AVPlayer?
  private var observers = [NSObjectProtocol]()
  private var token: UUID?
  private var muted = UserDefaults.standard.bool(forKey: "mute")
  private var gate = ColdStart()
  private var loginItem: NSMenuItem!
  private var triggerRow: NSMenuItem!
  private var playingPID: Int32?
  private var opening = false
  private let prefs = UserDefaults.standard
  private func processes() -> [NSRunningApplication] {
    NSRunningApplication.runningApplications(withBundleIdentifier: targetID).filter {
      !$0.isTerminated
    }
  }
  private func refreshLogin() {
    let state = SMAppService.mainApp.status
    loginItem.state = state == .enabled ? .on : .off
    loginItem.title = state == .requiresApproval ? "在系统设置中允许登录启动…" : "登录 Mac 后自动待命"
    UserDefaults.standard.set(
      state == .enabled ? "enabled" : state == .requiresApproval ? "approval" : "off",
      forKey: "loginState")
  }
  @objc private func toggleLogin() {
    let service = SMAppService.mainApp
    do {
      if service.status == .enabled {
        try service.unregister()
      } else if service.status == .requiresApproval {
        SMAppService.openSystemSettingsLoginItems()
      } else {
        try service.register()
      }
    } catch {
      let a = NSAlert(error: error)
      a.messageText = "登录项未能更新"
      a.runModal()
    }
    refreshLogin()
  }
  private func startWatching() {
    let center = NSWorkspace.shared.notificationCenter
    for event in [
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
      NSWorkspace.didActivateApplicationNotification,
      NSWorkspace.didDeactivateApplicationNotification,
      NSWorkspace.didHideApplicationNotification,
    ] {
      center.addObserver(self, selector: #selector(workspaceEvent(_:)), name: event, object: nil)
    }
    let existing = processes().map { $0.processIdentifier }
    gate = ColdStart(existing: existing)
    prefs.set("coldOnly", forKey: "policy")
    prefs.set(existing.count, forKey: "existingAtStart")
    prefs.set(0, forKey: "launchPlays")
    prefs.set(0, forKey: "warmSkips")
    prefs.set("ready", forKey: "state")
    triggerRow.title = existing.isEmpty ? "待命 · 等待启动" : "已在运行 · 唤回时跳过"
  }
  @objc private func workspaceEvent(_ note: Notification) {
    guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
      app.bundleIdentifier == targetID
    else { return }
    let pid = app.processIdentifier
    if note.name == NSWorkspace.didTerminateApplicationNotification {
      gate.ended(pid)
      if playingPID == pid {
        record("进程已退出")
        cleanUp()
      }
      triggerRow.title = "待命 · 等待启动"
      return
    }
    guard !app.isTerminated else { return }
    let now = ProcessInfo.processInfo.systemUptime
    let playNow: Bool
    switch note.name {
    case NSWorkspace.didLaunchApplicationNotification:
      let active = app.isActive || NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
      playNow = gate.launched(pid, front: active, hidden: app.isHidden, now: now)
      if !active && !playNow && !app.isHidden {
        DispatchQueue.main.asyncAfter(deadline: .now() + ColdStart.activationDelay) {
          [weak self, weak app] in
          guard let self, let app, !app.isTerminated else { return }
          self.gate.settle(pid)
        }
      }
    case NSWorkspace.didActivateApplicationNotification:
      playNow = gate.activated(pid, now: now)
      if !playNow && gate.running(pid) && movieWindow == nil { noteWarmReturn() }
    default:
      gate.settle(pid)
      return
    }
    guard playNow, movieWindow == nil, token == nil else { return }
    playingPID = pid
    triggerRow.title = "上次触发 · 冷启动"
    prefs.set("cold", forKey: "lastTrigger")
    prefs.set(gate.plays, forKey: "launchPlays")
    show()
  }
  private func noteWarmReturn() {
    triggerRow.title = "已在运行 · 唤回时跳过"
    prefs.set(prefs.integer(forKey: "warmSkips") + 1, forKey: "warmSkips")
  }

  private var cursorWasHidden = false
  private var mediaTokens: [Any] = []
  private var didRequestTarget = false
  private var isLanding = false
  private var resultRow: NSMenuItem?
  private func record(_ result: String) {
    UserDefaults.standard.set(result, forKey: "lastTransition")
    resultRow?.title = "上次播放 · " + result
  }
  private var landing: Landing?
  private var surface: AVPlayerLayer?
  private var rootLayer: CALayer?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let bar = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    status = bar
    bar.button?.image = NSImage(
      systemSymbolName: "sparkles", accessibilityDescription: "Moonwake 启动动画")
    bar.button?.toolTip = "Moonwake Launch"
    let menu = NSMenu()
    func item(_ title: String, _ action: Selector?) -> NSMenuItem {
      let row = NSMenuItem(title: title, action: action, keyEquivalent: "")
      row.target = self
      menu.addItem(row)
      return row
    }
    _ = item("Moonwake Launch", nil)
    _ = item("已开启 · 仅冷启动时播放", nil)
    triggerRow = item("正在待命", nil)
    loginItem = item("登录 Mac 后自动待命", #selector(toggleLogin))
    refreshLogin()
    resultRow = item("动画已就绪", nil)
    menu.addItem(.separator())
    _ = item("打开 ChatGPT", #selector(play))
    _ = item("设置本地昵称…", #selector(editName))
    muteItem = item("静音", #selector(toggleSound))
    muteItem.state = muted ? .on : .off
    menu.addItem(.separator())
    _ = item("退出启动动画", #selector(stop))
    bar.menu = menu
    startWatching()
    // A login item only waits. Starting the helper while ChatGPT is already
    // running never arms the movie, even if all chat windows are closed.
    if SMAppService.mainApp.status != .enabled && !CommandLine.arguments.contains("--standby") {
      if processes().contains(where: { $0.isActive }) { noteWarmReturn() } else { play() }
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    if movieWindow == nil { play() }
    return true
  }
  @objc private func editName() {
    let alert = NSAlert()
    alert.messageText = "设置本地昵称"
    alert.informativeText = "仅用于片尾显示，最多 24 个字符。留空恢复 Welcome back。配音始终使用通用问候。"
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
    field.placeholderString = "Welcome back"
    field.stringValue = prefs.string(forKey: "nickname") ?? ""
    alert.accessoryView = field
    alert.window.initialFirstResponder = field
    alert.addButton(withTitle: "保存")
    alert.addButton(withTitle: "取消")
    NSApp.activate(ignoringOtherApps: true)
    if alert.runModal() == .alertFirstButtonReturn {
      let name = Greeting.clean(field.stringValue)
      if name.isEmpty {
        prefs.removeObject(forKey: "nickname")
      } else {
        prefs.set(name, forKey: "nickname")
      }
    }
  }
  @objc private func toggleSound() {
    muted.toggle()
    muteItem.state = muted ? .on : .off
    player?.isMuted = muted
    UserDefaults.standard.set(muted, forKey: "mute")
  }
  @objc private func stop() {
    cleanUp()
    NSApp.terminate(nil)
  }
  @objc private func play() {
    guard movieWindow == nil, !opening else { return }
    let active = processes()
    for app in active { gate.existing(app.processIdentifier) }
    if !active.isEmpty { noteWarmReturn() }
    // Launch first. The only route to automatic playback is a fresh launch notification.
    opening = true
    openTarget()
  }

  private func show() {
    guard movieWindow == nil else { return }
    let id = UUID()
    token = id
    prefs.set("playing", forKey: "state")
    didRequestTarget = false
    isLanding = false
    guard
      let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
        ?? NSScreen.main,
      let clip = Bundle.main.url(forResource: "Intro", withExtension: "mp4")
    else {
      finish(id)
      return
    }
    let win = MovieWindow(
      contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
    win.title = "Moonwake"
    win.setFrame(screen.frame, display: false)
    win.isReleasedWhenClosed = false
    win.hasShadow = false
    win.isOpaque = false
    win.backgroundColor = .clear
    win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
    win.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    win.skip = { [weak self] in self?.finish(id, fast: true) }
    win.quit = { [weak self] in self?.stop() }
    win.mute = { [weak self] in self?.toggleSound() }
    movieWindow = win
    let clipItem = AVPlayerItem(url: clip)
    let av = AVPlayer(playerItem: clipItem)
    player = av
    av.actionAtItemEnd = .pause
    av.isMuted = muted
    av.volume = 0.68
    let surface = AVPlayerLayer(player: av)
    surface.videoGravity = gravity(screen.frame.size)
    surface.frame = CGRect(origin: .zero, size: screen.frame.size)
    surface.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
    let root = CALayer()
    root.backgroundColor = NSColor.white.cgColor
    root.masksToBounds = true
    root.frame = CGRect(origin: .zero, size: screen.frame.size)
    root.isGeometryFlipped = false
    let host = NSView(frame: root.frame)
    host.layer = root
    host.wantsLayer = true
    win.contentView = host
    root.addSublayer(surface)
    self.surface = surface
    rootLayer = root
    landing = Landing(root: root, nickname: prefs.string(forKey: "nickname") ?? "")
    landing?.addProgress(over: root, item: clipItem)
    func boundary(_ seconds: Double, _ action: @escaping () -> Void) {
      let time = CMTime(seconds: seconds, preferredTimescale: 600)
      mediaTokens.append(
        av.addBoundaryTimeObserver(forTimes: [NSValue(time: time)], queue: .main, using: action))
    }
    boundary(7.48) { [weak self] in
      guard let self, self.token == id else { return }
      self.landing?.reveal()
    }
    boundary(8.64) { [weak self] in
      guard let self, self.token == id, self.playingPID != nil else { return }
      self.didRequestTarget = true
      self.returnToChat()
    }
    boundary(Flight.startTime) { [weak self] in self?.transition(id) }
    let center = NotificationCenter.default
    for name in [
      AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItem.failedToPlayToEndTimeNotification,
    ] {
      observers.append(
        center.addObserver(forName: name, object: clipItem, queue: .main) { [weak self] _ in
          self?.finish(id)
        })
    }
    NSApp.activate(ignoringOtherApps: true)
    win.makeKeyAndOrderFront(nil)
    win.orderFrontRegardless()
    NSCursor.hide()
    cursorWasHidden = true
    av.play()
    // Avoid a blank screen on a missing codec, stalled disk or media error.
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
      guard let self, self.token == id else { return }
      if !surface.isReadyForDisplay || clipItem.status == .failed { self.finish(id, fast: true) }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 12.5) { [weak self] in self?.finish(id) }
  }

  private func transition(_ id: UUID) {
    guard token == id, !isLanding, playingPID != nil, let win = movieWindow, let root = rootLayer,
      let surface, let landing
    else { return }
    guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier == targetID,
      app.processIdentifier == playingPID
    else {
      record("淡出（ChatGPT 未置前）")
      return
    }
    guard let target = chatWindow(on: win.frame, pid: app.processIdentifier) else {
      record("淡出（当前屏幕未找到主窗口）")
      return
    }
    isLanding = true
    player?.pause()
    landing.begin(
      over: root, surface: surface, layout: Flight(size: win.frame.size, target: target))
    DispatchQueue.main.asyncAfter(deadline: .now() + Flight.duration + 0.04) { [weak self] in
      guard let self, self.token == id else { return }
      self.record("已衔接侧栏")
      self.cleanUp()
    }
  }
  private func finish(_ id: UUID, fast: Bool = false) {
    guard token == id else { return }
    if fast { record("已跳过") }
    token = nil
    player?.pause()
    if playingPID != nil && !didRequestTarget { returnToChat() }
    guard let win = movieWindow else {
      cleanUp()
      return
    }
    NSAnimationContext.runAnimationGroup(
      { context in
        context.duration = fast ? 0.10 : 0.32
        win.animator().alphaValue = 0
      },
      completionHandler: { [weak self] in
        guard let self, self.movieWindow === win else { return }
        self.cleanUp()
      })
  }
  private func cleanUp() {
    token = nil
    for obs in observers { NotificationCenter.default.removeObserver(obs) }
    observers.removeAll()
    player?.pause()
    for entry in mediaTokens { player?.removeTimeObserver(entry) }
    mediaTokens.removeAll()
    landing = nil
    surface = nil
    rootLayer = nil
    player?.replaceCurrentItem(with: nil)
    player = nil
    movieWindow?.orderOut(nil)
    movieWindow?.close()
    movieWindow = nil
    playingPID = nil
    prefs.set("ready", forKey: "state")
    if cursorWasHidden {
      NSCursor.unhide()
      cursorWasHidden = false
    }
  }
  private func returnToChat() {
    guard let pid = playingPID, let app = processes().first(where: { $0.processIdentifier == pid })
    else { return }
    if #available(macOS 14.0, *) { NSApp.yieldActivation(to: app) }
    app.unhide()
    app.activate(options: [])
  }
  private func openTarget() {
    let workspace = NSWorkspace.shared
    guard
      let target = installedChatGPT()
        ?? workspace.urlForApplication(withBundleIdentifier: targetID),
      Bundle(url: target)?.bundleIdentifier == targetID
    else {
      opening = false
      problem("未找到新版 ChatGPT。请检查是否已安装 ChatGPT。")
      return
    }

    let config = NSWorkspace.OpenConfiguration()
    config.activates = true
    config.createsNewApplicationInstance = false
    if #available(macOS 14.0, *),
      let other = NSRunningApplication.runningApplications(withBundleIdentifier: targetID).first
    {
      NSApp.yieldActivation(to: other)
    }
    workspace.openApplication(at: target, configuration: config) { [weak self] app, error in
      DispatchQueue.main.async {
        self?.opening = false
        guard self?.movieWindow == nil else { return }
        if let error {
          self?.problem(error.localizedDescription)
        } else if let app {
          app.unhide()
          app.activate(options: [])
        }
      }
    }
  }
  private func problem(_ detail: String) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
      let alert = NSAlert()
      alert.messageText = "无法打开 ChatGPT"
      alert.informativeText = detail
      alert.runModal()
    }
  }
  func applicationWillTerminate(_ notification: Notification) {
    NSWorkspace.shared.notificationCenter.removeObserver(self)
    cleanUp()
    prefs.set("stopped", forKey: "state")
  }
}
if CommandLine.arguments.contains("--check") {
  guard let movie = Bundle.main.url(forResource: "Intro", withExtension: "mp4"),
    FileManager.default.isReadableFile(atPath: movie.path)
  else { exit(2) }
  precondition(gravity(CGSize(width: 2560, height: 1664)) == .resizeAspectFill)
  precondition(gravity(CGSize(width: 1920, height: 1080)) == .resizeAspectFill)
  precondition(gravity(CGSize(width: 3440, height: 1440)) == .resizeAspect)
  precondition(readArt("Moonwake") != nil)
  let root = CALayer()
  root.frame = CGRect(x: 0, y: 0, width: 1440, height: 900)
  guard let title = Landing(root: root, nickname: "") else { exit(3) }
  let surface = AVPlayerLayer()
  title.reveal()
  title.begin(
    over: root, surface: surface,
    layout: Flight(size: root.bounds.size, target: CGPoint(x: 56, y: 70)))
  print("PASS  opening resources, video gravity and title animation")
  exit(0)
}
let app = NSApplication.shared
let controller = Companion()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
