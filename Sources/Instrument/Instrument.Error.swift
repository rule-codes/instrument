extension Instrument {
    public enum Error: Swift.Error, Equatable, Sendable {
        case missing
        case ringing(Instrument.Ring)
        case mesh(Mesh<Point<3, Double>>.Error)
        case polygon(Polygon<Index<Point<3, Double>>>.Error)
        case shell(Acoustics.Shell.Error)
        case cavity(Acoustics.Cavity.Error)
    }
}

extension Instrument.Error: Swift.Hashable {}
