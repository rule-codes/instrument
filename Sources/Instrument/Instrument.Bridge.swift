extension Instrument {
    /// The bridge glued on the soundboard across the grain, where the strings end: a bar of its true section on the
    /// top, and the places across it where the courses pull.
    public struct Bridge: Hashable, Sendable {
        /// Where it lies, as a share of the body's length from the tail.
        public var at: Double
        public var length: Space::Space.Length<Space.Physical, Double>
        public var width: Space::Space.Length<Space.Physical, Double>
        public var height: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood
        /// How far apart the lowest and the highest course pull across it; the courses between are spread evenly,
        /// the lowest on the side of positive y.
        public var spread: Space::Space.Length<Space.Physical, Double>

        /// At Firth's 11.5 cm of a 45 cm body (Rossing 2010, Fig. 3.27b, p. 42); 130 × 9 × 6 mm of black walnut,
        /// about 4.5 g, and the courses spread over 72 mm (all three chosen: no published sizes were reached).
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

        /// The courses spread over `spread` across the bridge.
        public func spread(_ spread: Space::Space.Length<Space.Physical, Double>) -> Self {
            var bridge = self
            bridge.spread = spread
            return bridge
        }

        /// Across the bridge, where course `index` of `count` pulls.
        func place(of index: Int, among count: Int) -> Double {
            count > 1 ? spread.underlying / 2 - spread.underlying * Double(index) / Double(count - 1) : 0
        }
    }
}

extension Instrument.Bridge: Instrument.Part {
    public var body: Never { fatalError("a bridge lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bridge = self }
}
