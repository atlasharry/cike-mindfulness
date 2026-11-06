import Foundation
@main struct SessionTests {
static func main() {
 var clock = PracticeClock(duration: 30)
 clock.resume(at: 100)
 assert(clock.elapsed(at: 105) == 5)
 clock.pause(at: 105)
 assert(clock.elapsed(at: 130) == 5)
 clock.resume(at: 150)
 assert(clock.elapsed(at: 155) == 10)
 clock.resume(at: 156)
 assert(clock.elapsed(at: 160) == 15)
 assert(!clock.isComplete(at: 160))
 assert(clock.elapsed(at: 200) == 30)
 assert(clock.isComplete(at: 200))
 clock.pause(at: 200)
 clock.resume(at: 300)
 assert(clock.elapsed(at: 400) == 30)
 print("PASS: active elapsed, background pause, repeated resume, completion clamp")
}
}
