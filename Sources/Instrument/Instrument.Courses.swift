extension Instrument {
    public struct Courses: Hashable, Sendable {
        public var courses: [Course]
        public var tension: Force.Value<Double>

        public init(_ courses: [Course], tension: Force.Value<Double>) {
            self.courses = courses
            self.tension = tension
        }
    }
}

extension Instrument.Courses {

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
