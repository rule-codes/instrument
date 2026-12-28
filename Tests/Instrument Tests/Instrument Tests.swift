import Foundation
import Instrument
import Instrument_Kettledrum
import Numeric
import Rational
import Signal
import Testing
import Thread

@Suite(Simulations())
enum `Instrument Tests` {}

struct Simulations: SuiteTrait, TestTrait, TestScoping {
    static let threads = Thread.Executor.Stealing()

    var isRecursive: Bool { true }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        guard test.timeLimit == nil else { return try await function() }
        try await withTaskExecutorPreference(Self.threads) { try await function() }
    }
}

extension `Instrument Tests` {
    @Test static func `A test without a time limit leaves the shared pool to the tests with one`() {
        #expect(Simulations.threads.isIsolatingCurrentContext() == true)
    }
}

extension `Instrument Tests` {
    @Suite struct Kettledrum {}

    struct Seeded: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9e37_79b9_7f4a_7c15
            var z = state
            z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
            z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
            return z ^ (z >> 31)
        }
    }

    #if DEBUG
        static let optimized = false
    #else
        static let optimized = true
    #endif

    static func cents(of trace: [Double], near wanted: Double) -> Double? {
        do {
            let signal = try Signal(rate: Rate(Integer(96_000)), channels: [trace])
            let seconds = Double(trace.count) / 96_000
            let hop = try Rational(numerator: Integer(5), denominator: 1000)
            let end = try Rational(numerator: Integer(Int(seconds * 1000)), denominator: 1000)
            let track = try signal.intonation(of: wanted, from: Rational(Integer(0)), to: end, every: hop)
            return track.median
        } catch {
            return nil
        }
    }

    static func metres(_ scalar: Double) -> Space::Space.Length<Space.Physical, Double> { Space.Physical.metres(scalar) }

    fileprivate static let ears: [Vector<3, Double>] = [
        Vector(x: 0, y: 0, z: 1),
        Vector(x: sin(0.9), y: 0, z: cos(0.9)),
        Vector(x: sin(0.9) * cos(1.6), y: sin(0.9) * sin(1.6), z: cos(0.9)),
    ]
}

extension `Instrument Tests`.Kettledrum {
    @Test func `The drum sounds its pitch and the measured ratios above it`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        let modes = drum.head.modes(below: 500)
        func frequency(_ diameters: Cardinal, _ circles: Cardinal) -> Double {
            drum.frequency(of: modes.first { $0.diameters == diameters && $0.circles == circles }!).underlying
        }
        #expect(frequency(1, 1) == 138.6)
        #expect(
            abs(drum.head.frequency(of: modes.first { $0.diameters == 1 && $0.circles == 1 }!).underlying - 138.6)
                < 1e-9
        )
        #expect(frequency(2, 1) == 1.50 * 138.6)
        #expect(frequency(0, 1) == 0.81 * 138.6)
        #expect(drum.head.tension > 2_000 && drum.head.tension < 6_000)
    }

    @Test func `A lower tuning rings longer, and modes with a circle inside die soonest`() {
        let low = Instrument.Kettledrum(sounding: 110, radius: 0.32)
        let high = Instrument.Kettledrum(sounding: 172, radius: 0.32)
        func mode(_ drum: Instrument.Kettledrum, _ diameters: Cardinal, _ circles: Cardinal) -> Acoustics.Membrane.Mode {
            drum.head.modes(below: 700).first { $0.diameters == diameters && $0.circles == circles }!
        }
        #expect(low.decay(of: mode(low, 1, 1)) < high.decay(of: mode(high, 1, 1)))
        #expect(high.decay(of: mode(high, 2, 1)) < high.decay(of: mode(high, 1, 1)))
        #expect(high.decay(of: mode(high, 0, 2)) > high.decay(of: mode(high, 2, 1)))
    }

    @Test func `The same draws give the same drum, and every mode with diameters comes as a close pair`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        var first = `Instrument Tests`.Seeded(state: 7)
        var again = `Instrument Tests`.Seeded(state: 7)
        var other = `Instrument Tests`.Seeded(state: 8)
        let modes = drum.modes(heard: `Instrument Tests`.ears, below: 1_200, using: &first)
        #expect(modes == drum.modes(heard: `Instrument Tests`.ears, below: 1_200, using: &again))
        #expect(modes != drum.modes(heard: `Instrument Tests`.ears, below: 1_200, using: &other))
        #expect(modes.allSatisfy { $0.heard.count == 3 })
        let principal = modes.filter { abs($0.frequency.underlying / 138.6 - 1) < 0.004 }
        #expect(principal.count == 2)
        #expect(principal[0].frequency != principal[1].frequency)
        #expect(modes.count > 60)
    }

    @Test func `A stroke never gains energy, and a harder one leaves the head sooner`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        func stroke(_ speed: Double) -> (touched: Int, grew: Int, loudest: Double) {
            var generator = `Instrument Tests`.Seeded(state: 3)
            var resonator = drum.resonator(
                heard: `Instrument Tests`.ears,
                below: 2_500,
                every: 1 / 48_000.0,
                using: &generator
            )
            resonator.strike(with: Instrument.Kettledrum.felt, at: Velocity.amount(speed))
            var last = resonator.energy
            var touched = 0
            var grew = 0
            var loudest = 0.0
            for _ in (0..<4_800) {
                resonator.advance()
                let energy = resonator.energy
                if energy > last * (1 + 1e-11) { grew += 1 }
                last = energy
                if resonator.touching { touched += 1 }
                loudest = max(loudest, abs(resonator.heard[1]))
            }
            return (touched, grew, loudest)
        }
        let soft = stroke(0.7)
        let hard = stroke(5)
        #expect(soft.grew == 0 && hard.grew == 0)
        #expect(hard.touched < soft.touched)
        #expect(hard.touched > 96 && soft.touched < 480)
        #expect(hard.loudest > 4 * soft.loudest)
    }
}

