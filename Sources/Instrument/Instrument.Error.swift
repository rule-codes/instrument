extension Instrument {
    /// Why an instrument's body could not be computed.
    public enum Error: Swift.Error, Equatable, Sendable {
        /// The assembly lacks a bowl, a soundboard, a rose, a bridge or its courses.
        case missing
        case mesh(Mesh<Point<3, Double>>.Error)
        case polygon(Polygon<Index<Point<3, Double>>>.Error)
        case shell(Acoustics.Shell.Error)
        case cavity(Acoustics.Cavity.Error)
    }
}
