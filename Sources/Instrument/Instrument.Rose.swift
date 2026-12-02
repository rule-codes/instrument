extension Instrument {
    /// The rose: the round sound hole in the soundboard, on the centre line, taken as open.
    public struct Rose: Hashable, Sendable {
        public var radius: Space::Space.Length<Space.Physical, Double>
        /// Where its centre is, as a share of the body's length from the tail.
        public var at: Double

        /// 80 mm across, between Firth's upper two bars, at 35 cm of a 45 cm body (chosen, as
        /// rule-codes/acoustics-cavity's lute).
        public init(radius: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.04), at: Double = 35.0 / 45) {
            self.radius = radius
            self.at = at
        }
    }
}

extension Instrument.Rose: Instrument.Part {
    public var body: Never { fatalError("a rose lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.rose = self }
}
