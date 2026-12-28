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

extension Instrument.Courses: Instrument.Part {
    public var body: Instrument.Empty { Instrument.Empty() }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.courses = self }
}
