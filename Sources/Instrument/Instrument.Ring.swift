extension Instrument {
    /// How long an open string rings on its own, untouched: the time to fall 60 dB at its own pitch, and at `top`.
    public struct Ring: Hashable, Sendable {
        /// The time to fall 60 dB at the string's own pitch.
        public var low: Time.Duration.Value<Double>
        /// The time to fall 60 dB at `top`.
        public var high: Time.Duration.Value<Double>
        /// The frequency `high` is given at.
        public var top: Frequency.Value<Double>

        public init(low: Time.Duration.Value<Double>, high: Time.Duration.Value<Double>, top: Frequency.Value<Double>) {
            self.low = low
            self.high = high
            self.top = top
        }
    }
}
