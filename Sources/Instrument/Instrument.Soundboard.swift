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
}

extension Instrument.Soundboard: Instrument.Part {
    public var body: Instrument.Empty { Instrument.Empty() }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.soundboard = self }
}
