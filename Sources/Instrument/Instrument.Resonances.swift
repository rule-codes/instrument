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

    /// The mean of 0.5 + 0.8 |N|, N a draw from the bell curve: the size a resonance's drive is drawn around, against
    /// its strength.
    static let mean = 0.5 + 0.8 * (2 / Double.pi).squareRoot()

    /// Takes one resonance's draws. WHY: every way of adding a resonance takes these same draws in this same order,
    /// whether it uses them or not, so that what the bridge feels of a body is the same for a seed however the body is
    /// heard. The strings' bow forces and finger places are fitted on what the bridge feels.
    func drawn(strength: Double, using generator: inout some RandomNumberGenerator) -> Draw {
        let up = strength * upward * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let across = strength * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let shared = Self.bell(using: &generator)
        let own = (0..<ears).map { _ in Self.bell(using: &generator) }
        return Draw(up: up, across: across, shared: shared, own: own)
    }

    mutating func append(
        _ frequency: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        driven draw: Draw,
        heard: [Acoustics.Resonator.Mode.Heard]
    ) {
        modes.append(
            .init(
                frequency: Frequency.hertz(frequency),
                decay: Decay.amount(Double.pi * frequency / sharpness.underlying),
                mass: mass,
                reach: 0,
                driven: [draw.up, draw.across],
                heard: heard
            )
        )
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
        let draw = drawn(strength: strength, using: &generator)
        let heard = draw.own.map { own -> Acoustics.Resonator.Mode.Heard in
            let gain =
                loud * tint
                * (together * draw.shared + (1 - together * together).squareRoot() * own)
            return falling ? .init(moving: 0, turning: gain) : .init(moving: gain)
        }
        append(frequency, sharpness: sharpness, driven: draw, heard: heard)
    }

    /// Adds a resonance that no draw changes the sound of: every direction hears it alike, by how it quickens, as a
    /// source small against the wavelength is heard. `loud` is what is heard of it when the bridge drives it across
    /// the top by its strength times `mean`; below zero it breathes in where the others breathe out.
    ///
    /// WHY: the drive is a draw of chance, and stays one (see `drawn`). What is heard is divided by that draw, so the
    /// pressure a newton of pull across the top raises through this resonance is `loud` × `strength` × `mean` over
    /// `mass`, times how the resonance answers, in size and in sign, on every seed. That product is what a recording
    /// fits.
    mutating func add(
        _ frequency: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        strength: Double,
        fixed loud: Double,
        using generator: inout some RandomNumberGenerator
    ) {
        let draw = drawn(strength: strength, using: &generator)
        let gain = loud * Self.mean * strength / draw.across
        append(
            frequency,
            sharpness: sharpness,
            driven: draw,
            heard: [Acoustics.Resonator.Mode.Heard](repeating: .init(moving: gain), count: ears)
        )
    }

    /// Adds a resonance of a dense row, heard by its speed, as a source large against the wavelength is heard. What
    /// is heard has two parts. The `direct` part goes with the resonance's own drive across the top, in sign and in
    /// size, and is the same in every direction: summed over the row it is the sound of the top moving with the
    /// bridge, and it is smooth from seed to seed. The `scattered` part is a draw of chance, alike in all directions
    /// by `together` (0, each its own, to 1, all the same): it is the rest of the body, and gives the row its peaks and
    /// dips.
    mutating func add(
        _ frequency: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        strength: Double,
        direct: Double,
        scattered: Double,
        together: Double,
        using generator: inout some RandomNumberGenerator
    ) {
        let draw = drawn(strength: strength, using: &generator)
        let going = direct * draw.across / (strength * Self.mean)
        let heard = draw.own.map { own -> Acoustics.Resonator.Mode.Heard in
            let chance = together * draw.shared + (1 - together * together).squareRoot() * own
            return .init(moving: 0, turning: going + scattered * chance)
        }
        append(frequency, sharpness: sharpness, driven: draw, heard: heard)
    }
}
