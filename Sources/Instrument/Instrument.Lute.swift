internal import Numeric

extension Instrument {
    /// A Renaissance lute in G: six courses of gut strings, the lower three with an octave string beside the
    /// fundamental, over a fretted neck, pulling at one bridge on a bowl-backed body computed from its geometry.
    ///
    /// The lute is its parts, written as its `body`: a bowl, a soundboard, bars, a rose, a bridge and its courses.
    /// Each is a value here, so another lute is the same parts changed.
    public struct Lute: Hashable, Sendable {
        /// The sounding length of the strings, nut to bridge (chosen: a tenor lute of 60 cm).
        public var length: Space::Space.Length<Space.Physical, Double>
        /// How an open string loses its ringing.
        public var ringing: Ringing
        /// What a pressing fingertip takes from the string.
        public var tip: Loss
        public var bowl: Bowl
        public var soundboard: Soundboard
        public var bars: Bars
        public var rose: Rose
        public var bridge: Bridge
        public var strings: Courses
        /// How finely the body is cut into facets and cells: as many across it.
        public var cells: Int
        /// How many of the shell's and of the coupled body's lowest modes are kept.
        public var count: Int
        /// The loss factor of the wood of the bowl and the board: an effective one, standing also for the losses the
        /// computed body leaves out (glue, bars, bridge, the player's hold). No measured value for a lute was reached.
        /// A guitar's body has modal loss factors of 1 to 2 % (Elie, Gautier and David 2012, "Macro parameters
        /// describing the mechanical behavior of classical guitars", JASA). At 0.03 the modes from 300 Hz to 1.2 kHz whose energy is mostly in the
        /// wood have Q of 17 to 45, the one at 370 Hz 35; at 0.01 that one had 104, and F sharp 4, on it, sounded as
        /// three lines 5 to 12 dB apart, where now the two beside it are 21 dB under.
        public var loss: Double

        public init(
            length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.60),
            ringing: Ringing = .fitted(
                .init(
                    low: Time.Duration.seconds(5),
                    high: Time.Duration.seconds(0.6),
                    top: Frequency.hertz(2_500)
                )
            ),
            tip: Loss = .init(damping: Slowness.amount(13.5), friction: Loss.skin, creep: Velocity.amount(0.000094)),
            bowl: Bowl = .gamut,
            soundboard: Soundboard = .init(),
            bars: Bars = .init(),
            rose: Rose = .init(),
            bridge: Bridge = .init(),
            strings: Courses = Lute.inG,
            cells: Cardinal = 12,
            count: Cardinal = 300,
            loss: Double = 0.03
        ) {
            self.length = length
            self.ringing = ringing
            self.tip = tip
            self.bowl = bowl
            self.soundboard = soundboard
            self.bars = bars
            self.rose = rose
            self.bridge = bridge
            self.strings = strings
            self.cells = Int(bitPattern: cells)
            self.count = Int(bitPattern: count)
            self.loss = loss
        }
    }
}

extension Instrument.Lute {

