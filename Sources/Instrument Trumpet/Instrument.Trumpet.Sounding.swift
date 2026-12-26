internal import Numeric
internal import Standard_Library_Extensions

extension Instrument.Trumpet {
    public struct Sounding: Sendable {
        public private(set) var tube: Acoustics.Tube
        public let frequency: Frequency.Value<Double>
        public let embouchure: Embouchure
        public private(set) var heard: Pressure.Value<Double> = .zero
        let interval: Double
        let beam: Double
        var buzz: Double
        var time = 0.0
        var opening: (x: Double, v: Double, mean: Double)
        var risen: Double?
        var hiss = 0.0
        var flow = 0.0
        var low = 0.0

        init(
            _ tube: Acoustics.Tube,
            sounding frequency: Frequency.Value<Double>,
            with embouchure: Embouchure,
            from bell: Space::Space.Length<Space.Physical, Double>
        ) {
            self.tube = tube
            self.frequency = frequency
            self.embouchure = embouchure
            self.interval = 1 / tube.rate.underlying
            self.beam = 1 - Double.math.exp(-Self.beaming * tube.air.speed.underlying / (bell.underlying * tube.rate.underlying))
            self.buzz = embouchure.buzz.underlying
            self.opening = (embouchure.opening.underlying, 0, embouchure.opening.underlying)
        }
    }
}

extension Instrument.Trumpet.Sounding {
    static let width = 0.01198
    static let sharpness = 111.7
    static let yielding = 0.1145
    static let biting = 0.02183
    static let beaming = 1.223
    static let hissing = 0.15
    static let hearing = (after: 0.015, gain: 0.1299, within: 400.0)

    public mutating func advance(
        blown breath: Pressure.Value<Double>,
        bent cents: Double = 0,
        using generator: inout some RandomNumberGenerator
    ) {
        let air = tube.air
        let bent = Double.math.pow(2, cents / 1_200)
        let buzzing = 2 * Double.pi * buzz * bent * (1 + embouchure.bite * Double.math.exp(-time / Self.biting))
        let rest = embouchure.opening.underlying
        var blown = 0.0
        if opening.x > 0 {
            blown = tube.flow(through: Space::Space.Area<Space.Physical>.amount(Self.width * opening.x), from: breath).underlying
            hiss = (hiss + 2 * generator.unit() - 1) / 2
            blown *= 1 + Self.hissing * hiss
        }
        let above = tube.pressure(blown: Flow.Volume.amount(blown)).underlying
        var pull = (breath.underlying - above) * Self.yielding - buzzing / Self.sharpness * opening.v
        pull -= buzzing * buzzing * (opening.x - rest)
        if opening.x < 0 { pull -= 3 * buzzing * buzzing * opening.x + 2 * buzzing * opening.v }
        let before = opening.x - opening.mean
        opening.v += pull * interval
        opening.x += opening.v * interval
        opening.mean += (opening.x - opening.mean) * interval * frequency.underlying / 2
        time += interval
        hear(rising: before, to: opening.x - opening.mean, wanted: frequency.underlying * bent)
        tube.step(blown: Flow.Volume.amount(blown))
        let radiated = tube.radiated.underlying
        let front = air.density.underlying / (2 * Double.pi) * (radiated - flow) / interval
        flow = radiated
        low += beam * (front - low)
        heard = Pressure.pascals(front - low / 2)
    }

    private mutating func hear(rising before: Double, to after: Double, wanted: Double) {
        guard time > 0.006, before < 0, after >= 0 else { return }
        let crossed = time - interval * after / (after - before)
        defer { risen = crossed }
        guard let risen, time > Self.hearing.after else { return }
        let octaves = Double.math.log2(1 / ((crossed - risen) * wanted))
        guard octaves.magnitude < Self.hearing.within / 1_200 else { return }
        buzz *= Double.math.pow(2, -Self.hearing.gain * octaves)
    }
}
