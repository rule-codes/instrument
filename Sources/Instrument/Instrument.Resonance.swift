internal import Byte
public import File_Cache
internal import NIST_FIPS_180_4
internal import Numeric

extension Instrument {
    public struct Resonance: Sendable {
        public struct Mode: Hashable, Sendable {
            public let frequency: Frequency.Value<Double>
            public let mass: Mass.Value<Double>
            public let loss: Double
            public let openings: [Double]
        }

        public let modes: [Mode]
        public let reach: [(up: [Double], across: [Double])]
        public let computed: Bool

        let assembly: Instrument.Assembly
        let cells: Cardinal
        let count: Cardinal
        let loss: Double
        let cache: File.Cache?
        let key: [Byte]
        let coupling: Acoustics.Cavity.Coupling?

        public init(
            _ assembly: Instrument.Assembly,
            cells: Cardinal,
            count: Cardinal,
            loss: Double,
            cache: File.Cache? = Self.cache
        ) throws(Instrument.Error) {
            self.assembly = assembly
            self.cells = cells
            self.count = count
            self.loss = loss
            self.cache = cache
            var description: Swift.String = ""
            dump((assembly, cells, count, loss), to: &description)
            self.key = [Byte](utf8: "instrument.resonance.\(Self.format)\n\(description)")
            if let cache, let bytes = cache.bytes(for: Self.entry(key, "modes")), let kept = Self.decode(bytes) {
                self.modes = kept.modes
                self.reach = kept.reach
                self.computed = false
                self.coupling = nil
                return
            }
            let made = try Self.compute(assembly, cells: cells, count: count, loss: loss)
            self.coupling = made.coupling
            self.modes = made.coupling.map {
                Mode(frequency: $0.frequency, mass: $0.mass, loss: $0.loss, openings: $0.openings)
            }
            self.reach = made.reach
            self.computed = true
            if let cache {
                do {
                    try cache.keep(Self.encode(modes, reach), for: Self.entry(key, "modes"))
                } catch {}
            }
        }