    @available(
        *,
        deprecated,
        message: "cells and count are Cardinal counts: pass Cardinal(UInt(n)), or a literal"
    )
    @_disfavoredOverload
    public init(
        length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.60),
        ringing: Instrument.Ringing = .fitted(
            .init(
                low: Time.Duration.seconds(5),
                high: Time.Duration.seconds(0.6),
                top: Frequency.hertz(2_500)
            )
        ),
        tip: Instrument.Loss = .init(damping: Slowness.amount(13.5), friction: Instrument.Loss.skin, creep: Velocity.amount(0.000094)),
        bowl: Instrument.Bowl = .gamut,
        soundboard: Instrument.Soundboard = .init(),
        bars: Instrument.Bars = .init(),
        rose: Instrument.Rose = .init(),
        bridge: Instrument.Bridge = .init(),
        strings: Instrument.Courses = Instrument.Lute.inG,
        cells: some BinaryInteger,
        count: some BinaryInteger,
        loss: Double = 0.03
    ) {
        self.init(
            length: length,
            ringing: ringing,
            tip: tip,
            bowl: bowl,
            soundboard: soundboard,
            bars: bars,
            rose: rose,
            bridge: bridge,
            strings: strings,
            cells: Cardinal(UInt(cells)),
            count: Cardinal(UInt(count)),
            loss: loss
        )
    }

    @available(
        *,
        deprecated,
        message: "cells and count are Cardinal counts: pass Cardinal(UInt(n)), or a literal"
    )
    @_disfavoredOverload
    public init(
        length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.60),
        ringing: Instrument.Ringing = .fitted(
            .init(
                low: Time.Duration.seconds(5),
                high: Time.Duration.seconds(0.6),
                top: Frequency.hertz(2_500)
            )
        ),
        tip: Instrument.Loss = .init(damping: Slowness.amount(13.5), friction: Instrument.Loss.skin, creep: Velocity.amount(0.000094)),
        bowl: Instrument.Bowl = .gamut,
        soundboard: Instrument.Soundboard = .init(),
        bars: Instrument.Bars = .init(),
        rose: Instrument.Rose = .init(),
        bridge: Instrument.Bridge = .init(),
        strings: Instrument.Courses = Instrument.Lute.inG,
        cells: some BinaryInteger,
        loss: Double = 0.03
    ) {
        self.init(
            length: length,
            ringing: ringing,
            tip: tip,
            bowl: bowl,
            soundboard: soundboard,
            bars: bars,
            rose: rose,
            bridge: bridge,
            strings: strings,
            cells: Cardinal(UInt(cells)),
            count: 300,
            loss: loss
        )
    }

    @available(
        *,
        deprecated,
        message: "cells and count are Cardinal counts: pass Cardinal(UInt(n)), or a literal"
    )
    @_disfavoredOverload
    public init(
        length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.60),
        ringing: Instrument.Ringing = .fitted(
            .init(
                low: Time.Duration.seconds(5),
                high: Time.Duration.seconds(0.6),
                top: Frequency.hertz(2_500)
            )
        ),
        tip: Instrument.Loss = .init(damping: Slowness.amount(13.5), friction: Instrument.Loss.skin, creep: Velocity.amount(0.000094)),
        bowl: Instrument.Bowl = .gamut,
        soundboard: Instrument.Soundboard = .init(),
        bars: Instrument.Bars = .init(),
        rose: Instrument.Rose = .init(),
        bridge: Instrument.Bridge = .init(),
        strings: Instrument.Courses = Instrument.Lute.inG,
        count: some BinaryInteger,
        loss: Double = 0.03
    ) {
        self.init(
            length: length,
            ringing: ringing,
            tip: tip,
            bowl: bowl,
            soundboard: soundboard,
            bars: bars,
            rose: rose,
            bridge: bridge,
            strings: strings,
            cells: 12,
            count: Cardinal(UInt(count)),
            loss: loss
        )
    }
}

extension Instrument.Lute: Instrument.Part {
    public var body: some Instrument.Part {
        bowl
        soundboard
        bars
        rose
        bridge
        strings
    }
}

extension Instrument.Lute {
    /// G2 C3 F3 A3 D4 G4, the tuning of a Renaissance lute in G: the lower three courses pair a string with one an
    /// octave above, the next two are unison pairs, the top course is single. The cents are the old lute's fitted
    /// detuning within each pair. Every string pulls 29 N, about 3 kg, as lute makers string a lute today (chosen).
    public static var inG: Instrument.Courses {
        Instrument.Courses(
            [
                .init(Pitch(.g, octave: 2), strings: [.init(), .init(above: 12, cents: 4.6)]),
                .init(Pitch(.c, octave: 3), strings: [.init(), .init(above: 12, cents: -3.8)]),
                .init(Pitch(.f, octave: 3), strings: [.init(), .init(above: 12, cents: 3.3)]),
                .init(Pitch(.a, octave: 3), strings: [.init(), .init(cents: -4.3)]),
                .init(Pitch(.d, octave: 4), strings: [.init(), .init(cents: 4.0)]),
                .init(Pitch(.g, octave: 4)),
            ],
            tension: Force.newtons(29)
        )
    }

