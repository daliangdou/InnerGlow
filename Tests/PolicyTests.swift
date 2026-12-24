import Foundation

@main struct Checks {
    static func main() {
        var total = 0
        var accepted = 0
        for mask in 0..<32 {
            let flags = (0..<5).map { (mask & (1 << $0)) != 0 }
            let current = ScreenState(
                isBuiltIn: flags[0], main: flags[1], mirrored: flags[2], active: flags[3],
                externalMain: flags[4])
            if current.eligible {
                accepted += 1
                precondition(mask == 25)
            }
            total += 1
        }
        precondition(accepted == 1)
        for mask in 0..<64 {
            let flags = (0..<6).map { (mask & (1 << $0)) != 0 }
            let op = Operation(otherVersion: flags[0], suspended: flags[1], targetAvailable: flags[2])
            let expected = mask & 7 == 4
            precondition(op.mayControl == expected)
            precondition(op.mayPlay(enabled: flags[3], lowPower: flags[4], covered: flags[5]) == (mask == 12))
        }
        for v in [0, 5, 15, 64, 180, 3599, 3600] { precondition(Operation.normalized(seconds: v) == v) }
        for v in [-1, 1, 4, 3601, Int.max] { precondition(Operation.normalized(seconds: v) == 180) }
        print("Passed 64 combinations including legacy coexistence, power, blackout and playback gates.")
        var clock = AwayTimer(seconds: 180)
        for t in 1...600 { precondition(!clock.observe(inside: true, now: Double(t))) }
        precondition(!clock.observe(inside: false, now: 601))
        precondition(!clock.observe(inside: false, now: 780.99))
        precondition(clock.observe(inside: false, now: 781))
        precondition(!clock.observe(inside: true, now: 782))
        precondition(!clock.observe(inside: false, now: 784))
        precondition(!clock.observe(inside: true, now: 963))
        precondition(!clock.observe(inside: false, now: 964))
        precondition(clock.observe(inside: false, now: 1144))
        clock.clear()
        precondition(!clock.observe(inside: false, now: 2500))
        clock.seconds = 0
        precondition(!clock.observe(inside: false, now: 9000))
        print("Passed boundary, re-entry, disabled mode and disconnected screen tests.")
        print(
            "Passed", total, "combinations. Only the extended, active, built-in secondary screen qualifies.")
    }
}
