import Foundation
import Instrument
import Signal
import Testing

extension `Instrument Tests` {
    @Suite struct Contrabass {}
}

extension `Instrument Tests`.Contrabass {
    static let interval = 1 / 96_000.0

    @Test func `The open strings sound E, A, D and G, a fourth apart`() {
        let bass = Instrument.Contrabass()
        let wanted = [41.2034, 55.0, 73.4162, 97.9989]
        for (course, pitch) in wanted.enumerated() {
            let string = bass.string(Cardinal(UInt(course)), every: Time.Duration.seconds(Self.interval))
            #expect(abs(1_200 * log2(string.frequency.underlying / pitch)) < 1)
        }
    }

    @Test func `The body has the measured low resonances, a dense row above, and is heard in every direction asked`() {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let modes = Instrument.Contrabass().body(heard: 6, using: &generator)
        #expect(modes.prefix(3).map(\.frequency) == [65, 110, 154])
        #expect(modes.count > 300)
        #expect(modes.allSatisfy { $0.driven.count == 2 && $0.heard.count == 6 })
        let low = modes[0].heard.map(\.moving)
        #expect(low.allSatisfy { $0 == low[0] })
        let high = modes[modes.endIndex - 1].heard.map(\.moving)
        #expect(Set(high).count == 6)
    }

    @Test func `The same seed gives the same body`() {
        var first = `Instrument Tests`.Seeded(state: 11)
        var second = `Instrument Tests`.Seeded(state: 11)
        let bass = Instrument.Contrabass()
        #expect(bass.body(heard: 2, using: &first) == bass.body(heard: 2, using: &second))
    }

