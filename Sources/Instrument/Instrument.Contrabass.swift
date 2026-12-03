internal import Numeric
internal import Random

extension Instrument {
    /// A double bass: four strings over a fingerboard, pulling at one bridge on a body of resonances.
    ///
    /// Everything fitted to a recording is a value here, so a fitter can try others. The ring at the string's own
    /// pitch and the fingertip's damping and creep are fitted by an automatic fitter to how each band of the reference
    /// line's two cleanly held low Cs dies; the ring at 2.5 kHz to the whole line's partial levels. The fingertip's
    /// grip is skin's on a string, as measured (`Loss.skin`). The fingerboard's losses are chosen (they change nothing
    /// heard).
    public struct Contrabass: Hashable, Sendable {
        /// The sounding length of the strings, nut to bridge.
        public var length: Space::Space.Length<Space.Physical, Double>
        /// How an open string loses its ringing.
        public var ringing: Ringing
        /// What moves with each resonance at the bridge (fitted to how long the reference line's notes ring).
        public var mass: Mass.Value<Double>
        /// How far an up pull moves a resonance, against an across pull: a bass bridge is driven best along the top
        /// (Askenfelt 1982); the half is chosen.
        public var upward: Double
        /// How sharp the body's even resonances above 178 Hz are, as a quality factor (chosen).
        public var sharpness: Loss::Loss.Quality.Value<Double>
        /// What a pressing fingertip takes from the string: its loss, its grip and the creep under that grip.
        public var tip: Loss
        /// What the fingerboard takes from a string lying on it.
        public var rubbing: Loss

        public init(
            length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(1.06),
            ringing: Ringing = .fitted(
                .init(
                    low: Time.Duration.seconds(24),
                    high: Time.Duration.seconds(0.8),
                    top: Frequency.hertz(2_500)
                )
            ),
            mass: Mass.Value<Double> = Mass.kilograms(36),
            upward: Double = 0.5,
            sharpness: Loss::Loss.Quality.Value<Double> = Loss::Loss.Quality.amount(38),
            tip: Loss = .init(damping: Slowness.amount(13.5), friction: Loss.skin, creep: Velocity.amount(0.000094)),
            rubbing: Loss = .init(
                damping: Slowness.amount(1),
                friction: Friction.amount(0.1),
                creep: Velocity.amount(0.001)
            )
        ) {
            self.length = length
            self.ringing = ringing
            self.mass = mass
            self.upward = upward
            self.sharpness = sharpness
            self.tip = tip
            self.rubbing = rubbing
        }
    }
}

extension Instrument.Contrabass {
    /// The open strings, low to high: pitch, tension and stiffening.
    ///
    /// No table of double bass strings was found in print. The tensions are those makers quote for orchestral sets
    /// (chosen); the stiffening is fitted to how far the reference recording's partials run sharp.
    static let courses: [(pitch: Double, tension: Double, stiffening: Double)] = [
        (41.2034, 310, 3.0e-4), (55.0, 300, 2.0e-4), (73.4162, 290, 1.5e-4), (97.9989, 290, 1.0e-4),
    ]

    /// Where the fingerboard ends, from the nut (chosen).
    static let reach = 0.86
    /// The gap under a resting string: at the nut, the gain to the board's end, and the board's hollow (chosen).
    static let gap = (nut: 0.0008, rise: 0.0062, hollow: 0.0012)

    /// The body's low resonances: the air resonance near 65 Hz and the top's near 110 Hz (Askenfelt 1982, p. 158; the
    /// peak near 100 Hz he reports is this same top resonance, p. 156), and the one suspected at 150 to 158 Hz (Brown
    /// 2004, p. 81). Sharpness and strength are fitted; the air resonance moves the bridge little and is heard much.
    /// `area` is the area that breathes with each, in m², heard as the bowed bodies' are (see `areas`).
    static let low: [(frequency: Double, sharpness: Double, strength: Double, area: Double)] = [
        (65, 5, 1.6, 2.413), (110, 9, 1.6, 0.3248), (154, 26, 1.6, 0.4083),
    ]

