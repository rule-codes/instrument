import Foundation
import Signal
import Testing

@testable import Instrument

extension `Instrument Tests` {
    @Suite struct Contrabass {}
}

extension `Instrument Tests`.Contrabass {
    static let interval = 1 / 96_000.0

    @Test func `The open strings sound E, A, D and G, a fourth apart`() throws {
        let bass = Instrument.Contrabass()
        let wanted = [41.2034, 55.0, 73.4162, 97.9989]
        for (course, pitch) in wanted.enumerated() {
            let string = try bass.string(Cardinal(UInt(course)), every: Time.Duration.seconds(Self.interval))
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

    @Test func `The bass names four open strings, and stopping and pressing follow the board`() {
        #expect(Instrument.Contrabass.strings == 4)
        #expect(Instrument.Contrabass.open.count == 4)
        let bass = Instrument.Contrabass()
        let low = bass.place(raising: 2, on: 0)
        let high = bass.place(raising: 12, on: 0)
        #expect(low.underlying > 0 && high > low)
        #expect(Instrument.Contrabass.pressed(at: high).underlying < Instrument.Contrabass.pressed(at: low).underlying)
        #expect(Instrument.Contrabass.flat(at: low, centre: .zero).width > bass.fingertip(at: low, centre: .zero).width)
    }

    @Test func `The same seed gives the same body`() {
        var first = `Instrument Tests`.Seeded(state: 11)
        var second = `Instrument Tests`.Seeded(state: 11)
        let bass = Instrument.Contrabass()
        #expect(bass.body(heard: 2, using: &first) == bass.body(heard: 2, using: &second))
    }

    @Test func `A fingertip held at the laid height leaves the string just lying on the board`() throws {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = try bass.sounding(heard: 1, every: Time.Duration.seconds(Self.interval), using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[1]], body: whole.body)
        let place = bass.place(raising: 3, on: 1)
        let laid = bass.laid(at: place, on: 1).underlying
        one.strings[0].fingers = [bass.fingertip(at: place, centre: .init(up: 0.008))]
        let point = Int((place / one.strings[0].spacing).underlying.rounded())
        for step in (0..<Int(0.4 / Self.interval)) {
            let along = min(Double(step) * Self.interval / 0.3, 1)
            one.strings[0].fingers[0].centre.up = `Instrument Tests`.metres(0.008 + (laid - 0.008) * along)
            one.advance()
        }
        let board = -Instrument.Contrabass.clearance(at: place).underlying
        #expect(abs(one.strings[0].shape[point].up.underlying - board) < 0.0001)
    }

    @Test(.enabled(if: optimized), arguments: 0..<4, 0...12)
    func `Every string open and stopped up to an octave sounds within three and a half cents`(
        string: Int,
        semitones: Int
    ) throws {
        let wanted = Self.open[string] * pow(2, Double(semitones) / 12)
        let heard = try #require(try Self.sounding(string: string, semitones: semitones, near: wanted))
        #expect(abs(1_200 * log2(heard / wanted)) < 3.5)
    }

    @Test(.enabled(if: optimized), arguments: 0..<4)
    func `A plucked open string sends out less sound than the energy it loses`(string: Int) throws {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = try bass.sounding(heard: 2, every: Time.Duration.seconds(Self.interval), using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[string]], body: whole.body)
        var plucking = bass.fingertip(at: bass.length - 0.20, centre: .init(up: 0.004, across: -0.0085))
        plucking.damping = 10
        one.strings[0].fingers = [plucking]
        let air = 1.204 * 343.2
        var released: Double?
        var sent = 0.0
        for step in (0..<Int(2.1 / Self.interval)) {
            let now = Double(step) * Self.interval
            if now > 0.04, now < 0.08 {
                one.strings[0].fingers[0].speed.across = 0.3
                one.strings[0].fingers[0].centre.across += `Instrument Tests`.metres(0.3 * Self.interval)
            } else if now >= 0.08 {
                one.strings[0].fingers[0].speed.across = 0
                one.strings[0].fingers[0].centre.up = 0.05
            }
            one.advance()
            guard now >= 0.1 else { continue }
            if released == nil { released = one.energy.underlying }
            let square = one.heard.map { $0 * $0 }.reduce(0, +) / Double(one.heard.count)
            sent += 4 * Double.pi * square / air * Self.interval
        }
        let lost = (released ?? 0) - one.energy.underlying
        #expect(lost > 0)
        #expect(sent < lost, "sent \(sent) J of \(lost) J lost")
    }

