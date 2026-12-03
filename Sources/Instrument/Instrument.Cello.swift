internal import Numeric
internal import Random

extension Instrument {
    /// A cello: four strings over a fingerboard, bowed, pulling at one bridge on a body of resonances.
    ///
    /// A first version. The strings are a modern synthetic-cored set at tensions makers quote (chosen). The body is the
    /// violin's signature resonances moved down to a cello's size, about an octave and a fifth lower (A0 near 100 Hz,
    /// B1− and B1+ near 170 and 200 Hz; chosen), then a dense row placed by chance, lifted around the bridge's own
    /// resonance near 1 kHz (chosen). Their sharpness and strength at the bridge are chosen: no table of a cello's
    /// resonances was at hand. What is heard of them is fitted to recorded cello notes (see `signature`, `area` and
    /// `corner`).
    public struct Cello: Instrument.Bowed {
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
            length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.69),
            mass: Mass.Value<Double> = Mass.kilograms(1.2),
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

extension Instrument.Cello {
    /// C2, G2, D3 and A3: pitch, pull, outer diameter, bending stiffness, and whether it loses as steel. A
    /// synthetic-cored, metal-wound set: pulls and diameters as makers quote them, stiffness a thin core's (chosen).
    /// They lose as their nylon core (`Losses.nylon`, Woodhouse 2004) and twist as a wound string (`Fiddle.twist`).
    static let courses: [Instrument.Fiddle.Course] = [
        .init(pitch: Pitch(.c, octave: 2), tension: 135, diameter: 0.0016, stiffness: 2.0e-4, steel: false),
        .init(pitch: Pitch(.g, octave: 2), tension: 130, diameter: 0.0013, stiffness: 1.5e-4, steel: false),
        .init(pitch: Pitch(.d, octave: 3), tension: 140, diameter: 0.0010, stiffness: 1.2e-4, steel: false),
        .init(pitch: Pitch(.a, octave: 3), tension: 160, diameter: 0.0008, stiffness: 1.0e-4, steel: false),
    ]

    /// The share of Schelleng's most force each string is bowed with, low to high: the middle of the range over which
    /// it settles into Helmholtz motion on the whole instrument both bowed 0.2 m/s a tenth of its length from the
    /// bridge and 0.5 m/s a twelfth from it, as the bowing player bows its softest and its loudest notes (measured at
    /// steps of 0.05; the ranges are in `Instrument Tests.Bowed`).
    static let pressures = [0.475, 0.425, 0.5, 0.525]

    /// Where the fingerboard ends, from the nut (chosen: a 580 mm board on a 690 mm string).
    static let reach = 0.58
    /// The gap under a resting string: at the nut, the gain to the board's end, and the board's hollow (chosen).
    static let gap = (nut: 0.0007, rise: 0.0055, hollow: 0.001)
    /// The fingertip: about 12 mm wide (chosen).
    static let hand = (width: 0.012, radius: 0.006)
    /// How much a pressed fingertip shortens each string beyond its centre, low to high: fitted, bowed as the player
    /// bows a middling note, so each string's worst note one to twelve semitones up strays least. Below zero the tip
    /// sits nearer the bridge than the bare length: it makes up for the bow's own flattening.
    static let shortening = [-0.00219, -0.00031, 0.00067, 0.00048]

    /// The cello's A0, a lower plate resonance, and B1− and B1+ (frequencies, sharpness and strength chosen).
    ///
    /// The areas are fitted, with `area` and `corner`, to eight notes of the University of Iowa's bowed cello at mf:
    /// the four open strings and E2, B2, F3 and B3 stopped. What is matched is the share of each octave band, 63 Hz
    /// to 8 kHz, in the whole note, with the body applied at the recorded pitch to what the bowed strings pull the
    /// bridge with; and, at less weight, how far apart the open strings' levels are (the recordings' gain is not
    /// stated). Three things are held as on the violin: A0 against the three resonances of the wood; area × strength
    /// adding to nothing over the four, for an across pull; and no peak above 1 Pa at a metre per newton (the highest
    /// here is B1+, at 0.16). The fit leaves the two middle resonances almost silent. WHY A0 is so much smaller than
    /// the violin's fit carried over by scale gave (0.165): the open G sits on A0, and with that area it sounded 8 dB
    /// above the mean of the four open strings, where the recorded G is 0.5 dB above it.
    static let signature: [Instrument.Fiddle.Signature] = [
        .init(frequency: 100, sharpness: 15, strength: 0.4, area: 0.0652),
        .init(frequency: 145, sharpness: 30, strength: 0.5, area: -0.0010),
        .init(frequency: 170, sharpness: 35, strength: 1.2, area: -0.0001),
        .init(frequency: 200, sharpness: 35, strength: 1.2, area: -0.0212),
    ]
    /// The dense row: from 230 Hz, about 20 Hz apart, to 6 kHz (chosen).
    static let row = (from: 230.0, spacing: 20.0, to: 6_000.0)
    /// The bridge's resonance, near 1 kHz, about two thirds of an octave wide (chosen).
    static let hill = (frequency: 1_000.0, width: 0.6)
    /// The breathing area of the dense row where it is largest, in m² (fitted with `signature`). The fit sets how
    /// loud the row is against the signature resonances. How loud the whole body is, is chosen: the four open strings
    /// at mf sound as loud, in the mean, as they did before the fit. That puts the body at 0.070 Pa at a metre per
    /// newton from 230 to 920 Hz (the middle of 24 seeds, both directions summed), where the earlier, chosen areas
    /// gave 0.038.
    static let area = 0.0052
    /// Where the row's sound changes hands, as the violin's does at 3 kHz (fitted with `signature`).
    static let corner = 1_400.0
    /// The chance part against the part that goes with the bridge: as the violin's (chosen).
    static let scatter = 3.0
    /// Below about 250 Hz a cello sends the same sound all round (chosen).
    static let together = 250.0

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
