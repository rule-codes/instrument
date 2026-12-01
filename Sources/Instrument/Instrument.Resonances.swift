internal import Numeric
internal import Random

extension Instrument {
    /// A body's resonances, built one at a time: each one's drive along and across the top, and what each direction
    /// around the instrument hears of it, drawn by chance around the levels given.
    struct Resonances {
        let ears: Int
        /// What moves with each resonance at the bridge.
        let mass: Mass.Value<Double>
        /// How far an up pull moves a resonance, against an across pull.
        let upward: Double
        var modes: [Acoustics.Resonator.Mode] = []

        init(ears: Int, mass: Mass.Value<Double>, upward: Double) {
            self.ears = ears
            self.mass = mass
            self.upward = upward
        }
    }
}

extension Instrument.Resonances {
    /// A draw from the bell curve of mean 0 and spread 1.
    static func bell(using generator: inout some RandomNumberGenerator) -> Double {
        let first: Double = Swift.max(generator.unit(), 1e-12)
        let second: Double = generator.unit()
        return (-2 * Double.math.log(first)).squareRoot() * Double.math.cos(2 * Double.pi * second)
    }

    /// Plus or minus one, evenly.
    static func sign(using generator: inout some RandomNumberGenerator) -> Double {
        let draw: Double = generator.unit()
        return draw < 0.5 ? -1 : 1
    }

    /// Adds a resonance. `together` is how alike all directions hear it, from 0 (each its own) to 1 (all the same);
    /// `tint` scales what is heard; a `falling` resonance is heard by its speed, the others by how it quickens.
    mutating func add(
        _ frequency: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        strength: Double,
        loud: Double,
        together: Double,
        tint: Double,
        falling: Bool,
        using generator: inout some RandomNumberGenerator
    ) {
        let up = strength * upward * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let across = strength * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let shared = Self.bell(using: &generator)
        let heard = (0..<ears).map { _ -> Acoustics.Resonator.Mode.Heard in
            let gain =
                loud * tint
                * (together * shared + (1 - together * together).squareRoot() * Self.bell(using: &generator))
            return falling ? .init(moving: 0, turning: gain) : .init(moving: gain)
        }
        modes.append(
            .init(
                frequency: Frequency.hertz(frequency),
                decay: Decay.amount(Double.pi * frequency / sharpness.underlying),
                mass: mass,
                reach: 0,
                driven: [up, across],
                heard: heard
            )
        )
    }
}
