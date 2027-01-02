internal import Numeric
import Product_Macro
internal import Standard_Library_Extensions

extension Instrument {
    @Memberwise
    @frozen public struct Cello: Instrument.Bowed {
        public var length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.69)
        public var mass: Mass.Value<Double> = Mass.kilograms(1.2)
        public var upward: Double = 0.3
        public var sharpness: Loss::Loss.Quality.Value<Double> = Loss::Loss.Quality.amount(40)
        public var tip: Loss = .init(damping: Slowness.amount(13.5), friction: Loss.skin, creep: Velocity.amount(0.000094))
        public var rubbing: Loss = .init(damping: Slowness.amount(1), friction: Friction.amount(0.1), creep: Velocity.amount(0.001))
        public var rosin: Acoustics.String.Rosin = .init()
    }
}

extension Instrument.Cello {
    static let courses = Instrument.Strung<Instrument.Fiddle.Course>(
        [
            .init(
                pitch: Pitch(.c, octave: 2),
                tension: 135,
                diameter: 0.0016,
                stiffness: 2.0e-4,
                steel: false,
                pressure: 0.475,
                shortening: -0.00029
            ),
            .init(
                pitch: Pitch(.g, octave: 2),
                tension: 130,
                diameter: 0.0013,
                stiffness: 1.5e-4,
                steel: false,
                pressure: 0.425,
                shortening: -0.00031
            ),
            .init(
                pitch: Pitch(.d, octave: 3),
                tension: 140,
                diameter: 0.0010,
                stiffness: 1.2e-4,
                steel: false,
                pressure: 0.475,
                shortening: 0.00067
            ),
        ],
        last: .init(
            pitch: Pitch(.a, octave: 3),
            tension: 160,
            diameter: 0.0008,
            stiffness: 1.0e-4,
            steel: false,
            pressure: 0.525,
            shortening: 0.00048
        )
    )

    static let reach = 0.58
    static let gap = (nut: 0.0007, rise: 0.0055, hollow: 0.001)
    static let hand = (width: 0.012, radius: 0.006)

    static let signature: [Instrument.Fiddle.Signature] = [
        .init(frequency: 100, sharpness: 15, strength: 0.4, area: 0.0652),
        .init(frequency: 145, sharpness: 30, strength: 0.5, area: -0.0010),
        .init(frequency: 170, sharpness: 35, strength: 1.2, area: -0.0001),
        .init(frequency: 200, sharpness: 35, strength: 1.2, area: -0.0212),
    ]
    static let row = (from: 230.0, spacing: 20.0, to: 6_000.0)
    static let hill = (frequency: 1_000.0, width: 0.6)
    static let area = 0.0052
    static let corner = 1_400.0
    static let scatter = 3.0
    static let together = 250.0

    var fiddle: Instrument.Fiddle {
        Instrument.Fiddle(
            length: length.underlying,
            reach: Self.reach,
            gap: Self.gap,
            tip: Self.hand,
            signature: Self.signature,
            row: Self.row,
            hill: Self.hill,
            area: Self.area,
            corner: Self.corner,
            scatter: Self.scatter,
            together: Self.together
        )
    }

    public static var strings: Cardinal { Cardinal(UInt(bitPattern: courses.all.count)) }

    public static var open: [Pitch] { courses.all.map({ $0.pitch }) }

    public func string(
        _ course: Cardinal,
        every interval: Time.Duration.Value<Double>,
        tuned tuning: Pitch.Tuning = .standard
    ) -> Acoustics.String {
        fiddle.string(Self.courses[course], rubbing: rubbing, every: interval, tuned: tuning)
    }

    public func pressure(of course: Cardinal) -> Double {
        Self.courses[course].pressure
    }

    public func impedance(of course: Cardinal, tuned tuning: Pitch.Tuning = .standard) -> Double {
        fiddle.impedance(Self.courses[course], tuned: tuning)
    }

    public func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        fiddle.place(raising: semitones, on: Self.courses[string])
    }

    public func fingertip(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        fiddle.fingertip(at: place, centre: centre, tip)
    }

    public func flat(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        fiddle.flat(at: place, centre: centre)
    }

    public func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        fiddle.pressed(at: place)
    }

    public func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        fiddle.laid(at: place, on: Self.courses[string], tip)
    }

    public func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        fiddle.clearance(at: place)
    }

    public func body(
        heard ears: Cardinal,
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        fiddle.body(heard: ears, mass: mass, upward: upward, sharpness: sharpness, in: air, using: &generator)
    }

    public func sounding(
        heard ears: Cardinal,
        every interval: Time.Duration.Value<Double>,
        tuned tuning: Pitch.Tuning = .standard,
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) -> Acoustics.String.Bridge {
        let fiddle = fiddle
        return Acoustics.String.Bridge(
            strings: Self.courses.all.map { fiddle.string($0, rubbing: rubbing, every: interval, tuned: tuning) },
            body: Acoustics.Resonator(body(heard: ears, in: air, using: &generator), every: interval)
        )
    }
}
