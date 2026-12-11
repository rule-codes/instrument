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
