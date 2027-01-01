internal import Byte
public import File_Cache
internal import Numeric

extension Instrument {
    public struct Resonance: Sendable {
        public let modes: [Mode]
        public let reach: [(up: [Double], across: [Double])]
        public let computed: Bool

        let assembly: Instrument.Assembly
        let cells: Cardinal
        let count: Cardinal
        let loss: Double
        let air: Acoustics.Air
        let cache: File.Cache?
        let edition: File.Cache.Edition?
        let key: [Byte]
        let coupling: Acoustics.Cavity.Coupling?

        public init(
            _ assembly: Instrument.Assembly,
            cells: Cardinal,
            count: Cardinal,
            loss: Double,
            air: Acoustics.Air = .room,
            cache: File.Cache? = Self.cache
        ) throws(Instrument.Error) {
            try self.init(assembly, cells: cells, count: count, loss: loss, air: air, cache: cache, edition: .target)
        }

        init(
            _ assembly: Instrument.Assembly,
            cells: Cardinal,
            count: Cardinal,
            loss: Double,
            air: Acoustics.Air,
            cache: File.Cache?,
            edition: File.Cache.Edition?
        ) throws(Instrument.Error) {
            let cache = edition == nil ? nil : cache
            self.assembly = assembly
            self.cells = cells
            self.count = count
            self.loss = loss
            self.air = air
            self.cache = cache
            self.edition = edition
            self.key = cache == nil ? [] : Self.key(assembly, cells: cells, count: count, loss: loss, air: air)
            let slot = edition.map { [key] in Self.entry($0, key, "modes") }
            if let cache, let slot, let bytes = cache.bytes(for: slot), let kept = Self.decode(bytes, count: count) {
                self.modes = kept.modes
                self.reach = kept.reach
                self.computed = false
                self.coupling = nil
                return
            }
            let made = try Self.compute(assembly, cells: cells, count: count, loss: loss, air: air)
            self.coupling = made.coupling
            self.modes = made.coupling.map {
                Mode(frequency: $0.frequency, mass: $0.mass, loss: $0.loss, openings: $0.openings)
            }
            self.reach = made.reach
            self.computed = true
            if let cache, let slot {
                do {
                    try cache.keep(Self.encode(modes, reach), for: slot)
                } catch {}
            }
        }
    }
}

extension Instrument.Resonance {
    static func bars(_ sets: [Instrument.Bars], on bowl: Instrument.Bowl) -> [Acoustics.Shell.Bar] {
        sets.flatMap { bars in
            let material = Acoustics.Plate.Material(bars.wood, cut: .quarter)
            return bars.at.flatMap { share -> [Acoustics.Shell.Bar] in
                let x = bowl.along(share)
                let reach = 1.15 * bowl.half(at: x)
                let pieces = 12
                return (0..<pieces).map { index in
                    let (a, b) = (Double(index) / Double(pieces), Double(index + 1) / Double(pieces))
                    let off = (a + b - 1).magnitude
                    let height =
                        bars.ends.underlying + (bars.middle.underlying - bars.ends.underlying) * (1 - off * off)
                    return Acoustics.Shell.Bar(
                        from: Point(x: x, y: -reach + 2 * reach * a, z: 0),
                        to: Point(x: x, y: -reach + 2 * reach * b, z: 0),
                        width: bars.width,
                        height: Space.Physical.metres(height),
                        material: material,
                        side: Vector(x: 0, y: 0, z: -1)
                    )
                }
            }
        }
    }

    static func bar(_ bridge: Instrument.Bridge, on bowl: Instrument.Bowl) -> Acoustics.Shell.Bar {
        let x = bowl.along(bridge.at)
        let half = bridge.length.underlying / 2
        return Acoustics.Shell.Bar(
            from: Point(x: x, y: -half, z: 0),
            to: Point(x: x, y: half, z: 0),
            width: bridge.width,
            height: bridge.height,
            material: Acoustics.Plate.Material(bridge.wood, cut: .quarter),
            side: Vector(x: 0, y: 0, z: 1)
        )
    }

