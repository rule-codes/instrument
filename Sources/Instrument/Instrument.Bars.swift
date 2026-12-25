import Product_Macro

extension Instrument {
    @Memberwise
    public struct Bars: Hashable, Sendable {
        public var at: [Double] = [10.0 / 45, 20.0 / 45, 30.0 / 45, 40.0 / 45]
        public var width: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0042)
        public var middle: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0158)
        public var ends: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.006)
        public var wood: Instrument.Wood = .spruce.sitka
    }
}

extension Instrument.Bars: Instrument.Part {
    public var body: Never { fatalError("bars lay themselves") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bars.append(self) }
}
