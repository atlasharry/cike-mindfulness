import Foundation

/// Original, offline sound beds. Each render is deterministic and independent of audio hardware.
public enum Ambience: String, CaseIterable, Identifiable, Sendable {
    case rain, shore, forest
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .rain: "雨打树叶"
        case .shore: "海边远浪"
        case .forest: "林间风鸟"
        }
    }

    public var symbol: String {
        switch self {
        case .rain: "cloud.rain"
        case .shore: "water.waves"
        case .forest: "leaf"
        }
    }

    /// Interleaved left/right PCM. Render off the audio thread. The frame limit bounds
    /// a working buffer to about 48 MB, even with a malformed duration or sample rate.
    public func render(sampleRate: Int, seconds: Int) -> [Float] {
        guard !Task.isCancelled, (8_000...192_000).contains(sampleRate), seconds > 0,
              seconds <= 5_760_000 / sampleRate else { return [] }

        let frames = sampleRate * seconds
        let overlap = min(frames / 4, sampleRate)
        var samples = [Float](repeating: 0, count: 2 * (frames + overlap))
        let coefficients = Bands.filters(rate: sampleRate)
        // Constant noise power per Hz keeps the bed balanced with the detail
        // layers when apps request different output sample rates.
        let scale = sqrt(Float(sampleRate) / 24_000)
        var left = Air(seed: 0x619c_7501)
        var right = Air(seed: 0xc1bf_2386)
        // Update the wind and tide envelopes every 10 ms, interpolating between knots.
        let interval = sampleRate / 100
        var gains = spectrum(at: 0, duration: seconds)
        for start in stride(from: 0, to: frames + overlap, by: interval) {
            // A new selection may be waiting on the same serial renderer.
            guard !Task.isCancelled else { return [] }
            let end = min(start + interval, frames + overlap)
            let target = spectrum(at: Double(end) / Double(sampleRate), duration: seconds)
            let step = gains.step(toward: target, frames: end - start)
            for frame in start..<end {
                let l = left.sample(coefficients, gains)
                let r = right.sample(coefficients, gains)
                // A little common sound anchors the wide, diffuse bed in the middle.
                samples[frame * 2] = scale * (l + 0.24 * r)
                samples[frame * 2 + 1] = scale * (r + 0.24 * l)
                gains.advance(step)
            }
            gains = target
        }

        switch self {
        case .rain: rainDrops(into: &samples, rate: sampleRate)
        case .shore: break
        case .forest: birdCalls(into: &samples, rate: sampleRate)
        }
        guard !Task.isCancelled else { return [] }

        // The frame after the last frame becomes the first. Crossfade into the
        // head at equal power so even long runs have neither a click nor a dip.
        for frame in 0..<overlap {
            let angle = Double.pi * 0.5 * Double(frame) / Double(overlap)
            let head = Float(sin(angle)), tail = Float(cos(angle))
            let i = frame * 2, j = i + 2 * frames
            samples[i] = samples[i] * head + samples[j] * tail
            samples[i + 1] = samples[i + 1] * head + samples[j + 1] * tail
        }
        samples.removeLast(2 * overlap)

        // One gain for the entire loop preserves the quiet between waves.
        var energy = 0.0
        var peak: Float = 0
        for value in samples {
            energy += Double(value * value)
            peak = max(peak, abs(value))
        }
        let rms = Float(sqrt(energy / Double(samples.count)))
        let gain = min(0.08 / max(rms, 0.0001), 0.72 / max(peak, 0.0001))
        for i in samples.indices { samples[i] *= gain }
        return samples
    }

    private func spectrum(at t: Double, duration: Int) -> Bands {
        let breeze = 0.5 + 0.25 * sin(0.89 * t) + 0.16 * sin(1.51 * t + 1) + 0.09 * sin(3.7 * t)
        switch self {
        case .rain:
            let gust = 0.78 + breeze * 0.32
            return Bands(0.28, 0.37, 0.57 * gust, 0.72 * gust)
        case .shore:
            // Fit whole swells in the loop. The low rolling front precedes the
            // breaking crest, then a long retreat of foam across the sand.
            let period = 2 * Double.pi / Double(max(duration, 7))
            let cycles = (Double(duration) / 7).rounded()
            let phase = period * t * max(cycles, 1) + 0.46 * sin(period * t)
            let swell = 0.5 + 0.5 * cos(phase)
            let crest = pow(0.5 + 0.5 * cos(phase - 0.69), 4)
            let foam = 0.5 + 0.5 * cos(phase - 1.65)
            let wash = (0.34 * crest + 0.21 * foam) * (0.68 + breeze * 0.52)
            return Bands(0.37 + 0.62 * swell, 0.19 + 0.52 * crest + 0.21 * foam,
                             0.08 + wash, 0.035 + wash * 0.57)
        case .forest:
            let leaves = breeze * (0.77 + 0.15 * sin(t * 4.6) + 0.08 * sin(t * 8.7))
            return Bands(0.53 + 0.17 * breeze, 0.32 + 0.27 * breeze,
                             0.10 + 0.34 * leaves, 0.035 + 0.21 * leaves)
        }
    }

    /// Bursts of noise excite leaves of different sizes. A few of the close
    /// impacts have a rounder, longer resonance than the distant patter.
    private func rainDrops(into samples: inout [Float], rate: Int) {
        var random = Noise(state: 0x4970_c113)
        let hz = Double(rate)
        var start = 0
        while start < samples.count / 2 {
            guard !Task.isCancelled else { return }
            let close = random.unit() < 0.10
            let frequency = close ? 570 + random.unit() * 950 : 950 + random.unit() * 2_300
            let angle = 2 * Double.pi * frequency / hz
            let radius = exp(-frequency * (0.31 + random.unit() * 0.43) / hz)
            let a = Float(2 * radius * cos(angle)), b = Float(radius * radius)
            let excitation = Float(sin(angle) * sqrt(1 - radius * radius))
            let life = hz * (close ? 0.017 : 0.006) * (0.55 + random.unit())
            let decay = Float(exp(-1 / life))
            let attack = Float(exp(-22 / life))
            let pan = Float(random.unit()) * 0.90 + 0.05
            let left = sqrt(1 - pan), right = sqrt(pan)
            var level = Float((close ? 2.55 : 1.32) * (0.55 + random.unit()))
            var fast = level
            var last: Float = 0, previous: Float = 0
            let end = min(samples.count / 2, start + Int(life * 6))
            for frame in start..<end {
                let sound = a * last - b * previous + random.white() * excitation
                previous = last
                last = sound
                let impact = sound * (level - fast)
                samples[frame * 2] += impact * left
                samples[frame * 2 + 1] += impact * right
                level *= decay
                fast *= attack
            }
            start += 1 + Int(hz * random.unit() * 0.020)
        }
    }

    /// Short phrases with curved pitch, a breathy onset and faint reflections.
    private func birdCalls(into samples: inout [Float], rate: Int) {
        var random = Noise(state: 0xe411_7ac2)
        let hz = Double(rate)
        var start = Int(1.6 * hz)
        while start < samples.count / 2 {
            guard !Task.isCancelled else { return }
            let pan = Float(random.unit() * 0.78 + 0.11)
            let left = sqrt(1 - pan), right = sqrt(pan)
            let base = 1_170 + random.unit() * 860
            let calls = 2 + Int(random.unit() * 3)
            for _ in 0..<calls {
                let count = Int(hz * (0.11 + random.unit() * 0.22))
                let sweep = random.unit() * 0.42 - 0.29
                let height = 0.13 + random.unit() * 0.24
                let amplitude = 0.33 + random.unit() * 0.60
                let delay = Int(hz * 0.076)
                var phase = 0.0
                for i in 0..<count {
                    let frame = start + i
                    if frame >= samples.count / 2 { return }
                    let x = Double(i) / Double(count)
                    let contour = 1 + sweep * x + height * sin(Double.pi * x) + 0.018 * sin(27 * x)
                    phase += 2 * Double.pi * base * contour / hz
                    let envelope = amplitude * sin(Double.pi * x) * (1 - 0.49 * x)
                    let note = Float(sin(phase) * envelope) * (1 + 0.05 * random.white())
                    samples[frame * 2] += note * left
                    samples[frame * 2 + 1] += note * right
                    if frame + delay < samples.count / 2 {
                        let echo = 2 * (frame + delay)
                        samples[echo] += note * right * 0.16
                        samples[echo + 1] += note * left * 0.16
                    }
                }
                start += count + Int(hz * (0.07 + random.unit() * 0.22))
            }
            start += Int(hz * (3.9 + random.unit() * 4.6))
        }
    }
}

