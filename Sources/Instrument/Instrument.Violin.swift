internal import Numeric
internal import Random

extension Instrument {
    /// A violin: four strings over a fingerboard, bowed, pulling at one bridge on a body of resonances.
    ///
    /// A first version. The strings are a modern set: a plain steel E and synthetic-cored A, D and G at tensions
    /// makers quote (chosen). The body is the violin's signature resonances near the frequencies Woodhouse (2014,
    /// "The acoustics of the violin: a review", Rep. Prog. Phys. 77, 115901) reviews, A0 near 275 Hz, CBR near 405 Hz
    /// and B1− and B1+ near 460 and 530 Hz, then a dense row placed by chance, lifted around the "bridge hill" near
    /// 2.5 kHz that review describes. Their sharpness, strength and breathing area are chosen, not fitted: no recording
    /// of a violin has been fitted yet.
    public struct Violin: Instrument.Bowed {
        /// The sounding length of the strings, nut to bridge.
        public var length: Space::Space.Length<Space.Physical, Double>
        /// What moves with each resonance at the bridge (chosen).
        public var mass: Mass.Value<Double>
        /// How far an up pull moves a resonance, against an across pull: the bow drives the bridge along the top,
        /// where it rocks (chosen).
        public var upward: Double
        /// How sharp the body's dense row of resonances is, as a quality factor (chosen).
        public var sharpness: Loss::Loss.Quality.Value<Double>
        /// What a pressing fingertip takes from the string: as the bass's, with skin's grip (`Loss.skin`).
        public var tip: Loss
        /// What the fingerboard takes from a string lying on it (chosen, as the bass's).
        public var rubbing: Loss
        /// How the bow's rosin grips.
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
    /// G3, D4, A4 and E5: pitch, pull, outer diameter, bending stiffness, and whether it loses as steel. Pulls and
    /// diameters are those makers quote for a synthetic-cored set with a steel E (chosen); the E's stiffness is
    /// solid steel's at 0.26 mm (E = 200 GPa), the others' a thin core's (chosen).
    ///
    /// The E loses as steel (`Losses.steel`, Issanchou et al. 2017), its own material; G, D and A lose as their nylon
    /// core (`Losses.nylon`, Woodhouse 2004). Wound strings' loss between their windings has no value in print. Each
    /// string twists under the bow (`Fiddle.twist`), which is what lets the steel E settle into Helmholtz motion.
    static let courses: [Instrument.Fiddle.Course] = [
        .init(pitch: Pitch(.g, octave: 3), tension: 44, diameter: 0.0008, stiffness: 1.5e-5, steel: false),
        .init(pitch: Pitch(.d, octave: 4), tension: 41, diameter: 0.0008, stiffness: 1.0e-5, steel: false),
        .init(pitch: Pitch(.a, octave: 4), tension: 50, diameter: 0.00068, stiffness: 1.0e-5, steel: false),
        .init(pitch: Pitch(.e, octave: 5), tension: 78, diameter: 0.00026, stiffness: 4.5e-5, steel: true),
    ]

    /// The share of Schelleng's most force each string is bowed with, low to high: the middle of the range over which
    /// it settles into Helmholtz motion on the whole instrument both bowed 0.2 m/s a tenth of its length from the
    /// bridge and 0.5 m/s a twelfth from it, as the bowing player bows its softest and its loudest notes (measured at
    /// steps of 0.05; the ranges are in `Instrument Tests.Bowed`).
    static let pressures = [0.35, 0.425, 0.45, 0.35]

    /// Where the fingerboard ends, from the nut (chosen: a 270 mm board on a 325 mm string).
    static let reach = 0.27
    /// The gap under a resting string: at the nut, the gain to the board's end, and the board's hollow (chosen).
    static let gap = (nut: 0.0005, rise: 0.0035, hollow: 0.0005)
    /// The fingertip: about a centimetre wide (chosen).
    static let hand = (width: 0.010, radius: 0.005)
    /// How much a pressed fingertip shortens each string beyond its centre, low to high: fitted, bowed as the player
    /// bows a middling note, so each string's worst note one to twelve semitones up strays least. It takes in the bow's
    /// own flattening as well as the flesh's give.
    static let shortening = [0.00192, 0.00256, 0.00272, 0.00312]

    /// A0, CBR, B1− and B1+ (Woodhouse 2014); the air's A0 moves the bridge little and breathes through the f-holes.
    static let signature: [Instrument.Fiddle.Signature] = [
        .init(frequency: 275, sharpness: 15, strength: 0.4, area: 0.016),
        .init(frequency: 405, sharpness: 30, strength: 0.5, area: 0.008),
        .init(frequency: 460, sharpness: 35, strength: 1.2, area: 0.032),
        .init(frequency: 530, sharpness: 35, strength: 1.2, area: 0.032),
    ]
    /// The dense row: from 600 Hz, about 40 Hz apart, to 10 kHz (chosen).
    static let row = (from: 600.0, spacing: 40.0, to: 10_000.0)
    /// The bridge hill, near 2.5 kHz, about two thirds of an octave wide (chosen near Woodhouse 2014).
    static let hill = (frequency: 2_500.0, width: 0.6)
    /// The breathing area of the dense row at its foot, in m² (chosen).
    static let area = 0.016
    /// Below about 600 Hz a violin sends the same sound all round (chosen).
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
            together: Self.together
        )
    }

    public static var strings: Cardinal { Cardinal(UInt(courses.count)) }

    public static var open: [Pitch] { courses.map(\.pitch) }

    public func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>) -> Acoustics.String {
        fiddle.string(Swift.min(Int(clamping: course), Self.courses.endIndex - 1), rubbing: rubbing, every: interval)
    }

    public func pressure(of course: Cardinal) -> Double {
        Self.pressures[Swift.min(Int(clamping: course), Self.pressures.endIndex - 1)]
    }

    public func impedance(of course: Cardinal) -> Double {
        fiddle.impedance(Swift.min(Int(clamping: course), Self.courses.endIndex - 1))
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
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        fiddle.body(heard: ears, mass: mass, upward: upward, sharpness: sharpness, using: &generator)
    }

    public func sounding(
        heard ears: Cardinal,
        every interval: Time.Duration.Value<Double>,
        using generator: inout some RandomNumberGenerator
    ) -> Acoustics.String.Bridge {
        Acoustics.String.Bridge(
            strings: Self.courses.indices.map { string(Cardinal(UInt($0)), every: interval) },
            body: Acoustics.Resonator(body(heard: ears, using: &generator), every: interval)
        )
    }
}
