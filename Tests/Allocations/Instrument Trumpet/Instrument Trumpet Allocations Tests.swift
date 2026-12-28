#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Instrument
    import Instrument_Trumpet
    import Testing

    private struct Seeded: RandomNumberGenerator {
        var state: UInt64 = 7

        mutating func next() -> UInt64 {
            state = state &* 0x5851_f42d_4c95_7f2d &+ 0x1405_7b7e_f767_814f
            return state ^ (state >> 32)
        }
    }

    extension Allocations {
        @Test
        func `Instrument.Trumpet.sounding(on:at:strength:) makes no allocation`() throws {
            let trumpet = Instrument.Trumpet()
            let tube = try trumpet.tube(sounding: 440, every: 0x1p-16)
            Self.record("Instrument.Trumpet.sounding(on:at:strength:)", expected: 0) {
                Benchmark.consume(trumpet.sounding(on: tube, at: 440, strength: 0.5))
            }
        }

        @Test
        func `Instrument.Trumpet.Sounding.advance(blown:bent:using:) makes no allocation`() throws {
            let trumpet = Instrument.Trumpet()
            var sounding = trumpet.sounding(on: try trumpet.tube(sounding: 440, every: 0x1p-16), at: 440, strength: 0.5)
            var generator = Seeded()
            Self.record("Instrument.Trumpet.Sounding.advance(blown:bent:using:)", expected: 0) {
                sounding.advance(blown: 1_000, using: &generator)
            }
        }
    }
#endif
