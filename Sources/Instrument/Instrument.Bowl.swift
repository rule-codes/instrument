extension Instrument {
    /// A lute's bowl: the outline of its face, how deep it is under it, its ribs, and the block at the neck that
    /// holds it. The outline lies in the plane of the soundboard, tail to neck along x, and the bowl hangs under it.
    public struct Bowl: Hashable, Sendable {
        /// The outline, a closed curve through these points, in metres.
        public var outline: [Point<2, Double>]
        /// A point well inside the outline, from which the mesher draws its rays.
        public var centre: Point<2, Double>
        /// How deep the bowl is under the soundboard.
        public var depth: Space::Space.Length<Space.Physical, Double>
        /// How thick the ribs are.
        public var ribs: Space::Space.Length<Space.Physical, Double>
        /// What the ribs are made of.
        public var wood: Instrument.Wood
        /// How much of the body, from the neck end, the neck block holds still.
        public var block: Space::Space.Length<Space.Physical, Double>

        public init(
            outline: [Point<2, Double>],
            centre: Point<2, Double>,
            depth: Space::Space.Length<Space.Physical, Double>,
            ribs: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0025),
            wood: Instrument.Wood = .blackWalnut,
            block: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.02)
        ) {
            self.outline = outline
            self.centre = centre
            self.depth = depth
            self.ribs = ribs
            self.wood = wood
            self.block = block
        }
    }
}

extension Instrument.Bowl {
    /// The size of Gamut's Fantasia model, 43.2 cm long, 31.5 cm wide and 15.3 cm deep, its outline drawn round
    /// twelve points (as rule-codes/acoustics-cavity's lute), with 2.5 mm ribs of black walnut, one of
    /// the woods Rossing (2010, p. 41) names for them, held at a 2 cm neck block (chosen).
    public static var gamut: Self {
        Self(
            outline: [
                Point(x: -0.18, y: 0), Point(x: -0.15, y: -0.11), Point(x: -0.06, y: -0.1575),
                Point(x: 0.05, y: -0.145), Point(x: 0.15, y: -0.095), Point(x: 0.225, y: -0.04),
                Point(x: 0.252, y: 0), Point(x: 0.225, y: 0.04), Point(x: 0.15, y: 0.095), Point(x: 0.05, y: 0.145),
                Point(x: -0.06, y: 0.1575), Point(x: -0.15, y: 0.11),
            ],
            centre: Point(x: -0.02, y: 0),
            depth: Space.Physical.metres(0.153)
        )
    }

    /// The ribs `thick`, of `wood`.
    public func ribs(_ thick: Space::Space.Length<Space.Physical, Double>, of wood: Instrument.Wood) -> Self {
        var bowl = self
        bowl.ribs = thick
        bowl.wood = wood
        return bowl
    }

    /// Where the tail and the neck end are along x, and the widest half width.
    var extent: (tail: Double, neck: Double, half: Double) {
        (
            outline.map(\.x).min() ?? 0,
            outline.map(\.x).max() ?? 0,
            outline.map { Swift.abs($0.y) }.max() ?? 0
        )
    }

    /// The point `share` of the way from the tail to the neck end, on the centre line.
    func along(_ share: Double) -> Double {
        let extent = extent
        return extent.tail + (extent.neck - extent.tail) * share
    }

    /// The outline's half width at x, taken as an ellipse's about the centre, reaching the widest half width.
    func half(at x: Double) -> Double {
        let extent = extent
        let reach = Swift.max(extent.neck - centre.x, centre.x - extent.tail)
        let off = (x - centre.x) / reach
        return extent.half * Swift.max(0, 1 - off * off).squareRoot()
    }

    /// Closed: drawn round its points, each span a cubic whose tangents are those of its neighbours.
    var curve: [Bezier<Point<2, Double>>] {
        let count = outline.count
        func at(_ index: Int) -> Point<2, Double> { outline[(index + count) % count] }
        return (0..<count).map { index in
            let (before, start, end, after) = (at(index - 1), at(index), at(index + 1), at(index + 2))
            return Bezier(
                start: start,
                control1: Point(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                control2: Point(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6),
                end: end
            )
        }
    }
}

extension Instrument.Bowl: Instrument.Part {
    public var body: Never { fatalError("a bowl lays itself") }
    public func assemble(into assembly: inout Instrument.Assembly) { assembly.bowl = self }
}
