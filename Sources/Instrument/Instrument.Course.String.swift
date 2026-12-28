extension Instrument.Course {

    public struct String: Hashable, Sendable {
        public var above: Integer
        public var cents: Double

        public init<Semitones: BinaryInteger>(above: Semitones, cents: Double = 0) {
            self.above = Integer(above)
            self.cents = cents
        }

        public init(cents: Double = 0) {
            self.above = 0
            self.cents = cents
        }
    }
}
