import Dependency
import File_Cache
import Foundation
import Instrument
import Testing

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
            strings: [lute.string(Cardinal(UInt(index)), every: every)],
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

    @Test func `With gut's internal loss the physical lute's high partials die sooner than with air alone`() {
        let lute = Instrument.Lute(ringing: .physical)
        let strings = lute.strung
        for (index, pitch) in [(0, 98.0), (strings.endIndex - 1, 392.0)] {
            let string = lute.string(Cardinal(UInt(index)), every: Time.Duration.seconds(Self.interval))
            for frequency in [pitch, 2_500, 8_000] {
                let ring = Self.ring(string, at: frequency)
                print(
                    "lute string \(index) at \(Int(frequency)) Hz: law \(ring.law) s, grid \(ring.grid) s, air alone \(ring.air) s"
                )
                if frequency > pitch { #expect(ring.grid < ring.air, "\(frequency) Hz: \(ring)") }
            }
        }
        let top = lute.string(Cardinal(UInt(strings.endIndex - 1)), every: Time.Duration.seconds(Self.interval))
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

    @Test func `A tuning bound for the lute lowers every string`() throws {
        let lute = Instrument.Lute()
        let every = Time.Duration.seconds(Self.interval)
        let concert = lute.string(5, every: every)
        let tuning = try Pitch.Tuning(Pitch(.a, octave: 4), at: Frequency.hertz(415))
        let baroque = Dependency.Scope.with {
            $0[Instrument.Tuning.self] = tuning
        } operation: {
            lute.string(5, every: every)
        }
        let ratio = baroque.density.underlying / concert.density.underlying
        #expect(abs(ratio / ((440.0 / 415) * (440.0 / 415)) - 1) < 0.01, "\(ratio)")
    }
}

extension `Instrument Tests`.Lute {
    @Test(.timeLimit(.minutes(5)))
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
