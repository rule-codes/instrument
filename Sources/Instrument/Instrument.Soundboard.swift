extension Instrument {
    /// The soundboard: a flat plate of quartersawn wood over the bowl, its grain along the body.
    public struct Soundboard: Hashable, Sendable {
        public var thickness: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood

        /// 2.5 mm of Sitka spruce: the thickness Rossing (2010, p. 41) gives for a lute's top, citing Jahnel (1981).
        public init(
            thickness: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0025),
            wood: Instrument.Wood = .sitkaSpruce
        ) {
            self.thickness = thickness
            self.wood = wood
        }

        /// The board `thick`.
        public func thickness(_ thick: Space::Space.Length<Space.Physical, Double>) -> Self {
            var board = self
            board.thickness = thick
            return board
        }

        /// The board of `wood`.
        public func wood(_ wood: Instrument.Wood) -> Self {
            var board = self
            board.wood = wood
            return board
        }
    }
}

extension Instrument.Soundboard: Instrument.Part {
    public var body: Never { fatalError("a soundboard lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.soundboard = self }
}