    static let sides: [(xi: Double, eta: Double)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    static let edge = 1 + 1e-9

    static func holds(_ xi: Double, _ eta: Double) -> Bool {
        xi.magnitude <= edge
            && eta.magnitude <= edge
    }

    static func reach(
        of modes: Acoustics.Cavity.Coupling,
        at place: (x: Double, y: Double),
        on faces: [(vertices: [Index<Point<3, Double>>], corners: [Point<3, Double>])],
        along direction: Vector<3, Double>
    ) -> [Double] {
        for face in faces where face.vertices.count == 4 {
            var (xi, eta) = (0.0, 0.0)
            for _ in 0..<20 {
                var (fx, fy, a, b, cc, d) = (-place.x, -place.y, 0.0, 0.0, 0.0, 0.0)
                for (corner, side) in zip(face.corners, Self.sides) {
                    let n = (1 + side.xi * xi) * (1 + side.eta * eta) / 4
                    let dxi = side.xi * (1 + side.eta * eta) / 4
                    let deta = side.eta * (1 + side.xi * xi) / 4
                    fx += n * corner.x
                    fy += n * corner.y
                    a += dxi * corner.x
                    b += deta * corner.x
                    cc += dxi * corner.y
                    d += deta * corner.y
                }
                let det = a * d - b * cc
                xi -= (d * fx - b * fy) / det
                eta -= (-cc * fx + a * fy) / det
            }
            guard Self.holds(xi, eta) else { continue }
            var sum = [Double](repeating: 0, count: modes.count)
            for (vertex, side) in zip(face.vertices, Self.sides) {
                let weight = (1 + side.xi * xi) * (1 + side.eta * eta) / 4
                sum = zip(sum, modes.reach(at: vertex, along: direction)).map { $0 + weight * $1 }
            }
            return sum
        }
        return [Double](repeating: 0, count: modes.count)
    }

    public func resonator(
        strung: [Int],
        heard directions: [Vector<3, Double>],
        every interval: Time.Duration.Value<Double>
    ) throws(Instrument.Error) -> Acoustics.Resonator {
        let density = air.density.underlying
        let sent = try radiated(toward: directions)
        var pulls: [[Double]] = []
        pulls.reserveCapacity(strung.count)
        for course in strung {
            guard course >= 0, let pull = reach.dropFirst(course).first else { throw .course(course) }
            pulls.append(pull.up)
            pulls.append(pull.across)
        }
        var resonances = modes.map { mode in
            var resonance = Acoustics.Resonator.Mode(
                frequency: mode.frequency,
                decay: Decay.amount(Double.pi * mode.frequency.underlying * mode.loss),
                mass: mode.mass,
                reach: 0
            )
            resonance.driven.reserveCapacity(pulls.count)
            resonance.heard.reserveCapacity(sent.count)
            return resonance
        }
        for pull in pulls {
            var values = pull.makeIterator()
            for index in resonances.indices {
                if let value = values.next() { resonances[index].driven.append(value) }
            }
        }
        for toward in sent {
            var volumes = toward.makeIterator()
            for index in resonances.indices {
                if let volume = volumes.next() {
                    resonances[index].heard.append(
                        .init(
                            moving: density * volume.real / (4 * Double.pi),
                            turning: -density * volume.imaginary / (4 * Double.pi)
                        )
                    )
                }
            }
        }
        return Acoustics.Resonator(resonances.filter { $0.mass.underlying > 0 }, every: interval)
    }
}

extension Instrument.Resonance {
    public static var cache: File.Cache? {
        File.Cache.directory("rule.codes/instrument").map { File.Cache($0) }
    }

    static func key(_ assembly: Instrument.Assembly, cells: Cardinal, count: Cardinal, loss: Double, air: Acoustics.Air) -> [Byte] {
        var description: Swift.String = ""
        dump((assembly, cells, count, loss, air), to: &description)
        return [Byte](utf8: "instrument.resonance\n\(description)")
    }

    static func entry(_ edition: File.Cache.Edition, _ key: [Byte], _ part: Swift.String) -> File.Cache.Key {
        File.Cache.Key(edition, of: key + [Byte](utf8: part))
    }

    static func part(toward directions: [Vector<3, Double>]) -> Swift.String {
        "radiation" + directions.lazy.map { "\($0.x.bitPattern),\($0.y.bitPattern),\($0.z.bitPattern)" }.joined(separator: ";")
    }

    static func bits(_ values: [Double], into bytes: inout [Byte]) {
        for var word in [UInt64(values.count)] + values.map(\.bitPattern) {
            for _ in 0..<8 {
                bytes.append(Byte(bitPattern: UInt8(truncatingIfNeeded: word)))
                word >>= 8
            }
        }
    }

