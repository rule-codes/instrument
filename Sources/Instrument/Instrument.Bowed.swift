internal import Numeric
internal import Random

extension Instrument {
    /// An instrument of the violin family: four strings over a fingerboard, bowed, pulling at one bridge on a body of
    /// resonances. A player stops its strings with fingertips and draws a bow across them.
    public protocol Bowed: Hashable, Sendable {
        /// The open strings' pitches, low to high.
        static var open: [Pitch] { get }
        /// The sounding length of the strings, nut to bridge.
        var length: Space::Space.Length<Space.Physical, Double> { get }
        /// How the bow's rosin grips.
        var rosin: Acoustics.String.Rosin { get }
        /// One of the four strings, counted from the lowest.
        func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>) -> Acoustics.String
        /// The wave impedance √(T μ) of a string, in kg/s: how hard it pushes back on a bow that moves it.
        func impedance(of course: Cardinal) -> Double
        /// The share of Schelleng's most force, 2 Z₀ v / ((μ_s − μ_d) β), that a player presses a bow into `course`
        /// with: the middle of the range in which that string, on this instrument, settles into Helmholtz motion.
        func pressure(of course: Cardinal) -> Double
        /// Where a fingertip goes to raise `string` by `semitones`.
        func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        /// A fingertip pressing with its end.
        func fingertip(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        /// The flat of a relaxed finger lying on the string.
        func flat(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        /// How high a fingertip's centre sits when it holds the string down at `place`.
        func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        /// How high a fingertip's centre sits when the string under it has just come to lie on the board.
        func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        /// The gap between the resting string and the fingerboard, by distance from the nut.
        func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        /// The body's resonances, each with what it gives to `ears` directions around the instrument.
        func body(heard ears: Cardinal, using generator: inout some RandomNumberGenerator) -> [Acoustics.Resonator.Mode]
        /// The whole instrument, ready to be played and stepped.
        func sounding(
            heard ears: Cardinal,
            every interval: Time.Duration.Value<Double>,
            using generator: inout some RandomNumberGenerator
        ) -> Acoustics.String.Bridge
    }
}

extension Instrument {
    /// What makes one instrument of the violin family that one: its strings, fingerboard, hand and body. The violin
    /// and the cello each give one.
    struct Fiddle {
        struct Course {
            let pitch: Pitch
            /// The pull, in newtons.
            let tension: Double
            /// The outer diameter the air flows round, in metres.
            let diameter: Double
            /// Bending stiffness, in N m².
            let stiffness: Double
            /// A plain steel string loses and twists as steel; the others have a synthetic core, lose as nylon and
            /// twist as a wound string.
            let steel: Bool
        }

        /// One resonance of the body below its dense row: frequency, quality factor, how strongly the bridge moves it
        /// against the others, and the area that breathes with it, in m². An area below zero breathes in where the
        /// others breathe out. The area is fitted, not measured on a body: it stands for the pressure a newton of pull
        /// across the top raises through the resonance, which is area × strength over the body's mass.
        struct Signature {
            let frequency: Double
            let sharpness: Double
            let strength: Double
            let area: Double
        }

        let length: Double
        let courses: [Course]
        /// Where the fingerboard ends, from the nut.
        let reach: Double
        /// The gap under a resting string: at the nut, the gain to the board's end, and the board's hollow.
        let gap: (nut: Double, rise: Double, hollow: Double)
        /// The fingertip's width and radius.
        let tip: (width: Double, radius: Double)
        /// How much a pressed fingertip shortens each string beyond its centre, low to high.
        let shortening: [Double]
        let signature: [Signature]
        /// Where the dense row of resonances starts, how far apart they lie on average, and where it ends.
        let row: (from: Double, spacing: Double, to: Double)
        /// The bridge's own resonance, which lifts the body's response around it: its frequency and width in octaves.
        let hill: (frequency: Double, width: Double)
        /// The area that breathes with a resonance of the dense row, in m², where it is largest.
        let area: Double
        /// The frequency at which the row's sound changes hands. Up to it the part that goes with the bridge breathes
        /// with the whole `area`, and above it with less, as the square of the frequency; the part drawn by chance
        /// grows as the square of the frequency up to it, and stays above it.
        let corner: Double
        /// How large the part of a row resonance's sound that is drawn by chance is, at the corner and above, against
        /// the part that goes with the bridge at the corner and below.
        let scatter: Double
        /// Below this frequency every direction hears the body alike.
        let together: Double
    }
}

extension Instrument.Fiddle {
    /// About a millimetre, 2⁻¹⁰ m: the depth the contacts are given at, as the bass's.
    static let depth = Space.Physical.metres(0x1p-10)

