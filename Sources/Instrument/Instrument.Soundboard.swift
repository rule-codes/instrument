extension Instrument {
    public struct Soundboard: Hashable, Sendable {
        public var thickness: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood

        public init(
            thickness: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0025),
            wood: Instrument.Wood = .spruce.sitka
        ) {
            self.thickness = thickness
            self.wood = wood
        }
    }
}

extension Instrument.Soundboard {

    public func thickness(_ thick: Space::Space.Length<Space.Physical, Double>) -> Self {
        var board = self
        board.thickness = thick
        return board
    }

    public func wood(_ wood: Instrument.Wood) -> Self {
        var board = self
        board.wood = wood
        return board
    }
}

extension Instrument.Soundboard: Instrument.Part {
    public var body: Never { fatalError("a soundboard lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.soundboard = self }
}
