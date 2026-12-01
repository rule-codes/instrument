extension Instrument {
    /// The courses, low to high: each a pitch and the strings that sound it, every string at one pull.
    public struct Courses: Hashable, Sendable {
        public var courses: [Course]
        /// The pull on every string.
        public var tension: Force.Value<Double>

        public init(_ courses: [Course], tension: Force.Value<Double>) {
            self.courses = courses
            self.tension = tension
        }

        /// Every string at `tension`.
        public func tension(_ tension: Force.Value<Double>) -> Self {
            var courses = self
            courses.tension = tension
            return courses
        }
    }

    /// One course: its pitch, and each of its strings as semitones above it and cents of detuning.
    public struct Course: Hashable, Sendable {
        public var pitch: Pitch
        public var strings: [String]

        public init(_ pitch: Pitch, strings: [String] = [.init()]) {
            self.pitch = pitch
            self.strings = strings
        }

        /// One string of a course.
        public struct String: Hashable, Sendable {
            /// How many semitones above the course's pitch it sounds: 0 for a unison, 12 for an octave.
            public var above: Int
            /// How many cents it is tuned off that.
            public var cents: Double

            public init(above: Int = 0, cents: Double = 0) {
                self.above = above
                self.cents = cents
            }
        }
    }
}

extension Instrument.Courses: Instrument.Part {
    public var body: Never { fatalError("courses lay themselves") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.courses = self }
}
