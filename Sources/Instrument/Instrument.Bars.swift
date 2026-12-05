extension Instrument {
    /// Bars glued across the inside of the soundboard, against the grain, each a beam of its true section, highest
    /// in the middle and falling to the ends.
    public struct Bars: Hashable, Sendable {
        /// Where each bar lies, as a share of the body's length from the tail.
        public var at: [Double]
        public var width: Space::Space.Length<Space.Physical, Double>
        /// How high a bar is in the middle and at its ends.
        public var middle: Space::Space.Length<Space.Physical, Double>
        public var ends: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood

        /// Firth's four bars at 10, 20, 30 and 40 cm from the tail of a 45 cm body (Rossing 2010, Fig. 3.27b,
        /// p. 42), with Schreiner's measured section from the Jauch lute: 4.2 mm wide, 15.8 mm high in the middle
        /// falling to 6 mm at the ribs, of Sitka spruce.
        public init(
            at: [Double] = [10.0 / 45, 20.0 / 45, 30.0 / 45, 40.0 / 45],
            width: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0042),
            middle: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0158),
            ends: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.006),
            wood: Instrument.Wood = .spruce.sitka
        ) {
            self.at = at
            self.width = width
            self.middle = middle
            self.ends = ends
            self.wood = wood
        }
    }
}

extension Instrument.Bars {

    /// The bars `middle` high in the middle and `ends` high at their ends.
    public func height(middle: Space::Space.Length<Space.Physical, Double>, ends: Space::Space.Length<Space.Physical, Double>) -> Self {
        var bars = self
        bars.middle = middle
        bars.ends = ends
        return bars
    }
}

extension Instrument.Bars: Instrument.Part {
    public var body: Never { fatalError("bars lay themselves") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bars.append(self) }
}
