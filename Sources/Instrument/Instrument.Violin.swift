internal import Numeric
internal import Random

extension Instrument {
    /// A violin: four strings over a fingerboard, bowed, pulling at one bridge on a body of resonances.
    ///
    /// A first version. The strings are a modern set: a plain steel E and synthetic-cored A, D and G at tensions
    /// makers quote (chosen). The body is the violin's signature resonances near the frequencies Woodhouse (2014,
    /// "The acoustics of the violin: a review", Rep. Prog. Phys. 77, 115901) reviews, A0 near 275 Hz, CBR near 405 Hz
    /// and B1− and B1+ near 460 and 530 Hz, then a dense row placed by chance, lifted around the "bridge hill" near
    /// 2.5 kHz that review describes. Their sharpness and strength at the bridge are chosen. What is heard of them (the
    /// breathing areas, `corner` and `scatter`) is fitted to the four open strings of one recorded violin (University
    /// of Iowa Musical Instrument Samples, violin, arco, sul G, D, A and E): the share of each octave band in the
    /// whole note, the string bowed as the player bows a middling note. The recording has its room in it and one
    /// violin's own resonances, which these are not, so the fit is of the shape by octaves, not of single partials.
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

    /// A0, CBR, B1− and B1+ (frequencies near Woodhouse 2014; sharpness and strength chosen); the air's A0 moves the
    /// bridge little and breathes through the f-holes.
    ///
    /// The areas are fitted to the recorded open strings (see `Violin`), under two conditions that are chosen:
    ///
    /// - Area × strength adds to nothing over the four. WHY: far above itself a resonance heard by how it quickens
    ///   sends the bare pull of the string on, at every frequency; with the sum at nothing the four leave nothing up
    ///   there of a pull across the top, where the row is what sounds. (Of a pull up out of the top they still leave
    ///   something, by the draws: the bow pulls across.) The fit then puts A0 against the three resonances of the wood,
    ///   as the air moving out through the f-holes is against the plates moving in.
    /// - No resonance stands much higher at its peak than 1 Pa at a metre per newton, both directions of the stage
    ///   summed, so no single note booms; B1+ is at that limit at the fitted areas (1.1 after the scaling `area` tells of).
    ///
    /// A0's area is large because its strength at the bridge is small: the fit gives only their product.
    ///
    /// The four areas stand 5 dB under what the fit gives (0.1287, −0.0233, −0.0092 and −0.0240 m²). WHY: a string
    /// bowed on this grid pulls at the bridge under its own pitch too, in lines a tenth of the note apart, 20 to 30 dB
    /// under the note, where a recorded violin has 35 to 65 dB (rule-codes/acoustics#2). At the fitted areas these
    /// four resonances sound that pull 15 to 22 dB under a note on the E string, as a second, wrong tone; 10 dB under
    /// them the open G and D strings are 10 to 18 dB too bright against the recording. At 5 dB the pull is 16 to 24 dB
    /// under a note on the E string and the G and D strings are 7 to 15 dB too bright above 2.8 kHz: little is won
    /// either way, and which fault is heard more is not known. The fitted areas come back when the string no longer
    /// pulls so.
    static let signature: [Instrument.Fiddle.Signature] = [
        .init(frequency: 275, sharpness: 15, strength: 0.4, area: 0.0724),
        .init(frequency: 405, sharpness: 30, strength: 0.5, area: -0.0131),
        .init(frequency: 460, sharpness: 35, strength: 1.2, area: -0.0052),
        .init(frequency: 530, sharpness: 35, strength: 1.2, area: -0.0135),
    ]
    /// The dense row: from 600 Hz, about 40 Hz apart, to 10 kHz (chosen).
    static let row = (from: 600.0, spacing: 40.0, to: 10_000.0)
    /// The bridge hill, near 2.5 kHz, about two thirds of an octave wide (chosen near Woodhouse 2014).
    static let hill = (frequency: 2_500.0, width: 0.6)
    /// The breathing area of the dense row where it is largest, in m²: fitted to the recorded open strings, then all
    /// areas scaled together so the body is as loud from 600 to 2400 Hz as it was before the fit (the middle of what
    /// the earlier, chosen areas gave over 24 seeds: 0.21 Pa at a metre per newton, both directions summed).
    static let area = 0.0021
    /// Where the row's sound changes hands, a little above the bridge hill: fitted to the recorded open strings, with
    /// the fall above it taken as the square of the frequency (chosen: the fit hardly tells a square from a steeper
    /// fall).
    static let corner = 3_000.0
    /// The chance part against the part that goes with the bridge (chosen). WHY: at 3 an octave band of an open
    /// string moves by 2 dB from seed to seed (the spread over 24 seeds; 3.4 dB in the worst band), and above 3 kHz
    /// the body still has peaks and dips of some 4 dB either way for a vibrato to move the partials through. Smaller
    /// is smoother; larger makes the body a draw of chance again.
    static let scatter = 3.0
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
