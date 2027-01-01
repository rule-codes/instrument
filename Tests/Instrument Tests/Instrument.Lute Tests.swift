import Byte
import File_Cache
import Foundation
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Instrument

extension `Instrument Tests` {
    @Suite struct Lute {}
}

extension `Instrument Tests`.Lute {
    static let interval = 1 / 96_000.0

    static let resonance: Instrument.Resonance = {
        do throws(Instrument.Error) {
            return try Instrument.Lute().resonance(in: nil)
        } catch {
            fatalError("the default lute's body: \(error)")
        }
    }()

    static func cents(string index: Int, frets: Int, on lute: Instrument.Lute = .init()) throws -> Double {
        let string = lute.strung[index]
        let every = Time.Duration.seconds(interval)
        var one = Acoustics.String.Bridge(
            strings: [try lute.string(Cardinal(UInt(index)), every: every)],
            body: try resonance.resonator(strung: [string.course], heard: [], every: every)
        )
        let place = frets > 0 ? lute.place(raising: Double(frets), on: Cardinal(UInt(string.course))) : 0.1
        let pressed = frets > 0 ? Instrument.Lute.pressed(at: place).underlying : 0.05
        let at = lute.length - 0.10
        var plucking = lute.fingertip(at: at, centre: .init(up: 0.003, across: -0.0075))
        plucking.damping = 10
        one.strings[0].fingers = [lute.fingertip(at: place, centre: .init(up: 0.008)), plucking]
        let wanted = string.pitch.frequency().underlying * pow(2, (string.cents + 100 * Double(frets)) / 1_200)
        let sounding = lute.length.underlying * pow(2, -Double(frets) / 12)
        let spacing = one.strings[0].spacing.underlying
        let shape = (0...one.strings[0].count).map { point -> Double in
            let fromBridge = lute.length.underlying - Double(point) * spacing
            return fromBridge < sounding ? sin(Double.pi * fromBridge / sounding) : 0
        }
        var last = 0.0
        var crossings: [Double] = []
        for step in (0..<Int(0.40 / interval)) {
            let now = Double(step) * interval
            let down = min(now / 0.03, 1)
            one.strings[0].fingers[0].centre.up = `Instrument Tests`.metres(0.008 + (pressed - 0.008) * down)
            one.strings[0].fingers[0].speed.up = Velocity.amount(down < 1 ? (pressed - 0.008) / 0.03 : 0)
            if now > 0.04, now < 0.06 {
                one.strings[0].fingers[1].speed.across = 0.1
                one.strings[0].fingers[1].centre.across += `Instrument Tests`.metres(0.1 * interval)
            } else if now >= 0.06 {
                one.strings[0].fingers[1].speed.across = 0
                one.strings[0].fingers[1].centre.up = 0.05
            }
            one.advance()
            let line = one.strings[0].shape
            let first = zip(line, shape).reduce(0) { $0 + $1.0.across.underlying * $1.1 }
            if now > 0.1, last < 0, first >= 0 { crossings.append(now - interval * first / (first - last)) }
            last = first
        }
        let period = ((crossings.last ?? 0) - (crossings.first ?? 0)) / Double(crossings.dropFirst().count) / interval
        return 1_200 * log2(1 / (period * interval) / wanted)
    }

    static let fundamentals: [Int] = {
        let strung = Instrument.Lute().strung
        return strung.indices.filter { index in index == 0 || strung[index].course != strung[index - 1].course }
    }()

    @Test(.enabled(if: `Instrument Tests`.optimized, "a debug build is too slow for this simulation"), arguments: fundamentals, 0...7)
    func `Every course sounds in tune open, and within two cents at each of its first seven frets`(
        string index: Int,
        frets: Int
    ) throws {
        let cents = try Self.cents(string: index, frets: frets)
        #expect(abs(cents) < (frets == 0 ? 1 : 2), "string \(index), \(frets) frets: \(cents) cents")
    }
}

