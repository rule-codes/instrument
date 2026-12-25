import Product_Macro

extension Instrument {
    @Memberwise
    public struct Bridge: Hashable, Sendable {
        public var at: Double = 11.5 / 45
        public var length: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.13)
        public var width: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.009)
        public var height: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.006)
        public var wood: Instrument.Wood = .blackWalnut
        public var spread: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.072)
    }
}

extension Instrument.Bridge {

    func place(of index: Int, among count: Int) -> Double {
        count > 1 ? spread.underlying / 2 - spread.underlying * Double(index) / Double(count - 1) : 0
    }
}

extension Instrument.Bridge: Instrument.Part {
    public var body: Never { fatalError("a bridge lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bridge = self }
}
