internal import Numeric
import Product_Macro
internal import Standard_Library_Extensions

extension Instrument {
    @Memberwise
    @frozen public struct Contrabass: Hashable, Sendable {
        public var length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(1.06)
        public var ringing: Ringing = .fitted(.init(low: Time.Duration.seconds(24), high: Time.Duration.seconds(0.8), top: Frequency.hertz(2_500)))
        public var mass: Mass.Value<Double> = Mass.kilograms(36)
        public var upward: Double = 0.5
        public var sharpness: Loss::Loss.Quality.Value<Double> = Loss::Loss.Quality.amount(38)
        public var tip: Loss = .init(damping: Slowness.amount(13.5), friction: Loss.skin, creep: Velocity.amount(0.000094))
        public var rubbing: Loss = .init(damping: Slowness.amount(1), friction: Friction.amount(0.1), creep: Velocity.amount(0.001))
    }
}

extension Instrument.Contrabass {
    static let courses = Instrument.Strung<(pitch: Double, tension: Double, stiffening: Double, shortening: Double)>(
        [(41.2034, 310, 3.0e-4, 0.00826), (55.0, 300, 2.0e-4, 0.00790), (73.4162, 290, 1.5e-4, 0.00766)],
        last: (97.9989, 290, 1.0e-4, 0.00750)
    )

    static let reach = 0.86
    static let gap = (nut: 0.0008, rise: 0.0062, hollow: 0.0012)

    static let low: [(frequency: Double, sharpness: Double, strength: Double, area: Double)] = [
        (65, 5, 1.6, 2.413), (110, 9, 1.6, 0.3248), (154, 26, 1.6, 0.4083),
    ]

    static let areas = (below: 1.114, above: 0.1114)

    static let lowest = (frequency: 65.0, gain: 10.0)

    static let colour: [(frequency: Double, gain: Double)] = [
        (103, -1), (130, 23), (146, 2), (207, 15), (233, -15), (261, 24), (293, 14), (329, 1), (369, 11),
        (415, 12), (466, 11), (523, 26), (587, 26), (659, 4), (739, 18), (830, 1), (932, 6), (1_046, 21), (1_174, 9),
        (1_318, 14), (1_479, 26), (1_661, 26), (1_864, 26), (2_093, 26), (2_600, 16),
    ]

    static func coloured(_ frequency: Double) -> Double {
        var low = (frequency: lowest.frequency / 2, gain: lowest.gain)
        var high = lowest
        for next in colour where frequency > high.frequency { (low, high) = (high, next) }
        let along = Double.math.log2(frequency / low.frequency) / Double.math.log2(high.frequency / low.frequency)
        let gain = low.gain + (high.gain - low.gain) * Swift.min(Swift.max(along, 0), 1)
        return Double.math.pow(10, gain / 20)
    }

    static func share(at frequency: Double) -> Double {
        let climb = Swift.min(1, Swift.max(0, Double.math.log2(frequency / 400) / Double.math.log2(650.0 / 400)))
        return frequency < 1_300 ? (0.16 + 0.14 * climb) / 0.3 : Double.math.pow(1_300 / frequency, 2.5)
    }

    public static var strings: Cardinal { Cardinal(UInt(bitPattern: courses.all.count)) }

    public static var open: [Pitch] {
        [Pitch(.e, octave: 1), Pitch(.a, octave: 1), Pitch(.d, octave: 2), Pitch(.g, octave: 2)]
    }