    /// The areas that breathe with the body's even row, in m²: below 400 Hz with `below` up to 230 Hz, less as the
    /// cube of the frequency above it; above 400 Hz with at most `above`, near 1.3 kHz.
    ///
    /// A resonance that breathes with an area S is heard at a metre as ρ S / 4π times how fast that area quickens
    /// (below 400 Hz: its speed times its own angular frequency), in pascals, as the violin's and the cello's bodies
    /// are. The areas are not measured: they stand, with `colour`, for the pressure a newton at the bridge raises,
    /// which is area × strength over `mass`. Their shape over frequency is the fit to the reference line. Their size is
    /// 35 dB under the gains heard before, so that the bass sends out as much of its pluck's work as the lute's
    /// computed body does: measured alike on the same renders, sound over the pluck's work, the bass sent out 6.5 to 34
    /// times it, which is now 0.2 to 1.1 %, and the lute 0.3 to 1.3 %.
    static let areas = (below: 1.114, above: 0.1114)

    /// How much more or less each part of the body is heard than the even body above gives, in decibels by
    /// frequency: fitted to the level of every partial of every note of the reference line. It stands for the real
    /// body's own peaks and hollows, which no publication gives.
    static let colour: [(frequency: Double, gain: Double)] = [
        (65, 10), (103, -1), (130, 23), (146, 2), (207, 15), (233, -15), (261, 24), (293, 14), (329, 1), (369, 11),
        (415, 12), (466, 11), (523, 26), (587, 26), (659, 4), (739, 18), (830, 1), (932, 6), (1_046, 21), (1_174, 9),
        (1_318, 14), (1_479, 26), (1_661, 26), (1_864, 26), (2_093, 26), (2_600, 16),
    ]

    /// The factor `colour` gives at a frequency, read between its entries.
    static func coloured(_ frequency: Double) -> Double {
        guard let first = colour.first, let last = colour.last else { return 1 }
        var gain = frequency <= first.frequency ? first.gain : last.gain
        for (low, high) in zip(colour, colour.dropFirst())
        where frequency > low.frequency && frequency <= high.frequency {
            let along = Double.math.log2(frequency / low.frequency) / Double.math.log2(high.frequency / low.frequency)
            gain = low.gain + (high.gain - low.gain) * along
        }
        return Double.math.pow(10, gain / 20)
    }

    public static var strings: Cardinal { Cardinal(UInt(courses.count)) }

    /// The open strings' pitches, low to high: E1, A1, D2 and G2.
    public static var open: [Pitch] {
        [Pitch(.e, octave: 1), Pitch(.a, octave: 1), Pitch(.d, octave: 2), Pitch(.g, octave: 2)]
    }

