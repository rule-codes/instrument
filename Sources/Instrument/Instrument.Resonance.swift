internal import Numeric

extension Instrument {
    /// A bowl-backed body computed from its parts: the bowl and the soundboard one shell of facets joined at the
    /// rim and held at the neck block, the bars and the bridge beams of their true section on it, and the air inside
    /// breathing through the rose (swift-acoustics-shell and swift-acoustics-cavity). Computed once and kept.
    ///
    /// Its modes are what the strings drive: each pulls at its own place across the bridge, up out of the board and
    /// across it, by how far each mode moves that place.
    public struct Resonance: Sendable {
        /// The body's coupled modes, lowest first.
        public let modes: Acoustics.Cavity.Coupling
        /// Per course, how far each mode moves its place on the bridge, up out of the board and across it.
        public let reach: [(up: [Double], across: [Double])]

        /// The body of `assembly`, from a mesh of `cells` across, with the `count` lowest modes of its shell and
        /// of the body, and a wall loss factor of `loss`.
        public init(
            _ assembly: Instrument.Assembly,
            cells: Cardinal,
            count: Cardinal,
            loss: Double
        ) throws(Instrument.Error) {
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
            do throws(Acoustics.Cavity.Error) {
                let enclosed = try Acoustics.Cavity.Modes(cavity, count: 12, air: air)
                self.modes = try Acoustics.Cavity.Coupling(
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
            let modes = self.modes
            self.reach = (0..<count).map { index in
                let y = bridge.place(of: index, among: count)
                return (
                    Self.reach(of: modes, at: (x, y), on: top, points: points, along: Vector(x: 0, y: 0, z: 1)),
                    Self.reach(of: modes, at: (x, y), on: top, points: points, along: Vector(x: 0, y: 1, z: 0))
                )
            }
        }
    }
}

extension Instrument.Resonance {
    /// The bars, each cut into twelve pieces of their mean height, reaching a little past the outline's half width.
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

    /// The bridge, on top of the board.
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

    /// How far each mode moves the point (x, y) of the board along `direction`: read from the corners of the
    /// board's face that holds it, by the face's bilinear shape.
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

    /// The body's modes as resonances driven at each course's place on the bridge, two drives a string (up and
    /// across), its strings `strung` course by course, and heard toward each of `directions` one metre away.
    ///
    /// What a mode sends toward a direction is `Acoustics.Cavity.Coupling.radiated(toward:)`: each part of the
    /// walls and the rose a simple source of its own motion, phased by where it is. At one metre that is
    /// ρ V(û) ä / 4π, in pascals: the in-phase part goes with the mode's acceleration, the quadrature part with
    /// its speed.
    public func resonator(
        strung: [Int],
        heard directions: [Vector<3, Double>],
        every interval: Time.Duration.Value<Double>
    ) -> Acoustics.Resonator {
        let density = Instrument.air.density.underlying
        let sent = directions.map { modes.radiated(toward: $0) }
        let resonances = modes.indices.map { index -> Acoustics.Resonator.Mode in
            let mode = modes[index]
            return Acoustics.Resonator.Mode(
                frequency: mode.frequency,
                decay: Decay.amount(Double.pi * mode.frequency.underlying * mode.loss),
                mass: mode.mass,
                reach: 0,
                driven: strung.flatMap { course in [reach[course].up[index], reach[course].across[index]] },
                heard: sent.map { toward in
                    let volume = toward[index].underlying
                    return .init(
                        moving: density * volume.real.value / (4 * Double.pi),
                        turning: -density * volume.imaginary.value / (4 * Double.pi)
                    )
                }
            )
        }
        return Acoustics.Resonator(resonances.filter { $0.mass.underlying > 0 }, every: interval)
    }
}

extension Instrument.Resonance {

    @available(
        *,
        deprecated,
        message: "rewrite: Resonance.init($0, cells: Cardinal(UInt($1)), count: Cardinal(UInt($2)), loss: $3)"
    )
    @_disfavoredOverload
    public init(
        _ assembly: Instrument.Assembly,
        cells: some BinaryInteger,
        count: some BinaryInteger,
        loss: Double
    ) throws(Instrument.Error) {
        try self.init(assembly, cells: Cardinal(UInt(cells)), count: Cardinal(UInt(count)), loss: loss)
    }
}
