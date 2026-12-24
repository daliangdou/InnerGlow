import Foundation

struct ScreenState {
    let isBuiltIn: Bool
    let main: Bool
    let mirrored: Bool
    let active: Bool
    let externalMain: Bool
    var eligible: Bool {
        isBuiltIn && !main && !mirrored && active && externalMain
    }
}

/// Monotonic time. Returning to the built-in display or a display request clears the countdown.
/// Activity on the external display has no effect on the deadline.
struct AwayTimer {
    var seconds: TimeInterval
    private(set) var leftAt: TimeInterval?
    mutating func observe(inside: Bool, now: TimeInterval) -> Bool {
        if inside || seconds <= 0 {
            leftAt = nil
            return false
        }
        if leftAt == nil { leftAt = now }
        return now - (leftAt ?? now) >= seconds
    }
    mutating func clear() { leftAt = nil }
}

struct Operation {
    let otherVersion: Bool
    let suspended: Bool
    let targetAvailable: Bool

    var mayControl: Bool { !otherVersion && !suspended && targetAvailable }
    func mayPlay(enabled: Bool, lowPower: Bool, covered: Bool) -> Bool {
        mayControl && enabled && !lowPower && !covered
    }
    static func normalized(seconds: Int) -> Int {
        guard seconds != 0 else { return 0 }
        return (5...3600).contains(seconds) ? seconds : 180
    }
}