    /// Steel's density, in kg/m³ (Issanchou et al. 2017, as the bass takes it).
    static let steel = 1.17e-3 / (Double.pi * 0.43e-3 * 0.43e-3 / 4)

    func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        let place = place.underlying
        let along = Swift.min(place / reach, 1)
        return Space.Physical.metres(gap.nut + gap.rise * along + gap.hollow * Double.math.sin(Double.pi * along))
    }

    func board(_ rubbing: Instrument.Loss) -> Acoustics.String.Board {
        let gap = self.gap
        let reach = self.reach
        return Acoustics.String.Board(
            reach: Space.Physical.metres(reach),
            contact: Contact(pushing: Force.newtons(195_312.5), at: Self.depth),
            friction: rubbing.friction,
            creep: rubbing.creep,
            damping: rubbing.damping,
            clearance: { place in
                let along = Swift.min(place.underlying / reach, 1)
                return Space.Physical.metres(
                    gap.nut + gap.rise * along + gap.hollow * Double.math.sin(Double.pi * along)
                )
            }
        )
    }

    func frequency(_ course: Int) -> Double { courses[course].pitch.frequency(in: Instrument.tuning).underlying }

    func density(_ course: Int) -> Double {
        let frequency = frequency(course)
        return courses[course].tension / (4 * length * length * frequency * frequency)
    }

    func string(
        _ course: Int,
        rubbing: Instrument.Loss,
        every interval: Time.Duration.Value<Double>
    ) -> Acoustics.String {
        let one = courses[course]
        let diameter = Space.Physical.metres(one.diameter)
        var string = Acoustics.String(
            length: Space.Physical.metres(length),
            tension: Force.newtons(one.tension),
            density: Density.Linear.amount(density(course)),
            stiffness: Rigidity.Flexural.amount(one.stiffness),
            losses: one.steel ? .steel(diameter: diameter) : .nylon(diameter: diameter),
            board: board(rubbing),
            every: interval
        )
        string.twist = twist(course)
        return string
    }

    /// How a string twists under the bow (rule-codes/Issues#378).
    ///
    /// - A wound, synthetic-cored string twists as the Dominant cello D Woodhouse (2003, "Bowed string simulation
    ///   using a thermal friction model", Acta Acustica united with Acustica 89, §3) measured: at 1060 m/s, its
    ///   impedance at the surface 3.27 times its impedance across (1.8 against 0.55 N s/m). Taking one measured
    ///   string's twist for every wound string is a choice: these strings' own values are not in print here.
    /// - A plain steel string twists as solid steel (`Twist.solid`): at √(G/ρ), with G = E / (2(1 + ν)) = 76.9 GPa
    ///   from E = 200 GPa and ν = 0.3 (chosen, steel's usual value), and ρ = `steel`: about 3090 m/s.
    /// - Every twist loses with Q = 45, as Woodhouse and Loach (1999, "The torsional behaviour of cello strings",
    ///   Acustica 85, 734–740) found for a cello string's first twisting modes. No value for a plain steel string
    ///   was found in print; it takes the same.
    func twist(_ course: Int) -> Acoustics.String.Twist {
        let loss = Loss.amount(1.0 / 45)
        guard !courses[course].steel else {
            let speed = (200e9 / (2 * (1 + 0.3)) / Self.steel).squareRoot()
            return .solid(density: Density.Linear.amount(density(course)), speed: Velocity.amount(speed), loss: loss)
        }
        return Acoustics.String.Twist(
            speed: Velocity.amount(1060),
            inertia: Density.Linear.amount(3.27 * impedance(course) / 1060),
            loss: loss
        )
    }

    func impedance(_ course: Int) -> Double { (courses[course].tension * density(course)).squareRoot() }

    func place(raising semitones: Double, on string: Int) -> Space::Space.Length<Space.Physical, Double> {
        let shortening = self.shortening[Swift.min(Swift.max(string, 0), self.shortening.endIndex - 1)]
        return Space.Physical.metres(length * (1 - Double.math.pow(2, -semitones / 12)) - shortening)
    }