        static func compute(
            _ assembly: Instrument.Assembly,
            cells: Cardinal,
            count: Cardinal,
            loss: Double
        ) throws(Instrument.Error) -> (coupling: Acoustics.Cavity.Coupling, reach: [(up: [Double], across: [Double])]) {
            guard
                let bowl = assembly.bowl,
                let board = assembly.soundboard,
                let rose = assembly.rose,
                let bridge = assembly.bridge,
                let courses = assembly.courses
            else { throw .missing }
            let air = Instrument.air
            let volume: Mesh<Point<3, Double>>.Volume
            do throws(Mesh<Point<3, Double>>.Error) {
                volume = try Mesh<Point<3, Double>>.Volume(
                    under: bowl.curve,
                    around: bowl.centre,
                    depth: bowl.depth.underlying,
                    cells: cells
                )
            } catch {
                throw .mesh(error)
            }
            let points = volume.vertices
            let cavity = Acoustics.Cavity(
                vertices: points,
                cells: volume.cells.map { cell in cell.corners.map { Int(bitPattern: $0) } }
            )
            let centre = (x: bowl.along(rose.at), radius: rose.radius.underlying)
            var top: [[Int]] = []
            var under: [[Int]] = []
            for face in volume.boundary.faces {
                let corners = face.vertices.map { Int(bitPattern: $0) }
                let at = corners.map { points[$0] }
                if at.allSatisfy({ Swift.abs($0.z) < 1e-12 }) {
                    let x = at.map(\.x).reduce(0, +) / Double(at.count) - centre.x
                    let y = at.map(\.y).reduce(0, +) / Double(at.count)
                    if x * x + y * y >= centre.radius * centre.radius { top.append(corners) }
                } else {
                    under.append(corners)
                }
            }
            let faces = top + under
            let neck = bowl.extent.neck - bowl.block.underlying
            let used = Set(faces.flatMap { $0 })
            let held = points.indices.filter { points[$0].x > neck && used.contains($0) }
            let spruce = Acoustics.Plate.Material(board.wood, cut: .quarter)
            var thicknesses: [Int: Space::Space.Measure<1, Space.Physical>.Value<Double>] = [:]
            var materials: [Int: Acoustics.Plate.Material] = [:]
            for index in top.indices {
                thicknesses[index] = board.thickness
                materials[index] = spruce
            }
            let shell: Acoustics.Shell
            let walls: Acoustics.Shell.Modes
            var polygons: [Polygon<Index<Point<3, Double>>>] = []
            do throws(Polygon<Index<Point<3, Double>>>.Error) {
                for face in faces { polygons.append(try Polygon(vertices: face.map { Index(Ordinal(UInt($0))) })) }
            } catch {
                throw .polygon(error)
            }
            do throws(Mesh<Point<3, Double>>.Error) {
                let mesh = try Mesh(vertices: points, faces: polygons)
                shell = Acoustics.Shell(
                    mesh: mesh,
                    thickness: bowl.ribs,
                    material: Acoustics.Plate.Material(bowl.wood, cut: .quarter),
                    grain: Vector(x: 1, y: 0, z: 0),
                    thicknesses: thicknesses,
                    materials: materials,
                    bars: Self.bars(assembly.bars, on: bowl) + [Self.bar(bridge, on: bowl)],
                    held: Dictionary(uniqueKeysWithValues: held.map { ($0, Acoustics.Shell.Hold.clamped) })
                )
            } catch {
                throw .mesh(error)
            }
            do throws(Acoustics.Shell.Error) {
                walls = try Acoustics.Shell.Modes(shell, count: Cardinal(UInt(Int(bitPattern: count))))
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
                            at: Point(x: centre.x, y: 0, z: 0)
                        )
                    ],
                    count: Cardinal(UInt(Int(bitPattern: count)))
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
                    Self.reach(of: modes, at: (x, y), on: top, points: points, along: Vector(x: 0, y: 0, z: 1)),
                    Self.reach(of: modes, at: (x, y), on: top, points: points, along: Vector(x: 0, y: 1, z: 0))
                )
            }
            return (coupling, reach)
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
                    let off = Swift.abs(a + b - 1)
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

    static func reach(
        of modes: Acoustics.Cavity.Coupling,
        at place: (x: Double, y: Double),
        on faces: [[Int]],
        points: [Point<3, Double>],
        along direction: Vector<3, Double>
    ) -> [Double] {
        for face in faces where face.count == 4 {
            let c = face.map { points[$0] }
            var (xi, eta) = (0.0, 0.0)
            for _ in 0..<20 {
                let n = [(1 - xi) * (1 - eta), (1 + xi) * (1 - eta), (1 + xi) * (1 + eta), (1 - xi) * (1 + eta)].map {
                    $0 / 4
                }
                let dxi = [-(1 - eta), 1 - eta, 1 + eta, -(1 + eta)].map { $0 / 4 }
                let deta = [-(1 - xi), -(1 + xi), 1 + xi, 1 - xi].map { $0 / 4 }
                var (fx, fy, a, b, cc, d) = (-place.x, -place.y, 0.0, 0.0, 0.0, 0.0)
                for k in (0..<4) {
                    fx += n[k] * c[k].x
                    fy += n[k] * c[k].y
                    a += dxi[k] * c[k].x
                    b += deta[k] * c[k].x
                    cc += dxi[k] * c[k].y
                    d += deta[k] * c[k].y
                }
                let det = a * d - b * cc
                guard det != 0 else { break }
                xi -= (d * fx - b * fy) / det
                eta -= (-cc * fx + a * fy) / det
            }
            guard Swift.abs(xi) <= 1 + 1e-9, Swift.abs(eta) <= 1 + 1e-9 else { continue }
            let n = [(1 - xi) * (1 - eta), (1 + xi) * (1 - eta), (1 + xi) * (1 + eta), (1 - xi) * (1 + eta)].map {
                $0 / 4
            }
            var sum = [Double](repeating: 0, count: modes.count)
            for (weight, vertex) in zip(n, face) {
                for (index, value) in modes.reach(at: Index(_unchecked: Ordinal(UInt(vertex))), along: direction).enumerated() {
                    sum[index] += weight * value
                }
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
        let density = Instrument.air.density.underlying
        let sent = try radiated(toward: directions)
        let resonances = modes.indices.map { index -> Acoustics.Resonator.Mode in
            let mode = modes[index]
            return Acoustics.Resonator.Mode(
                frequency: mode.frequency,
                decay: Decay.amount(Double.pi * mode.frequency.underlying * mode.loss),
                mass: mode.mass,
                reach: 0,
                driven: strung.flatMap { course in [reach[course].up[index], reach[course].across[index]] },
                heard: sent.map { toward in
                    let volume = toward[index]
                    return .init(
                        moving: density * volume.real / (4 * Double.pi),
                        turning: -density * volume.imaginary / (4 * Double.pi)
                    )
                }
            )
        }
        return Acoustics.Resonator(resonances.filter { $0.mass.underlying > 0 }, every: interval)
    }
}

extension Instrument.Resonance {
    static let format = 1

    public static var cache: File.Cache? {
        File.Cache.directory("rule.codes/instrument").map { File.Cache($0) }
    }

    static func entry(_ key: [Byte], _ part: Swift.String) -> File.Cache.Key {
        File.Cache.Key(digest: NIST.FIPS.`180`.`4`.SHA256.digest(key + [Byte](utf8: part)))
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

    static func decode(_ bytes: [Byte]) -> (modes: [Mode], reach: [(up: [Double], across: [Double])])? {
        var reader = Reader(bytes: bytes)
        guard let heads = reader.doubles(), heads.count == 2 else { return nil }
        let (modes, courses) = (Int(heads[0]), Int(heads[1]))
        var kept: [Mode] = []
        for _ in 0..<modes {
            guard let numbers = reader.doubles(), numbers.count == 3, let openings = reader.doubles() else { return nil }
            kept.append(
                Mode(
                    frequency: Frequency.hertz(numbers[0]),
                    mass: Mass.kilograms(numbers[1]),
                    loss: numbers[2],
                    openings: openings
                )
            )
        }
        var reach: [(up: [Double], across: [Double])] = []
        for _ in 0..<courses {
            guard let up = reader.doubles(), let across = reader.doubles() else { return nil }
            reach.append((up, across))
        }
        guard reader.offset == bytes.count else { return nil }
        return (kept, reach)
    }

    public func radiated(toward directions: [Vector<3, Double>]) throws(Instrument.Error) -> [[(real: Double, imaginary: Double)]] {
        let part: Swift.String = "radiation" + directions.map { "\($0.x.bitPattern),\($0.y.bitPattern),\($0.z.bitPattern)" }.joined(separator: ";")
        let slot = Self.entry(key, part)
        if let cache, let bytes = cache.bytes(for: slot) {
            var reader = Reader(bytes: bytes)
            var kept: [[(real: Double, imaginary: Double)]] = []
            var whole = reader.doubles().map { $0.count == directions.count * modes.count * 2 ? $0 : nil } ?? nil
            if let numbers = whole {
                for toward in 0..<directions.count {
                    kept.append(
                        (0..<modes.count).map { mode in
                            let at = 2 * (toward * modes.count + mode)
                            return (numbers[at], numbers[at + 1])
                        }
                    )
                }
                return kept
            }
            whole = nil
        }
        let made: Acoustics.Cavity.Coupling =
            if let coupling {
                coupling
            } else {
                try Self.compute(assembly, cells: cells, count: count, loss: loss).coupling
            }
        let sent = made.radiated(toward: directions).map { $0.map { (real: $0.underlying.real.value, imaginary: $0.underlying.imaginary.value) } }
        if let cache {
            var bytes: [Byte] = []
            Self.bits(sent.flatMap { $0.flatMap { [$0.real, $0.imaginary] } }, into: &bytes)
            do {
                try cache.keep(bytes, for: slot)
            } catch {}
        }
        return sent
    }
}