    @Test func `A ring whose high partial outlasts its low one is refused`() {
        var bass = Instrument.Contrabass()
        let ring = Instrument.Ring(low: Time.Duration.seconds(1), high: Time.Duration.seconds(5), top: Frequency.hertz(2_500))
        bass.ringing = .fitted(ring)
        #expect(throws: Instrument.Error.ringing(ring)) {
            try bass.string(0, every: Time.Duration.seconds(Self.interval))
        }
    }

    static let open = [41.2034, 55.0, 73.4162, 97.9989]

    static func sounding(string: Int, semitones: Int, near wanted: Double) throws -> Double? {
        let bass = Instrument.Contrabass()
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = try bass.sounding(heard: 1, every: Time.Duration.seconds(interval), using: &generator)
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
        for step in (0..<Int(0.76 / interval)) {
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

extension `Instrument Tests`.Contrabass {
    @Test func `A string past the last is the last`() throws {
        let bass = Instrument.Contrabass()
        let every = Time.Duration.seconds(Self.interval)
        for past in [4, .max] as [Cardinal] {
            #expect(bass.laid(at: 0.3, on: past) == bass.laid(at: 0.3, on: 3))
            #expect(bass.laid(at: 0.3, on: past) != bass.laid(at: 0.3, on: 0))
            #expect(bass.place(raising: 2, on: past) == bass.place(raising: 2, on: 3))
            #expect(try bass.string(past, every: every).density == bass.string(3, every: every).density)
        }
    }
}

extension `Instrument Tests`.Contrabass {
    @Test func `With physical losses a string keeps its pitch and its high partials die sooner than its low`() throws {
        let bass = Instrument.Contrabass(ringing: .physical)
        let every = Time.Duration.seconds(Self.interval)
        for (course, pitch) in Self.open.enumerated() {
            let string = try bass.string(Cardinal(UInt(course)), every: every)
            #expect(abs(1_200 * log2(string.frequency.underlying / pitch)) < 1)
            let fundamental = Double.pi / bass.length.underlying
            let low = string.decay(at: Wavenumber.amount(fundamental))
            let high = string.decay(at: Wavenumber.amount(20 * fundamental))
            #expect(low.underlying > 0 && high > low)
        }
    }
}

extension `Instrument Tests`.Contrabass {
    @Test(arguments: [
        Instrument.Ring(low: 1, high: 5, top: 2_500),
        Instrument.Ring(low: 24, high: -1, top: 2_500),
        Instrument.Ring(low: Time.Duration.seconds(.nan), high: 1, top: 2_500),
        Instrument.Ring(low: 24, high: 0.8, top: 20),
    ])
    func `A ring that no loss gives is refused`(ring: Instrument.Ring) throws {
        let every = Time.Duration.seconds(Self.interval)
        var bass = Instrument.Contrabass()
        bass.ringing = .fitted(ring)
        var generator = `Instrument Tests`.Seeded(state: 7)
        for refusal in [
            #expect(throws: Instrument.Error.self) { try bass.string(0, every: every) },
            #expect(throws: Instrument.Error.self) { try bass.sounding(heard: 1, every: every, using: &generator) },
            #expect(throws: Instrument.Error.self) { try Instrument.Lute(ringing: .fitted(ring)).string(0, every: every) },
        ] {
            guard case .ringing = refusal else {
                Issue.record("\(String(describing: refusal))")
                continue
            }
        }
    }

    @Test func `A ring that dies as fast high as low is taken`() throws {
        let level = Instrument.Contrabass(ringing: .fitted(Instrument.Ring(low: 4, high: 4, top: 2_500)))
        #expect(try level.string(0, every: Time.Duration.seconds(Self.interval)).tension == 310)
    }
}

extension `Instrument Tests`.Contrabass {
    @Test func `The body is as loud at each pitch as it was measured, and between two as the line that joins them`() {
        func gain(_ frequency: Double) -> Double { 20 * log10(Instrument.Contrabass.coloured(frequency)) }
        #expect(abs(gain(30) - 10) < 1e-9 && abs(gain(65) - 10) < 1e-9)
        for (frequency, measured) in Instrument.Contrabass.colour { #expect(abs(gain(frequency) - measured) < 1e-9) }
        #expect(abs(gain((103.0 * 130).squareRoot()) - 11) < 1e-9)
        #expect(abs(gain(9_000) - 16) < 1e-9)
    }

    @Test func `The top sends out all of its sound from 650 Hz to 1300 and falls off above`() {
        #expect(abs(Instrument.Contrabass.share(at: 400) - 0.16 / 0.3) < 1e-12)
        #expect(abs(Instrument.Contrabass.share(at: 650) - 1) < 1e-12 && abs(Instrument.Contrabass.share(at: 1_299) - 1) < 1e-12)
        #expect(abs(Instrument.Contrabass.share(at: 2_600) - pow(2, -2.5)) < 1e-12)
    }

    @Test func `Between its lowest modes and 400 Hz the body has one falling mode every 24 Hz`() {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let modes = Instrument.Contrabass().body(heard: 2, using: &generator)
        let row = modes.dropFirst(3).prefix { $0.heard[0].moving == 0 }
        #expect(row.count == 10)
        for (step, mode) in row.enumerated() {
            #expect(abs(mode.frequency.underlying / (178 + 24 * Double(step)) - 1) < 0.15)
            #expect(mode.heard[0].turning != 0)
        }
        #expect(modes.dropFirst(13).first?.frequency == 418)
    }

    @Test func `A bass sounds its four strings through its body`() throws {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let every = Time.Duration.seconds(Self.interval)
        let whole = try Instrument.Contrabass().sounding(heard: 2, every: every, using: &generator)
        #expect(whole.strings.count == 4 && whole.body.ears == 2)
    }
}