    public static func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        let place = place.underlying
        let along = Swift.min(place / reach, 1)
        return Space.Physical.metres(
            gap.nut + gap.rise * place / reach + gap.hollow * Double.math.sin(Double.pi * along)
        )
    }

    static let depth = Space.Physical.metres(0x1p-10)

    public var board: Acoustics.String.Board {
        Acoustics.String.Board(
            reach: Space.Physical.metres(Self.reach),
            contact: Contact(pushing: Force.newtons(195_312.5), at: Self.depth),
            friction: rubbing.friction,
            creep: rubbing.creep,
            damping: rubbing.damping,
            clearance: Self.clearance
        )
    }

    static let steel = 1.17e-3 / (Double.pi * 0.43e-3 * 0.43e-3 / 4)

    public func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>) throws(Instrument.Error) -> Acoustics.String {
        try string(Self.courses[course], every: interval)
    }

    func string(
        _ course: (pitch: Double, tension: Double, stiffening: Double, shortening: Double),
        every interval: Time.Duration.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.String {
        let length = length.underlying
        let tension = Force.newtons(course.tension)
        let density = Density.Linear.amount(course.tension / (4 * length * length * course.pitch * course.pitch))
        let stiffness = Rigidity.Flexural.amount(
            course.stiffening * course.tension * length * length / (Double.pi * Double.pi)
        )
        switch ringing {
        case .physical:
            let diameter = (4 * density.underlying / (Double.pi * Self.steel)).squareRoot()
            return Acoustics.String(
                length: self.length,
                tension: tension,
                density: density,
                stiffness: stiffness,
                losses: .steel(diameter: Space.Physical.metres(diameter)),
                board: board,
                every: interval
            )

        case .fitted(let ring):
            return Acoustics.String(
                length: self.length,
                tension: tension,
                density: density,
                stiffness: stiffness,
                decay: try ring.decay(
                    of: Frequency.hertz(course.pitch),
                    tension: tension,
                    density: density,
                    stiffness: stiffness
                ),
                board: board,
                every: interval
            )
        }
    }

    public func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(length.underlying * (1 - Double.math.pow(2, -semitones / 12)) - Self.courses[string].shortening)
    }

    public func fingertip(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(0.014),
            radius: Space.Physical.metres(0.007),
            centre: centre,
            contact: Contact(pushing: Force.newtons(12.207_031_25), at: Self.depth, exponent: 1.5),
            friction: tip.friction,
            creep: tip.creep,
            damping: tip.damping
        )
    }

    public static func flat(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(0.03),
            radius: Space.Physical.metres(0.007),
            centre: centre,
            contact: Contact(pushing: Force.newtons(6.103_515_625), at: depth, exponent: 1.5),
            friction: Friction.amount(0.8),
            creep: Velocity.amount(0.05),
            damping: Slowness.amount(4)
        )
    }

    public func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        let tip = fingertip(at: place, centre: .zero)
        let clearance = Self.clearance(at: place).underlying
        let along = place.underlying
        let pull =
            Self.courses[string].tension * clearance * (1 / along + 1 / (length.underlying - along))
        let give =
            tip.contact.depth.underlying
            * Double.math.pow(pull / tip.contact.push.underlying, 1 / tip.contact.exponent)
        return Space.Physical.metres(tip.radius.underlying - clearance - give)
    }

    public static func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(-clearance(at: place).underlying + 0.007 - 0.0008)
    }

    public func body(
        heard ears: Cardinal,
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        var body = Instrument.Resonances(ears: ears, mass: mass, upward: upward)
        let density = air.density.underlying
        func add(
            _ frequency: Double,
            _ sharpness: Loss::Loss.Quality.Value<Double>,
            _ strength: Double,
            _ area: Double,
            falling: Bool = false
        ) {
            body.add(
                frequency,
                sharpness: sharpness,
                strength: strength,
                loud: density * area / (4 * Double.pi),
                together: Swift.min(1, Swift.max(0, (400 - frequency) / 250)),
                tint: Self.coloured(frequency),
                falling: falling,
                using: &generator
            )
        }
        for low in Self.low {
            add(low.frequency, Loss::Loss.Quality.amount(low.sharpness), low.strength, low.area, falling: true)
        }
        var frequency = 178.0
        while frequency < 400 {
            let thinning = Swift.min(1, 230 / frequency)
            add(
                frequency * (1 + 0.03 * Instrument.Resonances.bell(using: &generator)),
                sharpness * 32 / 38,
                0.5,
                Self.areas.below * thinning * thinning * thinning,
                falling: true
            )
            frequency += 24
        }
        while frequency < 5_000 {
            let octave = Double.math.log2(frequency / 1_000)
            let first = Double.math.log2(frequency / 650) / 0.3
            let second = Double.math.log2(frequency / 1_150) / 0.15
            let third = Double.math.log2(frequency / 1_500) / 0.15
            let rises =
                1 + 0.5 * Double.math.exp(-first * first) + 0.5 * Double.math.exp(-second * second)
                + 0.5 * Double.math.exp(-third * third)
            add(
                frequency,
                sharpness,
                0.5 * rises * Double.math.pow(2, -0.25 * Swift.max(octave, 0)),
                Self.areas.above * Self.share(at: frequency)
            )
            let draw: Double = generator.unit()
            frequency += 13 * (0.4 + 1.2 * draw)
        }
        return body.modes
    }

    public func sounding(
        heard ears: Cardinal,
        every interval: Time.Duration.Value<Double>,
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) throws(Instrument.Error) -> Acoustics.String.Bridge {
        var strings: [Acoustics.String] = []
        strings.reserveCapacity(Self.courses.all.count)
        for course in Self.courses.all { strings.append(try string(course, every: interval)) }
        return Acoustics.String.Bridge(
            strings: strings,
            body: Acoustics.Resonator(body(heard: ears, in: air, using: &generator), every: interval)
        )
    }
}
