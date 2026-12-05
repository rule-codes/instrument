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
    }
}

extension Instrument.Courses {

    /// Every string at `tension`.
    public func tension(_ tension: Force.Value<Double>) -> Self {
        var courses = self
        courses.tension = tension
        return courses
    }
}

extension Instrument.Courses: Instrument.Part {
    public var body: Never { fatalError("courses lay themselves") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.courses = self }
}
