internal import Numeric
import Product_Macro
internal import Standard_Library_Extensions

extension Instrument {
    @Memberwise
    @frozen public struct Trumpet: Hashable, Sendable {
        public var bore: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.00583)
        public var bell: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.03485)
        public var flare: Double = 0.5144
        public var steepening: Double = 3.117
    }
}

extension Instrument.Trumpet {
    static let cup = (depth: 0.01692, radius: 0.009653)
    static let throat = (length: 0.004529, radius: 0.002417)
    static let backbore = (length: 0.07217, radius: 0.004437)
    static let leadpipe = (length: 0.2129, radius: 0.004306)
    static let flaring = 0.5035
    static let losing = Frequency.hertz(212.3)
    static let smoothing = 0.7156
    static let shortest = 0.02
    static let flat: [Cardinal: (open: Double, lowered: Double)] = [
        2: (66.3, -1.13), 3: (44.1, -2.1), 4: (62.4, -0.35), 5: (38.5, 0.33), 6: (25.0, 0.35), 8: (31.2, 1.08),
    ]

    public static let range: ClosedRange<Pitch> = Pitch(.f.sharp, octave: 3)...Pitch(.c, octave: 6)
    public static let tongue = Time.Duration.seconds(0.0005)

    static let middle = 392.0
    static let blowing = (soft: 1249.0, loud: 16282.5, climb: 1.106)
    static let tightness = (rest: 0.8614, strength: -0.1080, height: 0.0930, strengths: -0.0244, both: -0.0026, heights: 0.0170)
    static let bite = (rest: 0.1748, strength: 0.0291, height: -0.0931)
    static let gap = (rest: 4.573e-5, height: 0.04679, breath: 0.1086, at: 3_000.0)

    public static func reached(_ pitch: Pitch) -> Pitch {
        var reached = pitch
        while reached < range.lowerBound { reached = reached.transposed(by: 12) }
        while reached > range.upperBound { reached = reached.transposed(by: -12) }
        return reached
    }

    func radius(at place: Double) -> Double {
        let bore = bore.underlying
        var place = place
        if place < Self.cup.depth {
            let along = place / Self.cup.depth
            return Self.throat.radius + (Self.cup.radius - Self.throat.radius) * (1 - along * along).squareRoot()
        }
        place -= Self.cup.depth
        if place < Self.throat.length { return Self.throat.radius }
        place -= Self.throat.length
        if place < Self.backbore.length {
            return Self.throat.radius.interpolated(to: Self.backbore.radius, at: place / Self.backbore.length)
        }
        place -= Self.backbore.length
        guard place < Self.leadpipe.length else { return bore }
        return Self.leadpipe.radius.interpolated(to: bore, at: place / Self.leadpipe.length)
    }

    func tube(cylinder: Double, every interval: Double, in air: Acoustics.Air) -> Acoustics.Tube {
        let section = air.speed.underlying * interval
        let pipe = Self.cup.depth + Self.throat.length + Self.backbore.length + Self.leadpipe.length
        let first = Int((pipe / section).rounded(.up))
        let wanted = Swift.max((pipe + cylinder) / section - Double(first), 1)
        let straight = Int(wanted)
        let bore = bore.underlying
        let bell = bell.underlying
        let mouth = Self.flaring / (Double.math.pow(bell / bore, 1 / flare) - 1)
        let flaring = Swift.max(Int((Self.flaring / section).rounded()), 1)
        var areas: [Double] = []
        areas.reserveCapacity(first + straight + flaring)
        for index in 0..<first {
            let squares = (0..<8).map { part in
                let radius = radius(at: (Double(index) + (Double(part) + 0.5) / 8) * section)
                return radius * radius
            }
            areas.append(squares.reduce(0, +) / 8)
        }
        areas.append(contentsOf: repeatElement(bore * bore, count: straight))
        for index in 0..<flaring {
            let left = Self.flaring * (1 - (Double(index) + 0.5) / Double(flaring))
            let radius = bell * Double.math.pow(mouth / (left + mouth), flare)
            areas.append(radius * radius)
        }
        return Acoustics.Tube(
            areas.map { Space::Space.Area<Space.Physical>.amount(Double.pi * $0) },
            stepped: Frequency.hertz(1 / interval),
            losing: Self.losing,
            steepening: Acoustics.Tube.Steepening(
                sections: first..<(first + straight),
                growth: steepening,
                smoothing: Self.smoothing,
                trim: Space.Physical.metres((wanted - Double(straight)) * section)
            ),
            in: air
        )
    }

    public func breath(for frequency: Frequency.Value<Double>, strength: Double) -> Pressure.Value<Double> {
        let blowing = Self.blowing
        return Pressure.pascals(
            blowing.soft * Double.math.pow(blowing.loud / blowing.soft, strength)
                * Double.math.pow(frequency.underlying / Self.middle, blowing.climb)
        )
    }

    public func embouchure(for frequency: Frequency.Value<Double>, strength: Double) -> Embouchure {
        let height = Double.math.log2(frequency.underlying / Self.middle)
        let breath = breath(for: frequency, strength: strength)
        let tightness = Self.tightness
        var tight = tightness.rest + tightness.strength * strength + tightness.height * height
        tight += tightness.strengths * strength * strength + tightness.both * height * strength + tightness.heights * height * height
        let gap = Self.gap
        return Embouchure(
            buzz: frequency * tight,
            bite: Self.bite.rest + Self.bite.strength * strength + Self.bite.height * height,
            opening: Space.Physical.metres(
                gap.rest * Double.math.pow(2, height * gap.height) * Double.math.pow(breath.underlying / gap.at, gap.breath)
            )
        )
    }

    public func sounding(
        on tube: Acoustics.Tube,
        at frequency: Frequency.Value<Double>,
        strength: Double
    ) -> Sounding {
        Sounding(tube, sounding: frequency, with: embouchure(for: frequency, strength: strength), from: bell)
    }

    public func tube(
        sounding frequency: Frequency.Value<Double>,
        every interval: Time.Duration.Value<Double>,
        in air: Acoustics.Air = .room
    ) -> Acoustics.Tube {
        let fingering = Fingering(for: frequency)
        let partial = Double(Int(clamping: fingering.partial))
        let bent = Self.flat[fingering.partial] ?? (0, 0)
        let flat = bent.open + bent.lowered * Double(Int(clamping: fingering.lowered))
        let wanted = frequency.underlying * Double.math.pow(2, -flat / 1_200)
        let wave = (2 * partial - 1) * air.speed.underlying / (4 * wanted)
        var cylinder = Swift.max(wave - 0.9, 0.05)
        var tube = tube(cylinder: cylinder, every: interval.underlying, in: air)
        for _ in 0..<12 {
            guard let resonance = tube.resonance(near: Frequency.hertz(wanted)) else { break }
            let change = (resonance.underlying / wanted - 1) * wave
            cylinder = Swift.max(cylinder + change, Self.shortest)
            tube = self.tube(cylinder: cylinder, every: interval.underlying, in: air)
            if change.magnitude < 2e-5 { break }
        }
        return tube
    }
}
