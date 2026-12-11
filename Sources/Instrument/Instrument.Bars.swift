extension Instrument {
    public struct Bars: Hashable, Sendable {
        public var at: [Double]
        public var width: Space::Space.Length<Space.Physical, Double>
        public var middle: Space::Space.Length<Space.Physical, Double>
        public var ends: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood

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