    /// The courses' pitches, low to high.
    public var courses: [Pitch] { strings.courses.map(\.pitch) }

    /// The courses' strings in order, low to high: each with its course, the pitch it sounds and its detuning.
    public var strung: [(course: Int, pitch: Pitch, cents: Double)] {
        strings.courses.indices.flatMap { course in
            strings.courses[course].strings.map {
                (course: course, pitch: strings.courses[course].pitch.transposed(by: $0.above), cents: $0.cents)
            }
        }
    }

    /// Gut: its density in kg/m³ and its stiffness in pascals, as measured on gut strings by Woodhouse and
    /// Lynch-Aird (2019, Table I); Lynch-Aird and Woodhouse (2018, Table 1 and p. 7) give 1320 kg/m³ and "about
    /// 5.5–6.5 GPa".
    static let gut = (density: 1_320.0, stiffness: 6e9)

    /// What a gut string loses, by its diameter: what the air takes, and what the gut loses inside, as
    /// `Acoustics.String.Losses.gut` cites it.
    static func losses(diameter: Space::Space.Length<Space.Physical, Double>) -> Acoustics.String.Losses {
        .gut(diameter: diameter)
    }

    /// Where the neck ends and the belly begins, from the nut: at the eighth fret (chosen).
    static var reach: Double { 0.60 * (1 - Double.math.pow(2, -8.0 / 12)) }
    /// The gap under a resting string: at the nut, and the gain to the neck's end (chosen).
    static let gap = (nut: 0.0006, rise: 0.0022)

    /// How much a pressed fingertip shortens each course's string beyond its centre, low to high, in metres: fitted so
    /// that each course plays in tune on average over its first seven frets, as a lutenist sets tied frets by ear.
    /// The fit holds the strings' stiffness; each course then plays within a cent of tune at each of those frets.
    static let shortening = [0.00942, 0.00694, 0.00572, 0.00517, 0.00506, 0.00505]

