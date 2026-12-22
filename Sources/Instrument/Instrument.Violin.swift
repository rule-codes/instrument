internal import Numeric
internal import Standard_Library_Extensions

extension Instrument {
    @frozen public struct Violin: Instrument.Bowed {
        public var length: Space::Space.Length<Space.Physical, Double>
        public var mass: Mass.Value<Double>
        public var upward: Double
        public var sharpness: Loss::Loss.Quality.Value<Double>
        public var tip: Loss
        public var rubbing: Loss
        public var rosin: Acoustics.String.Rosin

        public init(
            length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.325),
            mass: Mass.Value<Double> = Mass.kilograms(0.2),
            upward: Double = 0.3,
            sharpness: Loss::Loss.Quality.Value<Double> = Loss::Loss.Quality.amount(40),
            tip: Loss = .init(damping: Slowness.amount(13.5), friction: Loss.skin, creep: Velocity.amount(0.000094)),
            rubbing: Loss = .init(
                damping: Slowness.amount(1),
                friction: Friction.amount(0.1),
                creep: Velocity.amount(0.001)
            ),
            rosin: Acoustics.String.Rosin = .init()
        ) {
            self.length = length
            self.mass = mass
            self.upward = upward
            self.sharpness = sharpness
            self.tip = tip
            self.rubbing = rubbing
            self.rosin = rosin
        }
    }
}

extension Instrument.Violin {
    static let courses: [Instrument.Fiddle.Course] = [
        .init(pitch: Pitch(.g, octave: 3), tension: 44, diameter: 0.0008, stiffness: 1.5e-5, steel: false),
        .init(pitch: Pitch(.d, octave: 4), tension: 41, diameter: 0.0008, stiffness: 1.0e-5, steel: false),
        .init(pitch: Pitch(.a, octave: 4), tension: 50, diameter: 0.00068, stiffness: 1.0e-5, steel: false),
        .init(pitch: Pitch(.e, octave: 5), tension: 78, diameter: 0.00026, stiffness: 4.5e-5, steel: true),
    ]

    static let pressures = [0.35, 0.425, 0.45, 0.35]

    static let reach = 0.27
    static let gap = (nut: 0.0005, rise: 0.0035, hollow: 0.0005)
    static let hand = (width: 0.010, radius: 0.005)
    static let shortening = [0.00192, 0.00256, 0.00272, 0.00312]

    static let signature: [Instrument.Fiddle.Signature] = [
        .init(frequency: 275, sharpness: 15, strength: 0.4, area: 0.0724),
        .init(frequency: 405, sharpness: 30, strength: 0.5, area: -0.0131),
        .init(frequency: 460, sharpness: 35, strength: 1.2, area: -0.0052),
        .init(frequency: 530, sharpness: 35, strength: 1.2, area: -0.0135),
    ]
    static let row = (from: 600.0, spacing: 40.0, to: 10_000.0)
    static let hill = (frequency: 2_500.0, width: 0.6)
    static let area = 0.0021
    static let corner = 3_000.0
    static let scatter = 3.0
    static let together = 600.0

    var fiddle: Instrument.Fiddle {
        Instrument.Fiddle(
            length: length.underlying,
            courses: Self.courses,
            reach: Self.reach,
            gap: Self.gap,
            tip: Self.hand,
            shortening: Self.shortening,
            signature: Self.signature,
            row: Self.row,
            hill: Self.hill,
            area: Self.area,
            corner: Self.corner,
            scatter: Self.scatter,
            together: Self.together
        )
    }

    public static var strings: Cardinal { Cardinal(UInt(courses.count)) }

    public static var open: [Pitch] { courses.map(\.pitch) }

    public func string(
        _ course: Cardinal,
        every interval: Time.Duration.Value<Double>,
        tuned tuning: Pitch.Tuning = .standard
    ) -> Acoustics.String {
        fiddle.string(Swift.min(Int(clamping: course), Self.courses.endIndex - 1), rubbing: rubbing, every: interval, tuned: tuning)
    }

    public func pressure(of course: Cardinal) -> Double {
        Self.pressures[Swift.min(Int(clamping: course), Self.pressures.endIndex - 1)]
    }

    public func impedance(of course: Cardinal, tuned tuning: Pitch.Tuning = .standard) -> Double {
        fiddle.impedance(Swift.min(Int(clamping: course), Self.courses.endIndex - 1), tuned: tuning)
    }

    public func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        fiddle.place(raising: semitones, on: Int(clamping: string))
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
        fiddle.laid(at: place, on: Swift.min(Int(clamping: string), Self.courses.endIndex - 1), tip)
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
        Acoustics.String.Bridge(
            strings: Self.courses.indices.map { string(Cardinal(UInt($0)), every: interval, tuned: tuning) },
            body: Acoustics.Resonator(body(heard: ears, in: air, using: &generator), every: interval)
        )
    }
}
