public import File_Cache

extension Instrument.Resonance {
    public struct Mode: Hashable, Sendable {
        public let frequency: Frequency.Value<Double>
        public let mass: Mass.Value<Double>
        public let loss: Double
        public let openings: [Double]
    }
}
