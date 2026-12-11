extension Instrument {
    public struct Rose: Hashable, Sendable {
        public var radius: Space::Space.Length<Space.Physical, Double>
        public var at: Double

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