    /// The gap between the resting string and the fingerboard, by distance from the nut.
    public static func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        let place = place.underlying
        let along = Swift.min(place / reach, 1)
        return Space.Physical.metres(
            gap.nut + gap.rise * place / reach + gap.hollow * Double.math.sin(Double.pi * along)
        )
    }

    /// About a millimetre, 2⁻¹⁰ m: the depth the contacts here are given at, a power of two so it scales exactly.
    static let depth = Space.Physical.metres(0x1p-10)

    /// The fingerboard: hard wood, with the rubbing losses of this bass. It pushes 195 kN on a metre of string pressed
    /// `depth` into it (chosen).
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

    /// Steel's density, in kg/m³, as Issanchou et al. (2017, Table 1) give it for their steel string: μ / (π d² / 4) =
    /// 1.17 × 10⁻³ kg/m over a diameter of 0.43 mm.
    static let steel = 1.17e-3 / (Double.pi * 0.43e-3 * 0.43e-3 / 4)

    /// One of the four strings, counted from the lowest. With physical losses the strings are steel (Issanchou et al.
    /// 2017). No gauge table of double bass strings was found in print, so the air sees the diameter of solid steel
    /// of each string's mass: less than a wound string's, which also loses to friction between its windings, a loss
    /// with no value in print. Both are left out.
    public func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>) -> Acoustics.String {
        let course = Self.courses[Swift.min(Int(clamping: course), Self.courses.endIndex - 1)]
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
                decay: .init(
                    low: (Frequency.hertz(course.pitch), ring.low),
                    high: (ring.top, ring.high),
                    tension: tension,
                    density: density,
                    stiffness: stiffness
                ),
                board: board,
                every: interval
            )
        }
    }

    /// Where a fingertip goes to raise a string by `semitones`: the bare length for that pitch, less what the tip's
    /// own width shortens that string by.
    public func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        let shortening = Self.shortening[Swift.min(Int(clamping: string), Self.shortening.endIndex - 1)]
        return Space.Physical.metres(length.underlying * (1 - Double.math.pow(2, -semitones / 12)) - shortening)
    }

    /// How much a pressed fingertip shortens each string beyond its centre, low to high, in metres: fitted so that each
    /// string, stopped one to twelve semitones up, strays least from tune at its worst note, as a bassist finds each
    /// note by ear. A stiffer string bends over a longer stretch at the tip, so it is shortened more.
    static let shortening = [0.00826, 0.00790, 0.00766, 0.00750]

    /// A fingertip pressing with its end: flesh over bone, about a centimetre and a half wide, pushing 12.2 N pressed
    /// `depth` in, with this bass's `tip` losses.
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

    /// The flat of a relaxed finger lying on the string: wider and softer, its flesh giving sideways, so it takes
    /// the string's motion and the note dies (chosen).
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

    /// How high a fingertip's centre sits at the moment the string under it, pressed down at `place`, has just come to
    /// lie on the board: the tip's radius above the board, less what its flesh gives under the string's pull there.
    ///
    /// The string held down by the board's clearance c at x from the nut of a string of length L pulls on the tip
    /// with T c (1/x + 1/(L − x)). A finger that comes down to this height and no faster than it has come lays the
    /// string on the board without a knock.
    public func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        let tip = fingertip(at: place, centre: .zero)
        let clearance = Self.clearance(at: place).underlying
        let along = place.underlying
        let pull =
            Self.courses[Int(clamping: string)].tension * clearance * (1 / along + 1 / (length.underlying - along))
        let give =
            tip.contact.depth.underlying
            * Double.math.pow(pull / tip.contact.push.underlying, 1 / tip.contact.exponent)
        return Space.Physical.metres(tip.radius.underlying - clearance - give)
    }

    /// How high a fingertip's centre sits when it holds the string down at `place`.
    public static func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(-clearance(at: place).underlying + 0.007 - 0.0008)
    }

    /// The body's resonances, each with what it gives to `ears` directions around the instrument.
    ///
    /// Below 400 Hz the resonances are the measured ones and an even row; above, they are placed by chance at the
    /// density of a body this size, with broad rises where the bridge itself resonates, near 650, 1150 and 1500 Hz
    /// (Askenfelt 1982, Fig. 11a; the widths and heights are chosen). Low
    /// resonances send the same sound all round; from 150 to 400 Hz the directions come apart (Brown 2004).
    /// Above its own frequency a resonance under 400 Hz is heard less, by 6 dB an octave (fitted to the reference
    /// line's level from 400 to 1200 Hz).
    public func body(
        heard ears: Cardinal,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        var body = Instrument.Resonances(ears: Int(clamping: ears), mass: mass, upward: upward)
        let air = Instrument.air.density.underlying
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
                loud: air * area / (4 * Double.pi),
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
            let climb = Swift.min(1, Swift.max(0, Double.math.log2(frequency / 400) / Double.math.log2(650.0 / 400)))
            let share = frequency < 1_300 ? (0.16 + 0.14 * climb) / 0.3 : Double.math.pow(1_300 / frequency, 2.5)
            add(
                frequency,
                sharpness,
                0.5 * rises * Double.math.pow(2, -0.25 * Swift.max(octave, 0)),
                Self.areas.above * share
            )
            let draw: Double = generator.unit()
            frequency += 13 * (0.4 + 1.2 * draw)
        }
        return body.modes
    }

    /// The whole instrument, ready to be played and stepped.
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
