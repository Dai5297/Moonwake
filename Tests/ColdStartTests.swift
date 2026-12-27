import Foundation

@main
struct Tests {
  static func main() {
    // Installing the helper while ChatGPT is running, with or without a window.
    var g = ColdStart(existing: [10])
    precondition(!g.activated(10, now: 0))
    precondition(!g.launched(10, front: true, hidden: false, now: 0.1))
    for i in 1...200 {
      precondition(!g.activated(10, now: Double(i)))
      g.settle(10)
    }
    precondition(g.plays == 0)
    print("PASS  existing process, 200 activations after close/minimize/switch")
    g.ended(10)
    precondition(g.launched(20, front: true, hidden: false, now: 201))
    precondition(!g.activated(20, now: 201.1))
    precondition(!g.launched(20, front: true, hidden: false, now: 201.2))
    g.ended(10)
    precondition(!g.activated(20, now: 202))
    precondition(g.plays == 1)
    g.ended(20)
    precondition(!g.launched(21, front: false, hidden: false, now: 203))
    precondition(g.activated(21, now: 203.12))
    precondition(!g.activated(21, now: 205))
    g.ended(21)
    precondition(!g.activated(22, now: 206))
    precondition(g.launched(22, front: false, hidden: false, now: 206.02))
    precondition(!g.activated(22, now: 207))
    precondition(g.plays == 3)
    print("PASS  cold starts, notifications in either order, no duplicate play")
    g.ended(22)
    precondition(!g.launched(23, front: false, hidden: true, now: 208))
    precondition(!g.activated(23, now: 208.01))
    g.ended(23)
    precondition(!g.launched(24, front: false, hidden: false, now: 210))
    precondition(!g.activated(24, now: 213))
    precondition(!g.activated(24, now: 250))
    g.ended(24)
    precondition(!g.launched(25, front: false, hidden: false, now: 251))
    g.settle(25)
    precondition(!g.activated(25, now: 251.1))
    g.ended(25)
    g.existing(26)
    precondition(!g.activated(26, now: 252))
    precondition(!g.launched(26, front: true, hidden: false, now: 252))
    precondition(g.plays == 3)
    g.ended(26)
    precondition(g.launched(26, front: true, hidden: false, now: 253))
    precondition(g.plays == 4)
    print("PASS  hidden launches, background return, manual warm open, PID reuse")
  }
}
