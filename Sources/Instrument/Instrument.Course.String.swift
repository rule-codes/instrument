extension Instrument.Course {

    /// One string of a course.
    public struct String: Hashable, Sendable {
        /// How many semitones above the course's pitch it sounds: 0 for a unison, 12 for an octave.
        public var above: Int
        /// How many cents it is tuned off that.
        public var cents: Double

        public init<Semitones: BinaryInteger>(above: Semitones, cents: Double = 0) {
            self.above = Int(above)
            self.cents = cents
        }

        /// A string in unison with the course's pitch, `cents` off it.
        public init(cents: Double = 0) {
            self.above = 0
            self.cents = cents
        }
    }
}
