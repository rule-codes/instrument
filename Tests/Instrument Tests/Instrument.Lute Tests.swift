import Dependency
import Foundation
import Instrument
import Testing

extension `Instrument Tests` {
    @Suite struct Lute {}
}

extension `Instrument Tests`.Lute {
    static let interval = 1 / 96_000.0

    /// The default lute's body, computed once for every test here.
    static let resonance: Instrument.Resonance = {
        do throws(Instrument.Error) {
            return try Instrument.Lute().resonance()
        } catch {
            fatalError("the default lute's body: \(error)")
        }
    }()

    /// How far, in cents, a string stopped `frets` up sounds from equal temperament when a fingertip plucks it.
    ///
    /// The string alone on the body, pulling at its own course's place: the body heard by no one, since only the
    /// string's shape is read (rule-codes/instrument#1).
    static func cents(string index: Int, frets: Int, on lute: Instrument.Lute = .init()) -> Double {
        let string = lute.strung[index]
        let every = Time.Duration.seconds(interval)
        var one = Acoustics.String.Bridge(
            strings: [lute.string(Cardinal(UInt(index)), every: every)],
            body: resonance.resonator(strung: [string.course], heard: [], every: every)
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
        (0..<Int(0.40 / interval)).forEach { step in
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

    /// Each course's first string, the one that sounds its pitch.
    static let fundamentals: [Int] = {
        let strung = Instrument.Lute().strung
        return strung.indices.filter { index in index == 0 || strung[index].course != strung[index - 1].course }
    }()

    /// rule-codes/acoustics-string#1: a stopped pitch moved a grid step at a time, so a fret could miss by
    /// half a grid step; now it moves with the fingertip. Each course and fret is a case of its own, so that they run
    /// side by side (rule-codes/instrument#1). It runs in an optimized build only: each case simulates 38 400 steps,
    /// which a debug build does not finish in a sweep's 30 minutes on a hosted Mac.
    @Test(.enabled(if: `Instrument Tests`.optimized, "a debug build is too slow for this simulation"), arguments: fundamentals, 0...7)
    func `Every course sounds in tune open, and within two cents at each of its first seven frets`(
        string index: Int,
        frets: Int
    ) {
        let cents = Self.cents(string: index, frets: frets)
        #expect(abs(cents) < (frets == 0 ? 1 : 2), "string \(index), \(frets) frets: \(cents) cents")
    }
}

extension `Instrument Tests`.Lute {
    /// The 60 dB ring time of a partial at `frequency` on a string: by gut's law, on the string's grid, and on the same
    /// string's grid with air drag alone, as the lute had before gut's internal loss.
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

    /// rule-codes/acoustics-string#3: with air drag alone the gut's high partials rang so long the lute
    /// sounded like a sitar. With gut's internal loss (η_E = 0.04, no steady loss) the
    /// highest string's law rings 3.79 s at its pitch, 1.72 s at 2.5 kHz and 0.80 s at 8 kHz, and on the grid every
    /// partial from 2.5 kHz up dies sooner than with air alone. The grid's own match to the law is
    /// rule-codes/acoustics-string#2's.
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
    /// The lute's body computed from its parts, against Firth's (1977) measured lute (Rossing 2010, §3.10.1, p. 41):
    /// the air near his 132 Hz, breathing through the rose; a top mode near each of his 304 and 602 Hz; modes up
    /// to above 5 kHz; and every course on the bridge driving it.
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

    /// Each string pulls at its own course's place: the body has two drives a string, and the lowest and highest
    /// courses' places, at opposite ends of the bridge, move differently.
    @Test func `Every string pulls at its course's place on the bridge`() {
        let lute = Instrument.Lute()
        let whole = lute.sounding(on: Self.resonance, every: Time.Duration.seconds(Self.interval))
        #expect(whole.body.ports == 2 * lute.strung.count)
        #expect(Self.resonance.reach[0].up != Self.resonance.reach[5].up)
        #expect(whole.body.ears == 2)
    }

    /// The lute is its parts, laid in order; a part changed by a modifier is laid changed, and a lute given another
    /// part has it.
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

    /// The tuning comes through swift-dependency: bound at A = 415 Hz, every string is as much heavier as its pitch
    /// must fall, (440 / 415)², to within the stiffness's share.
    @Test func `A tuning bound for the lute lowers every string`() {
        let lute = Instrument.Lute()
        let every = Time.Duration.seconds(Self.interval)
        let concert = lute.string(5, every: every)
        let baroque = Dependency.Scope.with {
            $0[Instrument.Tuning.self] = try! Pitch.Tuning(Pitch(.a, octave: 4), at: Frequency.hertz(415))
        } operation: {
            lute.string(5, every: every)
        }
        let ratio = baroque.density.underlying / concert.density.underlying
        #expect(abs(ratio / ((440.0 / 415) * (440.0 / 415)) - 1) < 0.01, "\(ratio)")
    }
}
