import Foundation

@main
struct Tests {
  static func main() {
    precondition(Greeting.text("") == "Welcome back")
    precondition(Greeting.text("  \n  ") == "Welcome back")
    precondition(Greeting.text("  Luna\n 星  ") == "Welcome back, Luna 星")
    precondition(Greeting.clean(String(repeating: "月", count: 72)).count == 24)
    precondition(Greeting.clean("\u{0}Moon\u{202E}") == "Moon")
    for width in [1280, 1512, 1920, 2560, 3440] {
      let screen = CGRect(x: -width, y: 100, width: width, height: 1080)
      let window = CGRect(x: screen.minX + 100, y: 160, width: 920, height: 620)
      let target = Flight.windowTarget(window: window, screen: screen)!
      precondition(target == CGPoint(x: 156, y: 129.5))
      precondition(
        Flight.windowTarget(window: window.offsetBy(dx: 4000, dy: 0), screen: screen) == nil)
      precondition(Flight.windowTarget(window: .zero, screen: screen) == nil)
      let flight = Flight(size: screen.size, target: target)
      var previous = flight.sample(0)
      precondition(
        previous.center.x == screen.width / 2 && previous.mark == 1 && previous.backdrop == 1)
      for i in 1...120 {
        let pose = flight.sample(CGFloat(i) / 120)
        precondition(pose.diameter <= previous.diameter && pose.center.x <= previous.center.x)
        precondition(
          pose.mark <= previous.mark && pose.backdrop <= previous.backdrop
            && pose.title <= previous.title)
        previous = pose
      }
      precondition(
        previous.center == target && previous.mark == 0 && previous.backdrop == 0
          && previous.title == 0)
    }
    print("PASS  nickname defaults, Unicode, five screen sizes and off-screen fallback")
  }
}
