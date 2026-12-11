extension Instrument {
    public struct Bridge: Hashable, Sendable {
        public var at: Double
        public var length: Space::Space.Length<Space.Physical, Double>
        public var width: Space::Space.Length<Space.Physical, Double>
        public var height: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood
        public var spread: Space::Space.Length<Space.Physical, Double>

        public init(
            at: Double = 11.5 / 45,
            length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.13),
            width: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.009),
            height: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.006),
            wood: Instrument.Wood = .blackWalnut,
            spread: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.072)
        ) {
            self.at = at
            self.length = length
            self.width = width
            self.height = height
            self.wood = wood
            self.spread = spread
        }
    }
}

extension Instrument.Bridge {

    public func spread(_ spread: Space::Space.Length<Space.Physical, Double>) -> Self {
        var bridge = self
        bridge.spread = spread
        return bridge
    }

    func place(of index: Int, among count: Int) -> Double {
        count > 1 ? spread.underlying / 2 - spread.underlying * Double(index) / Double(count - 1) : 0
    }
}

extension Instrument.Bridge: Instrument.Part {
    public var body: Never { fatalError("a bridge lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bridge = self }
}