    func fingertip(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>,
        _ loss: Instrument.Loss
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(tip.width),
            radius: Space.Physical.metres(tip.radius),
            centre: centre,
            contact: Contact(pushing: Force.newtons(12.207_031_25), at: Self.depth, exponent: 1.5),
            friction: loss.friction,
            creep: loss.creep,
            damping: loss.damping
        )
    }

    func flat(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(2 * tip.width),
            radius: Space.Physical.metres(tip.radius),
            centre: centre,
            contact: Contact(pushing: Force.newtons(6.103_515_625), at: Self.depth, exponent: 1.5),
            friction: Friction.amount(0.8),
            creep: Velocity.amount(0.05),
            damping: Slowness.amount(4)
        )
    }

    func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(-clearance(at: place).underlying + tip.radius - 0.0008)
    }

    func laid(
        at place: Space::Space.Length<Space.Physical, Double>,
        on string: Int,
        _ loss: Instrument.Loss
    ) -> Space::Space.Length<Space.Physical, Double> {
        let tip = fingertip(at: place, centre: .zero, loss)
        let clearance = clearance(at: place).underlying
        let along = place.underlying
        let pull = courses[string].tension * clearance * (1 / along + 1 / (length - along))
        let give =
            tip.contact.depth.underlying
            * Double.math.pow(pull / tip.contact.push.underlying, 1 / tip.contact.exponent)
        return Space.Physical.metres(tip.radius.underlying - clearance - give)
    }

    /// The body's resonances: the signature ones, then a dense row placed by chance, lifted around the bridge's own
    /// resonance and falling off above it.
    ///
    /// What the bridge feels and what is heard are kept apart: the same resonances (the same poles) serve both, and
    /// what is heard of each has its own size and sign, as Maestre, Scavone and Smith (2013, SMAC) and their later
    /// joint models of admittance and radiation do it (known here at second hand only).
    ///
    /// - A signature resonance is heard as a small breathing source of its area at a metre, the same all round: the
    ///   pressure is ρ S / (4π r) times how fast the area quickens. Its area is fixed, sign included, and no draw
    ///   changes it (`Resonances.add(_:sharpness:strength:fixed:using:)`).
    /// - A resonance of the row is heard by its speed (`Resonances.add(_:sharpness:strength:direct:scattered:
    ///   together:using:)`). WHY: heard by how it quickens, a resonance passes the bare pull of the string at every
    ///   frequency above itself, and a row of them left the body's sound flat to the top of hearing; heard by its
    ///   speed, a resonance falls away above itself by 6 dB an octave. One part of what is heard goes with the bridge
    ///   and one is drawn by chance; `corner` and `scatter` say how much of each. Low resonances send the chance part
    ///   alike all round; above `together` the directions come apart over an octave.
    func body(
        heard ears: Cardinal,
        mass: Mass.Value<Double>,
        upward: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        var body = Instrument.Resonances(ears: Int(clamping: ears), mass: mass, upward: upward)
        let air = Instrument.air.density.underlying
        for one in signature {
            body.add(
                one.frequency,
                sharpness: Loss::Loss.Quality.amount(one.sharpness),
                strength: one.strength,
                fixed: air * one.area / (4 * Double.pi),
                using: &generator
            )
        }
        var frequency = row.from
        while frequency < row.to {
            let off = Double.math.log2(frequency / hill.frequency) / hill.width
            let lift = 1 + 1.5 * Double.math.exp(-off * off)
            // WHY: above the bridge's resonance the bridge passes less of the strings' pull to the body.
            let falling = frequency > hill.frequency ? Double.math.pow(hill.frequency / frequency, 1.5) : 1
            let draw: Double = generator.unit()
            let placed = frequency * (1 + 0.1 * (draw - 0.5))
            let loud = air * area / (4 * Double.pi)
            let above = placed / corner
            body.add(
                placed,
                sharpness: sharpness,
                strength: 0.5 * lift * falling,
                direct: loud * Swift.min(1, 1 / (above * above)),
                scattered: loud * scatter * Swift.min(1, above * above),
                together: Swift.min(1, Swift.max(0, 1 - Double.math.log2(placed / together))),
                using: &generator
            )
            let next: Double = generator.unit()
            frequency += row.spacing * (0.4 + 1.2 * next)
        }
        return body.modes
    }
}
