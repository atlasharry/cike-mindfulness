import XCTest
@testable import NowMindfulCore

final class AmbientLoopTests: XCTestCase {
    func testCancelledSelectionDoesNotDeliverAudioOrAffectReplay() async {
        for scene in Ambience.allCases {
            let abandoned = Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return scene.render(sampleRate: 24_000, seconds: 30)
            }
            let samples = await abandoned.value
            XCTAssertTrue(samples.isEmpty)
            XCTAssertEqual(scene.render(sampleRate: 8_000, seconds: 1).count, 16_000)
        }
    }

    func testUnavailableFormatsDoNotAllocateInvalidBuffers() {
        let invalid = [(0, 10), (-1, 5), (24_000, 0), (8_000, -2), (Int.max, 1), (48_000, Int.max)]
        for (rate, duration) in invalid {
            XCTAssertTrue(Ambience.rain.render(sampleRate: rate, seconds: duration).isEmpty)
        }
    }

    func testShortLoopsAreDeterministicAndStereo() {
        for scene in Ambience.allCases {
            let samples = scene.render(sampleRate: 8_000, seconds: 1)
            XCTAssertEqual(samples.count, 16_000)
            XCTAssertEqual(samples, scene.render(sampleRate: 8_000, seconds: 1))
            var difference: Float = 0
            for i in stride(from: 0, to: samples.count, by: 2) {
                difference += abs(samples[i] - samples[i + 1])
            }
            XCTAssertGreaterThan(difference / 8_000, 0.01)
        }
    }

    func testListeningLevelHeadroomAndLoopSeam() {
        for scene in Ambience.allCases {
            let output = scene.render(sampleRate: 24_000, seconds: 5)
            XCTAssertEqual(output.count, 240_000)
            XCTAssertTrue(output.allSatisfy { $0.isFinite && abs($0) <= 0.721 })
            for channel in 0...1 {
                var energy = 0.0, derivativeEnergy = 0.0
                for i in stride(from: channel, to: output.count - 2, by: 2) {
                    let sample = Double(output[i])
                    energy += sample * sample
                    let delta = Double(output[i + 2]) - sample
                    derivativeEnergy += delta * delta
                }
                let frames = Double(output.count / 2)
                XCTAssertEqual(sqrt(energy / frames), 0.08, accuracy: 0.012)
                // Compare the join against the natural changes in this same band of noise.
                let seam = abs(output[channel] - output[output.count - 2 + channel])
                XCTAssertLessThan(Double(seam), 4 * sqrt(derivativeEnergy / frames))
            }
        }
    }

    func testWavesBuildAndRecedeWhileRainStaysSteady() {
        func dynamicRange(_ scene: Ambience) -> Double {
            let output = scene.render(sampleRate: 12_000, seconds: 12)
            let windows = stride(from: 0, to: output.count, by: 12_000).map { start in
                output[start..<(start + 12_000)].reduce(0.0) { $0 + Double($1 * $1) }
            }
            return sqrt(windows.max()! / windows.min()!)
        }
        XCTAssertGreaterThan(dynamicRange(.shore), 2.0)
        XCTAssertLessThan(dynamicRange(.rain), 1.7)
    }
}