extension `Instrument Tests`.Lute {
    static func ring(_ string: Acoustics.String, at frequency: Double) -> (law: Double, grid: Double, air: Double) {
        let (tension, density, stiffness) = (
            string.tension.underlying, string.density.underlying, string.stiffness.underlying
        )
        let angular = 2 * Double.pi * frequency
        let wavenumber = Wavenumber.amount(
            ((-tension + (tension * tension + 4 * stiffness * density * angular * angular).squareRoot())
                / (2 * stiffness)).squareRoot()
        )
        let diameter = Space.Physical.metres((4 * density / (Double.pi * 1_320)).squareRoot())
        let law = Acoustics.String.Losses.gut(diameter: diameter).decay(
            at: Frequency.hertz(frequency),
            tension: string.tension,
            density: string.density,
            stiffness: string.stiffness
        ).underlying
        let air = Acoustics.String(
            length: string.length,
            tension: string.tension,
            density: string.density,
            stiffness: string.stiffness,
            losses: .init(diameter: diameter, bending: .zero),
            board: nil,
            every: string.interval
        )
        let sixty = 3 * log(10.0)
        return (
            sixty / law, sixty / string.decay(at: wavenumber).underlying, sixty / air.decay(at: wavenumber).underlying
        )
    }

    @Test func `With gut's internal loss the physical lute's high partials die sooner than with air alone`() throws {
        let lute = Instrument.Lute(ringing: .physical)
        let strings = lute.strung
        for (index, pitch) in [(0, 98.0), (strings.endIndex - 1, 392.0)] {
            let string = try lute.string(Cardinal(UInt(index)), every: Time.Duration.seconds(Self.interval))
            for frequency in [pitch, 2_500, 8_000] {
                let ring = Self.ring(string, at: frequency)
                print(
                    "lute string \(index) at \(Int(frequency)) Hz: law \(ring.law) s, grid \(ring.grid) s, air alone \(ring.air) s"
                )
                if frequency > pitch { #expect(ring.grid < ring.air, "\(frequency) Hz: \(ring)") }
            }
        }
        let top = try lute.string(Cardinal(UInt(strings.endIndex - 1)), every: Time.Duration.seconds(Self.interval))
        #expect(abs(Self.ring(top, at: 392).law - 3.79) < 0.01)
        #expect(abs(Self.ring(top, at: 2_500).law - 1.72) < 0.01)
        #expect(abs(Self.ring(top, at: 8_000).law - 0.80) < 0.01)
    }
}

extension `Instrument Tests`.Lute {
    @Test func `The body has the air near Firth's 132 Hz, a top near his, and every course drives it`() {
        let modes = Self.resonance.modes
        let air = modes.min { abs($0.frequency.underlying - 132) < abs($1.frequency.underlying - 132) }!
        #expect(abs(air.frequency.underlying / 132 - 1) < 0.05, "\(air.frequency)")
        #expect(abs(air.openings[0]) > 0.5)
        for measured in [304.0, 602] {
            let near = modes.map(\.frequency.underlying).min { abs($0 - measured) < abs($1 - measured) }!
            #expect(abs(near / measured - 1) < 0.1, "\(measured): \(near)")
        }
        #expect(modes.last!.frequency.underlying > 5_000)
        #expect(Self.resonance.reach.count == 6)
        for course in Self.resonance.reach { #expect(course.up.contains { abs($0) > 1e-3 }) }
    }

    @Test func `Every string pulls at its course's place on the bridge`() throws {
        let lute = Instrument.Lute()
        let whole = try lute.sounding(on: Self.resonance, every: Time.Duration.seconds(Self.interval))
        #expect(whole.body.ports == 2 * lute.strung.count)
        #expect(Self.resonance.reach[0].up != Self.resonance.reach[5].up)
        #expect(whole.body.ears == 2)
    }

    @Test func `A lute lays its bowl, board, bars, rose, bridge and courses, and modifiers change them`() {
        let lute = Instrument.Lute()
        let laid = lute.assembly
        #expect(laid.bowl == .gamut && laid.soundboard == .init() && laid.bars == [.init()])
        #expect(laid.rose == .init() && laid.bridge == .init() && laid.courses == Instrument.Lute.inG)
        let thinner = Instrument.Lute(soundboard: Instrument.Soundboard().thickness(Space.Physical.metres(0.002)))
        #expect(thinner.assembly.soundboard?.thickness == Space.Physical.metres(0.002))
        let walnut = Instrument.Bowl.gamut.ribs(Space.Physical.metres(0.0015), of: .spruce.sitka)
        #expect(Instrument.Lute(bowl: walnut).assembly.bowl?.ribs == Space.Physical.metres(0.0015))
    }

    @Test func `A tuning given to the lute lowers every string`() throws {
        let lute = Instrument.Lute()
        let every = Time.Duration.seconds(Self.interval)
        let concert = try lute.string(5, every: every)
        let tuning = try Pitch.Tuning(Pitch(.a, octave: 4), at: Frequency.hertz(415))
        let baroque = try lute.string(5, every: every, tuned: tuning)
        let ratio = baroque.density.underlying / concert.density.underlying
        #expect(abs(ratio / ((440.0 / 415) * (440.0 / 415)) - 1) < 0.01, "\(ratio)")
    }
}

extension `Instrument Tests`.Lute {
    @Test(.hang)
    func `A body is computed once for the same inputs and again when an input changes`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let lute = Instrument.Lute(cells: 4, count: 40)
        let first = try lute.resonance(in: cache)
        let second = try lute.resonance(in: cache)
        #expect(first.computed)
        #expect(!second.computed)
        #expect(second.modes == first.modes)
        #expect(second.reach.map { $0.up } == first.reach.map { $0.up } && second.reach.map { $0.across } == first.reach.map { $0.across })
        let heard = Instrument.Lute.listener
        let sent = try first.radiated(toward: heard)
        let again = try second.radiated(toward: heard)
        #expect(sent.map { $0.map { $0.real } } == again.map { $0.map { $0.real } })
        #expect(sent.map { $0.map { $0.imaginary } } == again.map { $0.map { $0.imaginary } })
        let changed = try Instrument.Lute(
            soundboard: Instrument.Soundboard().thickness(Space.Physical.metres(0.002)),
            cells: 4,
            count: 40
        )
        .resonance(in: cache)
        #expect(changed.computed)
        #expect(changed.modes != first.modes)
    }

