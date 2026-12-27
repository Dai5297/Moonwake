import Foundation

// Only a process launch can arm playback. No window IDs, window lifecycle
// events, or visibility changes participate in the decision.
struct ColdStart {
  private var known = Set<Int32>()
  private var pending: (id: Int32, until: TimeInterval)?
  private var recentActivation: (id: Int32, at: TimeInterval)?
  private(set) var plays = 0
  static let activationDelay = 0.75

  init(existing: [Int32] = []) { known = Set(existing) }
  func running(_ id: Int32) -> Bool { known.contains(id) }

  mutating func launched(_ id: Int32, front: Bool, hidden: Bool, now: TimeInterval) -> Bool {
    guard id > 0, known.insert(id).inserted else { return false }
    pending = nil
    guard !hidden else { return false }
    // The two NSWorkspace notifications can arrive in either order.
    if front
      || (recentActivation?.id == id && now - (recentActivation?.at ?? now) <= Self.activationDelay)
    {
      plays += 1
      return true
    }
    pending = (id, now + Self.activationDelay)
    return false
  }

  mutating func activated(_ id: Int32, now: TimeInterval) -> Bool {
    if !known.contains(id) { recentActivation = (id, now) }
    guard let p = pending, p.id == id else { return false }
    pending = nil
    guard now <= p.until else { return false }
    plays += 1
    return true
  }

  mutating func settle(_ id: Int32) {
    if pending?.id == id { pending = nil }
    if recentActivation?.id == id { recentActivation = nil }
  }
  mutating func ended(_ id: Int32) {
    known.remove(id)
    settle(id)
  }
  mutating func existing(_ id: Int32) {
    known.insert(id)
    settle(id)
  }
}