extension `Instrument Tests`.Kettledrum {
    @Test func `The head is pulled by a surface tension`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        let tension: Tension.Surface.Value<Double> = drum.head.tension
        #expect(tension > Tension.Surface.amount(2_000) && tension < Tension.Surface.amount(6_000))
    }
}

extension `Instrument Tests`.Kettledrum {
    @Test func `No mode of the drum lies below a hertz`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        var generator = `Instrument Tests`.Seeded(state: 7)
        #expect(drum.modes(heard: `Instrument Tests`.ears, below: 1, using: &generator).isEmpty)
    }
}

extension `Instrument Tests` {
    @Suite struct `Cited losses` {
        @Test func `A fingertip grips a string as skin does in Chadefaux et al. (2013, Table II)`() {
            let measured = [0.99, 0.99, 0.97, 0.91, 0.87, 0.99, 0.97, 0.98]
            let mean = measured.reduce(0, +) / Double(measured.count)
            #expect(abs(Instrument.Loss.skin.underlying - mean) < 0.005)
            #expect(Instrument.Contrabass().tip.friction == Instrument.Loss.skin)
            #expect(Instrument.Lute().tip.friction == Instrument.Loss.skin)
        }
    }
}

extension `Instrument Tests`.Kettledrum {
    @Test func `Each pair is one shape at two turns: the higher first, and every ear at one tilt gets their whole between them`() {
        let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
        var generator = `Instrument Tests`.Seeded(state: 7)
        let modes = drum.modes(heard: `Instrument Tests`.ears, below: 1_200, using: &generator)
        var pairs = 0
        for (first, second) in zip(modes, modes.dropFirst()) where first.decay == second.decay {
            pairs += 1
            #expect(first.frequency > second.frequency)
            let (near, far) = (first.heard.map { $0.moving + $0.turning }, second.heard.map { $0.moving + $0.turning })
            let whole = near[1] * near[1] + far[1] * far[1]
            #expect(whole > 0)
            #expect(abs((near[2] * near[2] + far[2] * far[2]) / whole - 1) < 1e-9)
            #expect(abs(near[1] * second.reach - far[1] * first.reach) <= 1e-9 * (whole * (first.reach * first.reach + second.reach * second.reach)).squareRoot())
            #expect(near[1] != near[2])
        }
        #expect(pairs > 20)
    }
}