    @Test(.hang)
    func `A body that other code computed is computed again, and one that no edition answers for is not kept`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let lute = Instrument.Lute(cells: 4, count: 8)
        func resonance(_ edition: File.Cache.Edition?) throws -> Instrument.Resonance {
            try Instrument.Resonance(lute.assembly, cells: lute.cells, count: lute.count, loss: lute.loss, air: .room, cache: cache, edition: edition)
        }
        #expect(try resonance(nil).computed)
        #expect(!FileManager.default.fileExists(atPath: path))
        let editions = ["a", "b"].map { File.Cache.Edition(hex: Swift.String(repeating: $0, count: 64)) }
        #expect(editions.allSatisfy { $0 != nil })
        #expect(try resonance(editions[0]).computed)
        #expect(try !resonance(editions[0]).computed)
        #expect(try resonance(editions[1]).computed)
    }
}

extension `Instrument Tests`.Lute {
    @Test func `A lute names its courses, and a stop further up the neck lies nearer the bridge`() {
        let lute = Instrument.Lute()
        #expect(lute.courses.count == 6 && lute.strung.count == 11)
        let second = lute.place(raising: 2, on: 0)
        let octave = lute.place(raising: 12, on: 0)
        #expect(second.underlying > 0 && octave > second && octave.underlying < lute.length.underlying / 2)
        #expect(Instrument.Lute.clearance(at: octave) > Instrument.Lute.clearance(at: second))
        #expect(Instrument.Lute.pressed(at: octave).underlying < Instrument.Lute.pressed(at: second).underlying)
        let tip = lute.fingertip(at: second, centre: .zero)
        #expect(tip.friction == lute.tip.friction)
        #expect(Instrument.Lute.flat(at: second, centre: .zero).width > tip.width)
        #expect(lute.laid(at: second).underlying < tip.radius.underlying)
    }

    @Test func `The default cache of bodies is a folder of this library`() {
        #expect(Instrument.Resonance.cache != nil)
    }
}

extension `Instrument Tests`.Lute {
    static let small = Instrument.Lute(cells: 3, count: 8)

    static func bytes(_ words: [UInt64]) -> [UInt8] {
        words.flatMap { word in (0..<8).map { UInt8(truncatingIfNeeded: word >> (8 * $0)) } }
    }

    static func sizes(_ path: String) throws -> [Int] {
        try FileManager.default.contentsOfDirectory(atPath: path).map {
            try Data(contentsOf: URL(fileURLWithPath: path).appendingPathComponent($0)).count
        }
    }