    /// The gap between a resting string and the neck, by distance from the nut.
    public static func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(gap.nut + gap.rise * Swift.min(place.underlying / reach, 1))
    }

    /// About a millimetre, 2⁻¹⁰ m: the depth the contacts here are given at, a power of two so it scales exactly.
    static let depth = Space.Physical.metres(0x1p-10)

    /// The neck: hard wood under the strings, pushing 195 kN on a metre of string pressed `depth` into it, a little
    /// friction, a little loss (all chosen).
    public var board: Acoustics.String.Board {
        Acoustics.String.Board(
            reach: Space.Physical.metres(Self.reach),
            contact: Contact(pushing: Force.newtons(195_312.5), at: Self.depth),
            friction: Friction.amount(0.1),
            damping: Slowness.amount(1),
            clearance: Self.clearance
        )
    }

    /// One string, counted from the lowest: as heavy as it must be to sound its key at this tension, its own stiffness
    /// included.
    public func string(_ index: Cardinal, every interval: Time.Duration.Value<Double>) -> Acoustics.String {
        let strung = strung
        let string = strung[Swift.min(Int(clamping: index), strung.endIndex - 1)]
        let length = length.underlying
        let pitch = string.pitch.frequency(in: Instrument.tuning).underlying * Double.math.pow(2, string.cents / 1_200)
        let pull = strings.tension.underlying
        let wavenumber = Double.pi / length
        let angular = 2 * Double.pi * pitch
        var density = pull / (4 * length * length * pitch * pitch)
        var stiffness = 0.0
        for _ in 0..<6 {
            let diameter = (4 * density / (Double.pi * Self.gut.density)).squareRoot()
            stiffness = Self.gut.stiffness * Double.pi * diameter * diameter * diameter * diameter / 64
            density =
                (pull * wavenumber * wavenumber + stiffness * wavenumber * wavenumber * wavenumber * wavenumber)
                / (angular * angular)
        }
        let tension = strings.tension
        let linear = Density.Linear.amount(density)
        let bending = Rigidity.Flexural.amount(stiffness)
        switch ringing {
        case .physical:
            let diameter = (4 * density / (Double.pi * Self.gut.density)).squareRoot()
            return Acoustics.String(
                length: self.length,
                tension: tension,
                density: linear,
                stiffness: bending,
                losses: Self.losses(diameter: Space.Physical.metres(diameter)),
                board: board,
                every: interval
            )

        case .fitted(let ring):
            return Acoustics.String(
                length: self.length,
                tension: tension,
                density: linear,
                stiffness: bending,
                decay: .init(
                    low: (Frequency.hertz(pitch), ring.low),
                    high: (ring.top, ring.high),
                    tension: tension,
                    density: linear,
                    stiffness: bending
                ),
                board: board,
                every: interval
            )
        }
    }

    /// Where a fingertip goes to raise a course by `semitones`: just behind that fret, less what the tip's own width
    /// shortens the string by.
    public func place(raising semitones: Double, on course: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        let shortening = Self.shortening[Swift.min(Int(clamping: course), Self.shortening.endIndex - 1)]
        return Space.Physical.metres(length.underlying * (1 - Double.math.pow(2, -semitones / 12)) - shortening)
    }

    /// A fingertip pressing with its end, pushing 12.2 N pressed `depth` in, with this lute's `tip` losses (the
    /// double bass's fingertip: skin's measured grip, and the bass's fitted damping and creep).
    public func fingertip(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(0.012),
            radius: Space.Physical.metres(0.007),
            centre: centre,
            contact: Contact(pushing: Force.newtons(12.207_031_25), at: Self.depth, exponent: 1.5),
            friction: tip.friction,
            creep: tip.creep,
            damping: tip.damping
        )
    }

    /// The flat of a relaxed finger lying on the string (the double bass's, chosen).
    public static func flat(
        at place: Space::Space.Length<Space.Physical, Double>,
        centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
    ) -> Acoustics.String.Finger {
        Acoustics.String.Finger(
            place: place,
            width: Space.Physical.metres(0.025),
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
    public func laid(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        let tip = fingertip(at: place, centre: .zero)
        let clearance = Self.clearance(at: place).underlying
        let along = place.underlying
        let pull = strings.tension.underlying * clearance * (1 / along + 1 / (length.underlying - along))
        let give =
            tip.contact.depth.underlying
            * Double.math.pow(pull / tip.contact.push.underlying, 1 / tip.contact.exponent)
        return Space.Physical.metres(tip.radius.underlying - clearance - give)
    }

    /// How high a fingertip's centre sits when it holds the string down at `place`.
    public static func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(-clearance(at: place).underlying + 0.007 - 0.0005)
    }

    /// Two directions a metre in front of the board, 30° to either side of the strings' line: as a listener facing
    /// the player hears it, the neck to the right.
    public static var listener: [Vector<3, Double>] {
        [Vector(x: -0.5, y: 0, z: 0.75.squareRoot()), Vector(x: 0.5, y: 0, z: 0.75.squareRoot())]
    }

    /// The body computed from the lute's parts. It takes seconds; compute it once and keep it.
    public func resonance() throws(Instrument.Error) -> Instrument.Resonance {
        try Instrument.Resonance(assembly, cells: Cardinal(UInt(cells)), count: Cardinal(UInt(count)), loss: loss)
    }

    /// The whole instrument on `resonance`, ready to be played and stepped: every string pulls at its course's
    /// place on the bridge, and the body is heard toward each of `directions`.
    public func sounding(
        on resonance: Instrument.Resonance,
        heard directions: [Vector<3, Double>] = Self.listener,
        every interval: Time.Duration.Value<Double>
    ) -> Acoustics.String.Bridge {
        let strung = strung
        return Acoustics.String.Bridge(
            strings: strung.indices.map { string(Cardinal(UInt($0)), every: interval) },
            body: resonance.resonator(strung: strung.map(\.course), heard: directions, every: interval)
        )
    }

    /// The whole instrument, its body computed first.
    public func sounding(
        heard directions: [Vector<3, Double>] = Self.listener,
        every interval: Time.Duration.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.String.Bridge {
        sounding(on: try resonance(), heard: directions, every: interval)
    }
}
