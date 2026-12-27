internal import Numeric
internal import Standard_Library_Extensions

extension Instrument {
    struct Fiddle {
        let length: Double
        let courses: [Course]
        let reach: Double
        let gap: (nut: Double, rise: Double, hollow: Double)
        let tip: (width: Double, radius: Double)
        let shortening: [Double]
        let signature: [Signature]
        let row: (from: Double, spacing: Double, to: Double)
        let hill: (frequency: Double, width: Double)
        let area: Double
        let corner: Double
        let scatter: Double
        let together: Double
    }
}

extension Instrument.Fiddle {
    static let depth = Space.Physical.metres(0x1p-10)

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

    func frequency(_ course: Int, tuned tuning: Pitch.Tuning) -> Double { courses[course].pitch.frequency(in: tuning).underlying }

    func density(_ course: Int, tuned tuning: Pitch.Tuning) -> Double {
        let frequency = frequency(course, tuned: tuning)
        return courses[course].tension / (4 * length * length * frequency * frequency)
    }

    func string(
        _ course: Int,
        rubbing: Instrument.Loss,
        every interval: Time.Duration.Value<Double>,
        tuned tuning: Pitch.Tuning
    ) -> Acoustics.String {
        let one = courses[course]
        let diameter = Space.Physical.metres(one.diameter)
        var string = Acoustics.String(
            length: Space.Physical.metres(length),
            tension: Force.newtons(one.tension),
            density: Density.Linear.amount(density(course, tuned: tuning)),
            stiffness: Rigidity.Flexural.amount(one.stiffness),
            losses: one.steel ? .steel(diameter: diameter) : .nylon(diameter: diameter),
            board: board(rubbing),
            every: interval
        )
        string.twist = twist(course, tuned: tuning)
        return string
    }

    func twist(_ course: Int, tuned tuning: Pitch.Tuning) -> Acoustics.String.Twist? {
        let loss = Loss.amount(1.0 / 45)
        guard !courses[course].steel else {
            let speed = (200e9 / (2 * (1 + 0.3)) / Self.steel).squareRoot()
            return .solid(density: Density.Linear.amount(density(course, tuned: tuning)), speed: Velocity.amount(speed), loss: loss)
        }
        return Acoustics.String.Twist(
            speed: Velocity.amount(1060),
            inertia: Density.Linear.amount(3.27 * impedance(course, tuned: tuning) / 1060),
            loss: loss
        )
    }

    func impedance(_ course: Int, tuned tuning: Pitch.Tuning) -> Double { (courses[course].tension * density(course, tuned: tuning)).squareRoot() }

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

    func body(
        heard ears: Cardinal,
        mass: Mass.Value<Double>,
        upward: Double,
        sharpness: Loss::Loss.Quality.Value<Double>,
        in air: Acoustics.Air,
        using generator: inout some RandomNumberGenerator
    ) -> [Acoustics.Resonator.Mode] {
        var body = Instrument.Resonances(ears: Int(clamping: ears), mass: mass, upward: upward)
        let density = air.density.underlying
        for one in signature {
            body.add(
                one.frequency,
                sharpness: Loss::Loss.Quality.amount(one.sharpness),
                strength: one.strength,
                fixed: density * one.area / (4 * Double.pi),
                using: &generator
            )
        }
        var frequency = row.from
        while frequency < row.to {
            let off = Double.math.log2(frequency / hill.frequency) / hill.width
            let lift = 1 + 1.5 * Double.math.exp(-off * off)
            let falling = frequency > hill.frequency ? Double.math.pow(hill.frequency / frequency, 1.5) : 1
            let draw: Double = generator.unit()
            let placed = frequency * (1 + 0.1 * (draw - 0.5))
            let loud = density * area / (4 * Double.pi)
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