private struct Noise {
    var state: UInt32

    mutating func white() -> Float {
        state ^= state << 13
        state ^= state >> 17
        state ^= state << 5
        return Float(state >> 8) / 8_388_608 - 1
    }

    mutating func unit() -> Double { (Double(white()) + 1) * 0.5 }
}

private struct Bands {
    var low, body, leaf, air: Float

    init(_ low: Double, _ body: Double, _ leaf: Double, _ air: Double) {
        self.low = Float(low)
        self.body = Float(body)
        self.leaf = Float(leaf)
        self.air = Float(air)
    }

    static func filters(rate: Int) -> Bands {
        func pole(_ hz: Double) -> Double { 1 - exp(-2 * Double.pi * hz / Double(rate)) }
        return Bands(pole(105), pole(420), pole(1_450), pole(5_200))
    }

    func step(toward target: Self, frames: Int) -> Self {
        let n = Double(frames)
        return Bands(Double(target.low - low) / n, Double(target.body - body) / n,
                         Double(target.leaf - leaf) / n, Double(target.air - air) / n)
    }

    mutating func advance(_ step: Self) {
        low += step.low
        body += step.body
        leaf += step.leaf
        air += step.air
    }
}

private struct Air {
    var noise: Noise
    var high: Float = 0, mist: Float = 0, leaf: Float = 0
    var body: Float = 0, low: Float = 0, sub: Float = 0

    init(seed: UInt32) { noise = Noise(state: seed) }

    /// Split a softened noise source into overlapping bands. The final
    /// subtraction blocks DC and rolls off rumble below roughly 26 Hz.
    mutating func sample(_ pole: Bands, _ gain: Bands) -> Float {
        high += pole.air * (noise.white() - high)
        mist += pole.air * (high - mist)
        leaf += pole.leaf * (mist - leaf)
        body += pole.body * (leaf - body)
        low += pole.low * (body - low)
        sub += (pole.low * 0.25) * (low - sub)
        return 15 * gain.low * (low - sub) + 7.5 * gain.body * (body - low)
            + 4 * gain.leaf * (leaf - body) + 3 * gain.air * (mist - leaf)
    }
}
