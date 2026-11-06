import Foundation

@main struct MotionDriverChecks {
    static func main() {
        var clock = MotionDriver()
        assert(!clock.isRunning && clock.time(at: 100) == 0)
        clock.setRunning(true, at: 100)
        assert(clock.time(at: 104) == 4)
        clock.setRunning(true, at: 105)
        assert(clock.time(at: 106) == 6, "Repeated resume must not reset the origin.")
        clock.setRunning(false, at: 107)
        assert(!clock.isRunning && clock.time(at: 200) == 7)
        clock.setRunning(false, at: 201)
        assert(clock.time(at: 202) == 7, "Repeated pause must not add inactive time.")
        clock.setRunning(true, at: 300)
        assert(clock.time(at: 302) == 9, "Resume continues from the frozen phase.")
        clock.setRunning(false, at: 303)
        assert(clock.time(at: 600) == 10)
        print("PASS: monotonic active time, repeated lifecycle events, frozen phase, seamless resume")
    }
}