    static func rewrite(_ path: String, holding count: Int, as words: [UInt64]) throws -> Int {
        var rewritten = 0
        for name in try FileManager.default.contentsOfDirectory(atPath: path) {
            let file = URL(fileURLWithPath: path).appendingPathComponent(name)
            let entry = [UInt8](try Data(contentsOf: file))
            guard entry.count == count else { continue }
            let payload = bytes(words)
            var (low, high) = (1, 0)
            for byte in payload {
                low = (low + Int(byte)) % 65_521
                high = (high + low) % 65_521
            }
            let head = Array(entry[0..<48]) + bytes([UInt64(payload.count), UInt64(high << 16 | low)])
            try Data(head + payload).write(to: file)
            rewritten += 1
        }
        return rewritten
    }

    @Test(
        .hang,
        arguments: [
            [2, Double.nan.bitPattern, Double.nan.bitPattern],
            [2, (-1.0).bitPattern, 0.0.bitPattern],
            [2, 1e300.bitPattern, 6.0.bitPattern],
            [2, 0.0.bitPattern, 0.0.bitPattern],
            [2, 8.0.bitPattern, (-1.0).bitPattern],
            [7],
            [],
        ] as [[UInt64]]
    )
    func `A kept body that does not hold what was asked is computed again`(words: [UInt64]) throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let first = try Self.small.resonance(in: cache)
        let size = try #require(try Self.sizes(path).first)
        #expect(try Self.rewrite(path, holding: size, as: words) == 1)
        let again = try Self.small.resonance(in: cache)
        #expect(again.computed)
        #expect(again.modes == first.modes)
    }

    static func words(_ path: String) throws -> [UInt64] {
        let name = try #require(try FileManager.default.contentsOfDirectory(atPath: path).first)
        let payload = [UInt8](try Data(contentsOf: URL(fileURLWithPath: path).appendingPathComponent(name)))[64...]
        return stride(from: payload.startIndex, to: payload.endIndex, by: 8).map { start in
            payload[start..<(start + 8)].reversed().reduce(0) { $0 << 8 | UInt64($1) }
        }
    }

    @Test(.hang)
    func `A kept body cut short, or with a word too many, is computed again`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let first = try Self.small.resonance(in: cache)
        let whole = try Self.words(path)
        let reach = first.reach.count * 2 * (1 + first.modes.count)
        var narrow = [UInt64](whole.dropLast())
        narrow[whole.endIndex - (1 + first.modes.count)] -= 1
        for words in [
            [UInt64](whole.prefix(3)), [UInt64](whole.dropLast(reach + 1)), [UInt64](whole.dropLast(reach)),
            [UInt64](whole.dropLast()), whole + [0], narrow,
        ] {
            #expect(try Self.rewrite(path, holding: 64 + 8 * whole.count, as: words) == 1)
            #expect(try Self.small.resonance(in: cache).computed)
            #expect(try Self.words(path) == whole)
        }
        let kept = try Self.small.resonance(in: cache)
        #expect(!kept.computed && kept.modes == first.modes)
    }

    @Test(.hang)
    func `Kept sound that does not hold a number for every mode and direction is computed again`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let first = try Self.small.resonance(in: cache)
        let modes = try #require(try Self.sizes(path).first)
        let sent = try first.radiated(toward: Instrument.Lute.listener)
        let numbers = UInt64(4 * first.modes.count)
        for count in [0, 1, numbers - 1, numbers + 1] {
            let held = try #require(try Self.sizes(path).first { $0 != modes })
            let words = [count] + (0..<count).map { _ in 1.0.bitPattern }
            #expect(try Self.rewrite(path, holding: held, as: words) == 1)
            let kept = try Self.small.resonance(in: cache)
            #expect(!kept.computed)
            let again = try kept.radiated(toward: Instrument.Lute.listener)
            #expect(again.map { $0.map(\.real) } == sent.map { $0.map(\.real) })
        }
    }

    @Test(arguments: [6, -1, Int.max])
    func `A string on a course the lute does not have is refused`(course: Int) throws {
        let every = Time.Duration.seconds(Self.interval)
        #expect(throws: Instrument.Error.course(course)) {
            try Self.resonance.resonator(strung: [0, course], heard: [], every: every)
        }
        #expect(try Self.resonance.resonator(strung: [5], heard: [], every: every).ports == 2)
    }

    @Test func `Strings are counted from the lowest course, the last stands for any past it, and a bare lute has none`() throws {
        let every = Time.Duration.seconds(Self.interval)
        let lute = Instrument.Lute()
        for (index, one) in lute.strung.enumerated() {
            let wanted = one.pitch.frequency().underlying * pow(2, one.cents / 1_200)
            let frequency = try lute.string(Cardinal(UInt(index)), every: every).frequency.underlying
            #expect(abs(1_200 * log2(frequency / wanted)) < 1, "string \(index): \(frequency) Hz against \(wanted)")
        }
        let last = try lute.string(10, every: every)
        #expect(try lute.string(11, every: every).density == last.density)
        #expect(try lute.string(.max, every: every).density == last.density)
        let silent = Instrument.Course(Pitch(.g, octave: 2), strings: [])
        for courses in [[], [silent]] {
            let bare = Instrument.Lute(strings: Instrument.Courses(courses, tension: 29))
            #expect(throws: Instrument.Error.missing) { try bare.string(0, every: every) }
        }
        let gapped = Instrument.Lute(
            strings: Instrument.Courses([silent, Instrument.Course(Pitch(.a, octave: 3))], tension: 29)
        )
        #expect(abs(try gapped.string(0, every: every).frequency.underlying - 220) < 0.1)
    }

    @Test func `A string's octave and a body's fineness are kept as given, however large`() {
        #expect(Instrument.Course.String(above: UInt64.max).above == Integer(UInt64.max))
        #expect(Instrument.Lute(cells: .max, count: .max).cells == .max)
        #expect(Instrument.Lute(cells: .max, count: .max).count == .max)
    }

    @Test func `More modes than a body can have are refused`() {
        #expect(throws: Instrument.Error.shell(.count)) { try Instrument.Lute(cells: 3, count: .max).resonance(in: nil) }
    }

    @Test func `A part that lays itself has an empty body, which lays nothing`() {
        let lute = Instrument.Lute()
        let bodies = [
            lute.bowl.body, lute.soundboard.body, lute.bars.body, lute.rose.body, lute.bridge.body, lute.strings.body,
            Instrument.Empty().body,
        ]
        for body in bodies { #expect(body.assembly == Instrument.Assembly()) }
        #expect(lute.body.body.assembly == Instrument.Assembly())
    }
}

