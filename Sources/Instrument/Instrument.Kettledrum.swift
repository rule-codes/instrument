internal import Numeric
internal import Random

extension Instrument {
    public struct Kettledrum: Hashable, Sendable {
        /// The pitch the drum is tuned to: its (1,1) mode.
        public let principal: Frequency.Value<Double>
        public let head: Acoustics.Membrane

        public init(
            sounding principal: Frequency.Value<Double>,
            radius: Space::Space.Length<Space.Physical, Double>,
            in air: Acoustics.Air = .room
        ) {
            self.principal = principal
            let wavenumber = 3.831705970207512 / radius.underlying
            let moved = Self.density + Self.load * air.density.underlying / wavenumber
            let angular = 2 * Double.pi * principal.underlying
            self.head = Acoustics.Membrane(
                radius: radius,
                tension: Tension.Surface.amount(angular * angular * moved / (wavenumber * wavenumber)),
                density: Density.Surface.amount(Self.density),
                load: Self.load
            )
        }
    }
}

extension Instrument.Kettledrum {
    static let density = 0.262
    static let thickness = 1.9e-4
    static let modulus = 3.5e9
    static let narrowing = 0.49
    static let load = 3.95
    static let ringing = 2.0
    static let place = 0.75
    static let patch = Space.Physical.metres(0.015)

    static let measured: [(diameters: UInt, circles: UInt, ratio: Double)] = [
        (0, 1, 0.81), (1, 1, 1.00), (2, 1, 1.50), (0, 2, 1.65), (3, 1, 1.97),
        (1, 2, 2.00), (4, 1, 2.44), (2, 2, 2.86), (0, 3, 2.71), (5, 1, 2.91),
    ]

    /// A head of 12 g on a felt that pushes as 1.5 × 10¹⁵ N/m⁵ × δ⁵, given at δ₀ = 2⁻¹⁰ m, where it pushes
    /// 1.5 × 10¹⁵ × 2⁻⁵⁰ N, about 1.33 N.
    public static var felt: Acoustics.Striker {
        Acoustics.Striker(
            mass: Mass.kilograms(0.012),
            contact: Contact(pushing: Force.newtons(1.5e15 * 0x1p-50), at: Space.Physical.metres(0x1p-10), exponent: 5)
        )
    }

    /// How much tighter the head is held the further it moves.
    public var stiffening: Stiffness.Cubic.Value<Double> {
        let radius = head.radius.underlying
        return Stiffness.Cubic.amount(
            Self.modulus * Self.thickness / (2 * (1 - Self.narrowing * Self.narrowing) * Double.pi * radius * radius)
        )
    }

    public func frequency(of mode: Acoustics.Membrane.Mode, in air: Acoustics.Air = .room) -> Frequency.Value<Double> {
        let known = Self.measured.first {
            Cardinal($0.diameters) == mode.diameters && Cardinal($0.circles) == mode.circles
        }
        return known.map { Frequency.hertz($0.ratio * principal.underlying) } ?? head.frequency(of: mode, in: air)
    }

    public func decay(of mode: Acoustics.Membrane.Mode, in air: Acoustics.Air = .room) -> Decay.Value<Double> {
        let frequency = frequency(of: mode, in: air)
        let inner = 6.908 / Swift.min(8, 6.5 * Double.math.pow(340 / frequency.underlying, 1.5))
        return Decay.amount((head.radiated(by: mode, at: frequency, in: air).underlying + inner) / Self.ringing)
    }

    public func modes(
        heard directions: [Vector<3, Double>],
        below top: Frequency.Value<Double> = Frequency.hertz(6_500),
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        var modes: [Acoustics.Resonator.Mode] = []
        for mode in head.modes(below: top, in: air) {
            let diameters = Double(Int(clamping: mode.diameters))
            let frequency = frequency(of: mode, in: air)
            let decay = decay(of: mode, in: air)
            let mass = head.mass(of: mode, in: air)
            let felt =
                head.shape(of: mode, at: Space.Physical.metres(Self.place * head.radius.underlying))
                * head.patch(of: mode, across: Self.patch)
            let turn: Double = generator.unit() * 2 * Double.pi
            let split: Double = 0.001 + 0.004 * generator.unit()
            let quarter = Int(clamping: mode.diameters) % 4
            let beams = directions.map {
                air.density.underlying
                    * head.area(of: mode, at: frequency, tilted: Self.tilt(of: $0), in: air).underlying
                    / (2 * Double.pi)
            }
            let partners = diameters == 0 ? 1 : 2
            var partner = 0
            while partner < partners {
                let second = partner == 1
                let facing = second ? Double.math.sin(-diameters * turn) : Double.math.cos(-diameters * turn)
                var heard: [Acoustics.Resonator.Mode.Heard] = []
                heard.reserveCapacity(directions.count)
                for (direction, beam) in zip(directions, beams) {
                    let angle = diameters * (Self.around(of: direction) - turn)
                    let gain = beam * (diameters == 0 ? 1 : second ? Double.math.sin(angle) : Double.math.cos(angle))
                    switch quarter {
                    case 0: heard.append(.init(moving: gain))
                    case 1: heard.append(.init(moving: 0, turning: gain))
                    case 2: heard.append(.init(moving: -gain))
                    default: heard.append(.init(moving: 0, turning: -gain))
                    }
                }
                modes.append(
                    .init(
                        frequency: diameters == 0 ? frequency : frequency * (1 + (second ? -split : split) / 2),
                        decay: decay,
                        mass: mass,
                        reach: felt * (diameters == 0 ? 1 : facing),
                        stretch: head.stretch(of: mode),
                        heard: heard
                    )
                )
                partner += 1
            }
        }
        let most = modes.map { ($0.reach / $0.mass.underlying).magnitude }.max() ?? 0
        return modes.filter { ($0.reach / $0.mass.underlying).magnitude > 1e-4 * most }
    }

    public func resonator(
        heard directions: [Vector<3, Double>],
        below top: Frequency.Value<Double> = Frequency.hertz(6_500),
        every interval: Time.Duration.Value<Double>,
        in air: Acoustics.Air = .room,
        using generator: inout some RandomNumberGenerator
    ) -> Acoustics.Resonator {
        Acoustics.Resonator(
            modes(heard: directions, below: top, in: air, using: &generator),
            stiffening: stiffening,
            every: interval
        )
    }
}

extension Instrument.Kettledrum {
    /// The angle of a direction from straight above the head, the head lying in the plane z = 0.
    static func tilt(of direction: Vector<3, Double>) -> Angle.Radian.Value<Double> {
        Angle.Radian.amount(Double.acos(Swift.min(Swift.max(direction.z / direction.length, -1), 1)))
    }

    /// The angle of a direction around the head, from the stroke, which lies along x.
    static func around(of direction: Vector<3, Double>) -> Double {
        Double.atan2(direction.y, direction.x)
    }
}
