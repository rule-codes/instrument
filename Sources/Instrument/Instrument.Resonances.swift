internal import Numeric
internal import Standard_Library_Extensions

extension Instrument {
    struct Resonances {
        let ears: Int
        let mass: Mass.Value<Double>
        let upward: Double
        var modes: [Acoustics.Resonator.Mode] = []

        init(ears: Cardinal, mass: Mass.Value<Double>, upward: Double) {
            self.ears = Swift.max(Int(clamping: ears), 0)
            self.mass = mass
            self.upward = upward
        }
    }
}

extension Instrument.Resonances {
    static func bell(using generator: inout some RandomNumberGenerator) -> Double {
        let first: Double = Swift.max(generator.unit(), 1e-12)
        let second: Double = generator.unit()
        return (-2 * Double.math.log(first)).squareRoot() * Double.math.cos(2 * Double.pi * second)
    }

    static func sign(using generator: inout some RandomNumberGenerator) -> Double {
        let draw: Double = generator.unit()
        return draw < 0.5 ? -1 : 1
    }

    static let mean = 0.5 + 0.8 * (2 / Double.pi).squareRoot()

    func drawn(strength: Double, using generator: inout some RandomNumberGenerator) -> Draw {
        let up = strength * upward * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let across = strength * (0.5 + 0.8 * Self.bell(using: &generator).magnitude) * Self.sign(using: &generator)
        let shared = Self.bell(using: &generator)
        return Draw(up: up, across: across, shared: shared)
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
        let heard = (0..<ears).map { _ -> Acoustics.Resonator.Mode.Heard in
            let own = Self.bell(using: &generator)
            let gain =
                loud * tint
                * (together * draw.shared + (1 - together * together).squareRoot() * own)
            return falling ? .init(moving: 0, turning: gain) : .init(moving: gain)
        }
        append(frequency, sharpness: sharpness, driven: draw, heard: heard)
    }

    mutating func add(
        _ frequency: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        strength: Double,
        fixed loud: Double,
        using generator: inout some RandomNumberGenerator
    ) {
        let draw = drawn(strength: strength, using: &generator)
        for _ in 0..<ears { _ = Self.bell(using: &generator) }
        let gain = loud * Self.mean * strength / draw.across
        append(
            frequency,
            sharpness: sharpness,
            driven: draw,
            heard: [Acoustics.Resonator.Mode.Heard](repeating: .init(moving: gain), count: ears)
        )
    }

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
        let heard = (0..<ears).map { _ -> Acoustics.Resonator.Mode.Heard in
            let own = Self.bell(using: &generator)
            let chance = together * draw.shared + (1 - together * together).squareRoot() * own
            return .init(moving: 0, turning: going + scattered * chance)
        }
        append(frequency, sharpness: sharpness, driven: draw, heard: heard)
    }
}
