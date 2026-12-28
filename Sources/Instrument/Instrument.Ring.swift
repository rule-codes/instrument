extension Instrument {
    public struct Ring: Hashable, Sendable {
        public var low: Time.Duration.Value<Double>
        public var high: Time.Duration.Value<Double>
        public var top: Frequency.Value<Double>

        public init(low: Time.Duration.Value<Double>, high: Time.Duration.Value<Double>, top: Frequency.Value<Double>) {
            self.low = low
            self.high = high
            self.top = top
        }
    }
}

extension Instrument.Ring {
    func decay(
        of pitch: Frequency.Value<Double>,
        tension: Force.Value<Double>,
        density: Density.Linear.Value<Double>,
        stiffness: Rigidity.Flexural.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.String.Decay {
        guard
            let decay = Acoustics.String.Decay(
                low: (pitch, low),
                high: (top, high),
                tension: tension,
                density: density,
                stiffness: stiffness
            )
        else { throw .ringing(self) }
        return decay
    }
}