extension `Instrument Tests`.Lute {
    static func refusal(of make: () throws(Instrument.Error) -> Instrument.Resonance) -> Instrument.Error? {
        do throws(Instrument.Error) {
            _ = try make()
            return nil
        } catch {
            return error
        }
    }

    @Test func `A body that cannot be made says which part refuses it`() {
        let nothing = Self.refusal { () throws(Instrument.Error) in
            try Instrument.Resonance(Instrument.Assembly(), cells: 3, count: 8, loss: 0.03, cache: nil)
        }
        #expect(nothing == .missing)
        let open = Instrument.Lute(bowl: Instrument.Bowl(outline: [], centre: Point(x: 0, y: 0), depth: 0.1), cells: 3, count: 8)
        #expect(Self.refusal { () throws(Instrument.Error) in try open.resonance(in: nil) } == .mesh(.openOutline))
        let closed = Instrument.Lute(rose: Instrument.Rose(radius: 0), cells: 3, count: 8)
        guard case .cavity = Self.refusal(of: { () throws(Instrument.Error) in try closed.resonance(in: nil) }) else {
            Issue.record("a rose without an opening was taken")
            return
        }
    }

    @Test(.hang)
    func `A body that cannot be kept is still made and heard`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        try Data().write(to: URL(fileURLWithPath: path))
        let cache = File.Cache(try File.Directory(validating: path + "/bodies"))
        let made = try Self.small.resonance(in: cache)
        #expect(made.computed)
        #expect(try Self.small.resonance(in: cache).computed)
        #expect(try made.radiated(toward: Instrument.Lute.listener).count == 2)
    }

    @Test func `A single course pulls at the middle of the bridge, and one beside the bowl drives nothing`() throws {
        func reach(_ courses: Int, spread: Double) throws -> [(up: [Double], across: [Double])] {
            let one = Instrument.Course(Pitch(.g, octave: 3))
            let lute = Instrument.Lute(
                bridge: Instrument.Bridge(spread: Space.Physical.metres(spread)),
                strings: Instrument.Courses([Instrument.Course](repeating: one, count: courses), tension: 29),
                cells: 3,
                count: 8
            )
            return try lute.resonance(in: nil).reach
        }
        let single = try reach(1, spread: 0.072)
        let three = try reach(3, spread: 0.072)
        #expect(single.count == 1 && three.count == 3)
        #expect(single[0].up == three[1].up && single[0].up != three[0].up)
        let wide = try reach(3, spread: 2)
        #expect(wide[0].up == [Double](repeating: 0, count: 8) && wide[2].up == wide[0].up)
        #expect(wide[1].up == single[0].up)
    }

    @Test func `A reader gives whole words alone, and a list only when all of it is there`() {
        let bytes = Self.bytes([2, 0, 0]).map { Byte(bitPattern: $0) }
        var short = Instrument.Resonance.Reader(bytes: [Byte](bytes.prefix(7)))
        #expect(short.number() == nil && short.doubles() == nil && short.offset == 0)
        var cut = Instrument.Resonance.Reader(bytes: [Byte](bytes.dropLast()))
        #expect(cut.doubles() == nil)
        var whole = Instrument.Resonance.Reader(bytes: bytes)
        #expect(whole.doubles() == [0, 0] && whole.offset == 24)
        #expect(whole.number() == nil)
    }
}