    @Test func `A fingertip held at the laid height leaves the string just lying on the board`() {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = bass.sounding(heard: 1, every: Time.Duration.seconds(Self.interval), using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[1]], body: whole.body)
        let place = bass.place(raising: 3, on: 1)
        let laid = bass.laid(at: place, on: 1).underlying
        one.strings[0].fingers = [bass.fingertip(at: place, centre: .init(up: 0.008))]
        let point = Int((place / one.strings[0].spacing).underlying.rounded())
        (0..<Int(0.4 / Self.interval)).forEach { step in
            let along = min(Double(step) * Self.interval / 0.3, 1)
            one.strings[0].fingers[0].centre.up = `Instrument Tests`.metres(0.008 + (laid - 0.008) * along)
            one.advance()
        }
        let board = -Instrument.Contrabass.clearance(at: place).underlying
        #expect(abs(one.strings[0].shape[point].up.underlying - board) < 0.0001)
    }

    /// Every note the bench's `tune` played: each string open and stopped one to twelve semitones up by a fingertip
    /// pressed down in 30 ms, plucked by a fingertip drawn across at 0.3 m/s from 40 to 80 ms, 0.20 m from the
    /// bridge. The pitch is read from the string's across motion at the plucking point, from 140 ms over 0.62 s.
    ///
    /// The stopped pitch moves with the fingertip (rule-codes/acoustics-string#1): within a grid spacing
    /// it rises at 0.92–1.13 times its due on these strings, well under a cent. What is left is not the grid's. The
    /// skin's sideways grip on the string lets the stop's end move a little with the place along the neck, and the
    /// body's resonances near 56 and 154 Hz pull the notes beside them; fitted per string, the worst note is 3.35
    /// cents off. The open strings sound a cent or so sharp, pulled by the body.
    ///
    /// Fifty-two plucks: run optimized only (70 s on four cores).
    @Test(.enabled(if: optimized), arguments: 0..<4, 0...12)
    func `Every string open and stopped up to an octave sounds within three and a half cents`(
        string: Int,
        semitones: Int
    ) throws {
        let wanted = Self.open[string] * pow(2, Double(semitones) / 12)
        let heard = try #require(Self.sounding(string: string, semitones: semitones, near: wanted))
        #expect(abs(1_200 * log2(heard / wanted)) < 3.5)
    }

    /// An open string plucked as `tune` plucks it sends out, from its release to two seconds on, less sound than the
    /// energy the string and body lose meanwhile: the sound at a metre, taken equal all round from the mean square of
    /// the two directions, as 4π p² / ρc. Over four seconds on this body, heard through areas, the four strings send
    /// out 4 to 49 % of it (the G string most); heard through the earlier gains they sent out 120 to 1500 times it.
    ///
    /// Four plucks of two seconds: run optimized only.
    @Test(.enabled(if: optimized), arguments: 0..<4)
    func `A plucked open string sends out less sound than the energy it loses`(string: Int) {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = bass.sounding(heard: 2, every: Time.Duration.seconds(Self.interval), using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[string]], body: whole.body)
        var plucking = bass.fingertip(at: bass.length - 0.20, centre: .init(up: 0.004, across: -0.0085))
        plucking.damping = 10
        one.strings[0].fingers = [plucking]
        let air = 1.204 * 343.2
        var released: Double?
        var sent = 0.0
        (0..<Int(2.1 / Self.interval)).forEach { step in
            let now = Double(step) * Self.interval
            if now > 0.04, now < 0.08 {
                one.strings[0].fingers[0].speed.across = 0.3
                one.strings[0].fingers[0].centre.across += `Instrument Tests`.metres(0.3 * Self.interval)
            } else if now >= 0.08 {
                one.strings[0].fingers[0].speed.across = 0
                one.strings[0].fingers[0].centre.up = 0.05
            }
            one.advance()
            guard now >= 0.1 else { return }
            if released == nil { released = one.energy.underlying }
            let square = one.heard.map { $0 * $0 }.reduce(0, +) / Double(one.heard.count)
            sent += 4 * Double.pi * square / air * Self.interval
        }
        let lost = (released ?? 0) - one.energy.underlying
        #expect(lost > 0)
        #expect(sent < lost, "sent \(sent) J of \(lost) J lost")
    }

    /// The open strings' pitches, low to high, in hertz.
    static let open = [41.2034, 55.0, 73.4162, 97.9989]

    /// The pitch a string sounds, stopped `semitones` up (open at zero) and plucked by a fingertip, read near
    /// `wanted`.
    static func sounding(string: Int, semitones: Int, near wanted: Double) -> Double? {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = bass.sounding(heard: 1, every: Time.Duration.seconds(interval), using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[string]], body: whole.body)
        let place = bass.place(raising: Double(semitones), on: Cardinal(UInt(string)))
        let pressed = Instrument.Contrabass.pressed(at: place).underlying
        var plucking = bass.fingertip(at: bass.length - 0.20, centre: .init(up: 0.004, across: -0.0085))
        plucking.damping = 10
        one.strings[0].fingers =
            semitones == 0 ? [plucking] : [bass.fingertip(at: place, centre: .init(up: 0.008)), plucking]
        let pluck = one.strings[0].fingers.endIndex - 1
        let point = Int((bass.length - 0.20) / one.strings[0].spacing)
        var trace: [Double] = []
        (0..<Int(0.76 / interval)).forEach { step in
            let now = Double(step) * interval
            if semitones > 0 {
                let down = min(now / 0.03, 1)
                one.strings[0].fingers[0].centre.up = `Instrument Tests`.metres(0.008 + (pressed - 0.008) * down)
                one.strings[0].fingers[0].speed.up = Velocity.amount(down < 1 ? (pressed - 0.008) / 0.03 : 0)
            }
            if now > 0.04, now < 0.08 {
                one.strings[0].fingers[pluck].speed.across = 0.3
                one.strings[0].fingers[pluck].centre.across += `Instrument Tests`.metres(0.3 * interval)
            } else if now >= 0.08 {
                one.strings[0].fingers[pluck].speed.across = 0
                one.strings[0].fingers[pluck].centre.up = 0.05
            }
            one.advance()
            if now >= 0.14 { trace.append(one.strings[0].shape[point].across.underlying) }
        }
        let signal: Signal<Double>
        do {
            signal = try Signal(rate: Rate(Integer(96_000)), channels: [trace])
        } catch {
            return nil
        }
        return signal.fundamental(near: wanted, within: 0.03)
    }
}

extension `Instrument Tests`.Contrabass {
    #if DEBUG
        static let optimized = false
    #else
        static let optimized = true
    #endif
}