    static func encode(_ modes: [Mode], _ reach: [(up: [Double], across: [Double])]) -> [Byte] {
        var bytes: [Byte] = []
        bits([Double(modes.count), Double(reach.count)], into: &bytes)
        for mode in modes {
            bits([mode.frequency.underlying, mode.mass.underlying, mode.loss], into: &bytes)
            bits(mode.openings, into: &bytes)
        }
        for course in reach {
            bits(course.up, into: &bytes)
            bits(course.across, into: &bytes)
        }
        return bytes
    }

    static func decode(_ bytes: [Byte], count: Cardinal) -> (modes: [Mode], reach: [(up: [Double], across: [Double])])? {
        var reader = Reader(bytes: bytes)
        guard reader.number() == 2,
            let modes = reader.double().flatMap({ UInt(exactly: $0) }), Cardinal(modes) == count,
            let courses = reader.double().flatMap({ UInt(exactly: $0) })
        else { return nil }
        var kept: [Mode] = []
        for _ in 0..<modes {
            guard reader.number() == 3, let frequency = reader.double(), let mass = reader.double(),
                let loss = reader.double(), let openings = reader.doubles()
            else { return nil }
            kept.append(
                Mode(
                    frequency: Frequency.hertz(frequency),
                    mass: Mass.kilograms(mass),
                    loss: loss,
                    openings: openings
                )
            )
        }
        var reach: [(up: [Double], across: [Double])] = []
        for _ in 0..<courses {
            guard let up = reader.doubles(), up.count == kept.count,
                let across = reader.doubles(), across.count == kept.count
            else { return nil }
            reach.append((up, across))
        }
        guard reader.offset == bytes.count else { return nil }
        return (kept, reach)
    }

    func sent(_ numbers: [Double], toward count: Int) -> [[(real: Double, imaginary: Double)]]? {
        var numbers = numbers.makeIterator()
        var sent: [[(real: Double, imaginary: Double)]] = []
        sent.reserveCapacity(count)
        for _ in 0..<count {
            var toward: [(real: Double, imaginary: Double)] = []
            toward.reserveCapacity(modes.count)
            for _ in modes {
                guard let real = numbers.next(), let imaginary = numbers.next() else { return nil }
                toward.append((real, imaginary))
            }
            sent.append(toward)
        }
        return numbers.next() == nil ? sent : nil
    }

    public func radiated(toward directions: [Vector<3, Double>]) throws(Instrument.Error) -> [[(real: Double, imaginary: Double)]] {
        let slot = cache == nil ? nil : edition.map { Self.entry($0, key, Self.part(toward: directions)) }
        if let cache, let slot, let bytes = cache.bytes(for: slot) {
            var reader = Reader(bytes: bytes)
            if let kept = reader.doubles().flatMap({ sent($0, toward: directions.count) }) { return kept }
        }
        let made: Acoustics.Cavity.Coupling =
            if let coupling {
                coupling
            } else {
                try Self.compute(assembly, cells: cells, count: count, loss: loss, air: air).coupling
            }
        let sent = made.radiated(toward: directions).map { $0.map { (real: $0.underlying.real.value, imaginary: $0.underlying.imaginary.value) } }
        if let cache, let slot {
            var bytes: [Byte] = []
            Self.bits(sent.flatMap { $0.flatMap { [$0.real, $0.imaginary] } }, into: &bytes)
            do {
                try cache.keep(bytes, for: slot)
            } catch {}
        }
        return sent
    }
}

extension Instrument.Resonance {
    static func hull(
        _ bowl: Instrument.Bowl,
        rose: Instrument.Rose,
        cells: Cardinal
    ) throws(Mesh<Point<3, Double>>.Error) -> (volume: Mesh<Point<3, Double>>.Volume, top: [(vertices: [Index<Point<3, Double>>], corners: [Point<3, Double>])], surface: Mesh<Point<3, Double>>) {
        let volume = try Mesh<Point<3, Double>>.Volume(
            under: bowl.curve,
            around: bowl.centre,
            depth: bowl.depth.underlying,
            cells: cells
        )
        let boundary = volume.boundary
        let centre = (x: bowl.along(rose.at), radius: rose.radius.underlying)
        var top: [Polygon<Index<Point<3, Double>>>] = []
        var places: [(vertices: [Index<Point<3, Double>>], corners: [Point<3, Double>])] = []
        var under: [Polygon<Index<Point<3, Double>>>] = []
        for (place, face) in boundary.faces.enumerated() {
            let at = try boundary.polygon(at: Index(Ordinal(UInt(bitPattern: place)))).vertices
            if at.allSatisfy({ $0.z.magnitude < 1e-12 }) {
                let x = at.lazy.map(\.x).reduce(0, +) / Double(at.count) - centre.x
                let y = at.lazy.map(\.y).reduce(0, +) / Double(at.count)
                if x * x + y * y >= centre.radius * centre.radius {
                    top.append(face)
                    places.append((face.vertices, at))
                }
            } else {
                under.append(face)
            }
        }
        return (volume, places, try Mesh(vertices: volume.vertices, faces: top + under))
    }