extension `Instrument Tests`.Lute {
    @Test func `A share of the body is counted from its tail to its neck`() {
        let bowl = Instrument.Bowl.gamut
        #expect(bowl.along(0) == -0.18 && abs(bowl.along(1) - 0.252) < 1e-15 && abs(bowl.along(0.5) - 0.036) < 1e-15)
    }

    @Test func `The top is the flat side of the body, open at the rose`() throws {
        let rose = Instrument.Rose()
        let hull = try Instrument.Resonance.hull(.gamut, rose: rose, cells: 4)
        #expect(!hull.top.isEmpty && hull.top.count < hull.surface.faces.count)
        for face in hull.top {
            #expect(face.vertices.count == 4 && face.corners.allSatisfy { $0.z == 0 })
            let x = face.corners.map(\.x).reduce(0, +) / 4 - Instrument.Bowl.gamut.along(rose.at)
            let y = face.corners.map(\.y).reduce(0, +) / 4
            #expect(x * x + y * y >= rose.radius.underlying * rose.radius.underlying)
        }
    }

    @Test func `A place on a face's edge belongs to it, rounding included`() {
        let edge = 1 + 1e-9
        #expect(Instrument.Resonance.holds(edge, -edge) && Instrument.Resonance.holds(0, 0))
        #expect(!Instrument.Resonance.holds(edge.nextUp, 0) && !Instrument.Resonance.holds(0, -edge.nextUp))
    }

    @Test func `The bars under the top change how the body sounds`() throws {
        let bare = Instrument.Lute(bars: Instrument.Bars(at: []), cells: 3, count: 8)
        #expect(try bare.resonance(in: nil).modes != Self.small.resonance(in: nil).modes)
    }

    @Test(.hang)
    func `The sound sent to each set of directions is kept apart`() throws {
        let path = NSTemporaryDirectory() + "instrument-resonance-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: path) }
        let cache = File.Cache(try File.Directory(validating: path))
        let resonance = try Self.small.resonance(in: cache)
        let (front, side) = (Vector<3, Double>(x: 0, y: 0, z: 1), Vector<3, Double>(x: 1, y: 0, z: 0))
        let first = try resonance.radiated(toward: [front])
        let second = try resonance.radiated(toward: [side])
        #expect(try Self.sizes(path).count { $0 == 64 + 8 * (1 + 2 * resonance.modes.count) } == 2)
        #expect(first[0].map(\.imaginary) != second[0].map(\.imaginary))
        #expect(try resonance.radiated(toward: [front])[0].map(\.imaginary) == first[0].map(\.imaginary))
    }

    @Test func `A lute sounds every string it has, in order`() throws {
        let every = Time.Duration.seconds(Self.interval)
        let lute = Self.small
        let whole = try lute.sounding(on: try lute.resonance(in: nil), every: every)
        #expect(whole.strings.count == 11)
        for (index, string) in whole.strings.enumerated() {
            #expect(try lute.string(Cardinal(UInt(index)), every: every).density == string.density)
        }
    }
}
