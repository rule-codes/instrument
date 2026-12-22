extension Instrument {
    public struct Bowl: Hashable, Sendable {
        public var outline: [Point<2, Double>]
        public var centre: Point<2, Double>
        public var depth: Space::Space.Length<Space.Physical, Double>
        public var ribs: Space::Space.Length<Space.Physical, Double>
        public var wood: Instrument.Wood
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
    public static let gamut = Self(
        outline: [
            Point(x: -0.18, y: 0), Point(x: -0.15, y: -0.11), Point(x: -0.06, y: -0.1575),
            Point(x: 0.05, y: -0.145), Point(x: 0.15, y: -0.095), Point(x: 0.225, y: -0.04),
            Point(x: 0.252, y: 0), Point(x: 0.225, y: 0.04), Point(x: 0.15, y: 0.095), Point(x: 0.05, y: 0.145),
            Point(x: -0.06, y: 0.1575), Point(x: -0.15, y: 0.11),
        ],
        centre: Point(x: -0.02, y: 0),
        depth: Space.Physical.metres(0.153)
    )

    public func ribs(_ thick: Space::Space.Length<Space.Physical, Double>, of wood: Instrument.Wood) -> Self {
        var bowl = self
        bowl.ribs = thick
        bowl.wood = wood
        return bowl
    }

    var extent: (tail: Double, neck: Double, half: Double) {
        guard let first = outline.first else { return (0, 0, 0) }
        return outline.reduce(into: (tail: first.x, neck: first.x, half: Swift.abs(first.y))) { extent, point in
            extent.tail = Swift.min(extent.tail, point.x)
            extent.neck = Swift.max(extent.neck, point.x)
            extent.half = Swift.max(extent.half, Swift.abs(point.y))
        }
    }

    func along(_ share: Double) -> Double {
        let extent = extent
        return extent.tail + (extent.neck - extent.tail) * share
    }

    func half(at x: Double) -> Double {
        let extent = extent
        let reach = Swift.max(extent.neck - centre.x, centre.x - extent.tail)
        let off = (x - centre.x) / reach
        return extent.half * Swift.max(0, 1 - off * off).squareRoot()
    }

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
