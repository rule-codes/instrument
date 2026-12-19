public import File_Cache
internal import Numeric

extension Instrument {
    public struct Lute: Hashable, Sendable {
        public var length: Space::Space.Length<Space.Physical, Double>
        public var ringing: Ringing
        public var tip: Loss
        public var bowl: Bowl
        public var soundboard: Soundboard
        public var bars: Bars
        public var rose: Rose
        public var bridge: Bridge
        public var strings: Courses
        public var cells: Int
        public var count: Int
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
    public static let inG = Instrument.Courses(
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

    public var courses: [Pitch] { strings.courses.map(\.pitch) }

    public var strung: [(course: Int, pitch: Pitch, cents: Double)] {
        var strung: [(course: Int, pitch: Pitch, cents: Double)] = []
        strung.reserveCapacity(strings.courses.reduce(0) { $0 + $1.strings.count })
        for (course, entry) in strings.courses.enumerated() {
            for string in entry.strings {
                strung.append((course: course, pitch: entry.pitch.transposed(by: string.above), cents: string.cents))
            }
        }
        return strung
    }

    static let gut = (density: 1_320.0, stiffness: 6e9)

    static func losses(diameter: Space::Space.Length<Space.Physical, Double>) -> Acoustics.String.Losses {
        .gut(diameter: diameter)
    }

    static var reach: Double { 0.60 * (1 - Double.math.pow(2, -8.0 / 12)) }
    static let gap = (nut: 0.0006, rise: 0.0022)

    static let shortening = [0.00942, 0.00694, 0.00572, 0.00517, 0.00506, 0.00505]

    public static func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(gap.nut + gap.rise * Swift.min(place.underlying / reach, 1))
    }

    static let depth = Space.Physical.metres(0x1p-10)

    public var board: Acoustics.String.Board {
        Acoustics.String.Board(
            reach: Space.Physical.metres(Self.reach),
            contact: Contact(pushing: Force.newtons(195_312.5), at: Self.depth),
            friction: Friction.amount(0.1),
            damping: Slowness.amount(1),
            clearance: Self.clearance
        )
    }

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

    public func place(raising semitones: Double, on course: Cardinal) -> Space::Space.Length<Space.Physical, Double> {
        let shortening = Self.shortening[Swift.min(Int(clamping: course), Self.shortening.endIndex - 1)]
        return Space.Physical.metres(length.underlying * (1 - Double.math.pow(2, -semitones / 12)) - shortening)
    }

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

    public static func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double> {
        Space.Physical.metres(-clearance(at: place).underlying + 0.007 - 0.0005)
    }

    public static var listener: [Vector<3, Double>] {
        [Vector(x: -0.5, y: 0, z: 0.75.squareRoot()), Vector(x: 0.5, y: 0, z: 0.75.squareRoot())]
    }

    public func resonance(in cache: File.Cache? = Instrument.Resonance.cache) throws(Instrument.Error) -> Instrument.Resonance {
        try Instrument.Resonance(assembly, cells: Cardinal(UInt(cells)), count: Cardinal(UInt(count)), loss: loss, cache: cache)
    }

    public func sounding(
        on resonance: Instrument.Resonance,
        heard directions: [Vector<3, Double>] = Self.listener,
        every interval: Time.Duration.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.String.Bridge {
        let strung = strung
        return Acoustics.String.Bridge(
            strings: strung.indices.map { string(Cardinal(UInt($0)), every: interval) },
            body: try resonance.resonator(strung: strung.map(\.course), heard: directions, every: interval)
        )
    }

    public func sounding(
        heard directions: [Vector<3, Double>] = Self.listener,
        every interval: Time.Duration.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.String.Bridge {
        try sounding(on: try resonance(), heard: directions, every: interval)
    }
}