    static func compute(
        _ assembly: Instrument.Assembly,
        cells: Cardinal,
        count: Cardinal,
        loss: Double,
        air: Acoustics.Air
    ) throws(Instrument.Error) -> (coupling: Acoustics.Cavity.Coupling, reach: [(up: [Double], across: [Double])]) {
        guard
            let bowl = assembly.bowl,
            let board = assembly.soundboard,
            let rose = assembly.rose,
            let bridge = assembly.bridge,
            let courses = assembly.courses
        else { throw .missing }
        let hull: (volume: Mesh<Point<3, Double>>.Volume, top: [(vertices: [Index<Point<3, Double>>], corners: [Point<3, Double>])], surface: Mesh<Point<3, Double>>)
        do throws(Mesh<Point<3, Double>>.Error) {
            hull = try Self.hull(bowl, rose: rose, cells: cells)
        } catch {
            throw .mesh(error)
        }
        let (volume, top, surface) = hull
        let points = volume.vertices
        let cavity = Acoustics.Cavity(
            vertices: points,
            cells: volume.cells.map { cell in cell.corners.map { Int(bitPattern: $0) } }
        )
        let faces = surface.faces.map { $0.vertices.map { Int(bitPattern: $0) } }
        let neck = bowl.extent.neck - bowl.block.underlying
        let used = Set(faces.flatMap { $0 })
        var held: [Int: Acoustics.Shell.Hold] = [:]
        for (index, point) in points.enumerated() where point.x > neck && used.contains(index) { held[index] = .clamped }
        let spruce = Acoustics.Plate.Material(board.wood, cut: .quarter)
        var thicknesses: [Int: Space::Space.Measure<1, Space.Physical>.Value<Double>] = [:]
        var materials: [Int: Acoustics.Plate.Material] = [:]
        for index in top.indices {
            thicknesses[index] = board.thickness
            materials[index] = spruce
        }
        let shell = Acoustics.Shell(
            mesh: surface,
            thickness: bowl.ribs,
            material: Acoustics.Plate.Material(bowl.wood, cut: .quarter),
            grain: Vector(x: 1, y: 0, z: 0),
            thicknesses: thicknesses,
            materials: materials,
            bars: Self.bars(assembly.bars, on: bowl) + [Self.bar(bridge, on: bowl)],
            held: held
        )
        let walls: Acoustics.Shell.Modes
        do throws(Acoustics.Shell.Error) {
            walls = try Acoustics.Shell.Modes(shell, count: count)
        } catch {
            throw .shell(error)
        }
        let wall = Acoustics.Cavity.Wall(
            faces: faces,
            modes: walls.map { mode in
                Acoustics.Cavity.Wall.Mode(
                    frequency: mode.frequency,
                    mass: mode.mass,
                    loss: loss,
                    displacement: mode.shape
                )
            }
        )
        let coupling: Acoustics.Cavity.Coupling
        do throws(Acoustics.Cavity.Error) {
            let enclosed = try Acoustics.Cavity.Modes(cavity, count: 12, air: air)
            coupling = try Acoustics.Cavity.Coupling(
                enclosed,
                walls: [wall],
                openings: [
                    .circle(
                        radius: rose.radius,
                        thickness: board.thickness,
                        at: Point(x: bowl.along(rose.at), y: 0, z: 0)
                    )
                ],
                count: count
            )
        } catch {
            throw .cavity(error)
        }
        let x = bowl.along(bridge.at)
        let count = courses.courses.count
        let modes = coupling
        let reach = (0..<count).map { index in
            let y = bridge.place(of: index, among: count)
            return (
                Self.reach(of: modes, at: (x, y), on: top, along: Vector(x: 0, y: 0, z: 1)),
                Self.reach(of: modes, at: (x, y), on: top, along: Vector(x: 0, y: 1, z: 0))
            )
        }
        return (coupling, reach)
    }
}
