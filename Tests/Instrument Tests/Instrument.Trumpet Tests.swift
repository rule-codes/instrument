import Foundation
import Instrument
import Numeric
import Random
import Testing

@testable import Instrument_Trumpet

extension `Instrument Tests` {
    @Suite struct Trumpet {}
}

extension `Instrument Tests`.Trumpet {
    static let rate = 96_000.0
    static let trumpet = Instrument.Trumpet()

    static func note(_ pitch: Pitch, strength: Double, held: Double = 0.5, lasting: Double = 0.6) throws -> [Double] {
        let frequency = pitch.frequency()
        let tube = try trumpet.tube(sounding: frequency, every: Time.Duration.seconds(1 / rate))
        var sounding = trumpet.sounding(on: tube, at: frequency, strength: strength)
        let breath = trumpet.breath(for: frequency, strength: strength)
        var generator = Random.Splitmix64(seed: 7)
        return (0..<Int(lasting * rate)).map { step in
            let time = Double(step) / rate
            let blown = min(time / Instrument.Trumpet.tongue.underlying, 1) * min(max((held + 0.03 - time) / 0.03, 0), 1)
            sounding.advance(blown: breath * blown, using: &generator)
            return sounding.heard.underlying
        }
    }

    static func level(_ sound: [Double], _ from: Double, _ to: Double) -> Double {
        let slice = sound[Int(from * rate)..<Int(to * rate)]
        return 10 * log10(slice.reduce(0) { $0 + $1 * $1 } / Double(slice.count) + 1e-30)
    }

    static func harmonics(_ sound: [Double], of frequency: Double, _ from: Double, _ to: Double) -> [Double] {
        let slice = sound[Int(from * rate)..<Int(to * rate)]
        return (1...16).map { harmonic in
            var real = 0.0
            var imaginary = 0.0
            for (index, sample) in slice.enumerated() {
                let window = 1 - cos(2 * .pi * Double(index) / Double(slice.count))
                let turn = 2 * .pi * frequency * Double(harmonic) * Double(index) / rate
                real += sample * window * cos(turn)
                imaginary += sample * window * sin(turn)
            }
            return 2 * (real * real + imaginary * imaginary).squareRoot() / Double(slice.count)
        }
    }

    static func centroid(_ harmonics: [Double]) -> Double {
        harmonics.enumerated().reduce(0) { $0 + Double($1.offset + 1) * $1.element } / harmonics.reduce(0, +)
    }

    static let range = Instrument.Trumpet.range
    static let semitones = Array(range.lowerBound.semitones.clamped(Int.self)...range.upperBound.semitones.clamped(Int.self))
    static let notes = optimized ? semitones : [semitones[0], 43, 48, 55, 60, 72]
    static let optimized = `Instrument Tests`.optimized
}

extension `Instrument Tests`.Trumpet {
    @Test(arguments: notes)
    func `Every note starts at once, holds its pitch and is sung to its end, soft and loud`(semitones: Int) throws {
        let pitch = Pitch(semitones: Integer(semitones))
        for strength in [0.1, 0.5, 0.95] {
            let sound = try Self.note(pitch, strength: strength)
            let held = Self.level(sound, 0.3, 0.5)
            #expect(held > -40, "\(pitch) at \(strength): \(held) dB")
            #expect(Self.level(sound, 0.06, 0.09) > held - 6, "\(pitch) at \(strength) speaks late")
            #expect(Self.level(sound, 0.45, 0.5) > held - 1.5, "\(pitch) at \(strength) dies")
            let cents = try #require(`Instrument Tests`.cents(of: Array(sound[Int(0.2 * Self.rate)..<Int(0.5 * Self.rate)]), near: pitch.frequency().underlying))
            #expect(cents.magnitude < 10, "\(pitch) at \(strength): \(cents) cents")
        }
    }

    @Test(arguments: notes)
    func `A short note is in tune before it ends`(semitones: Int) throws {
        let pitch = Pitch(semitones: Integer(semitones))
        for strength in [0.1, 0.5, 0.95] {
            let sound = try Self.note(pitch, strength: strength, held: 0.15, lasting: 0.15)
            let slice = Array(sound[Int(0.06 * Self.rate)..<Int(0.15 * Self.rate)])
            let cents = `Instrument Tests`.cents(of: slice, near: pitch.frequency().underlying) ?? .infinity
            #expect(cents.magnitude < 25, "\(pitch) at \(strength): \(cents) cents")
        }
    }

    @Test(arguments: [48, 55, 60])
    func `A louder note is brighter as well as louder`(semitones: Int) throws {
        let pitch = Pitch(semitones: Integer(semitones))
        let strengths = [0.1, 0.5, 0.9]
        let sounds = try strengths.map { try Self.note(pitch, strength: $0) }
        let levels = sounds.map { Self.level($0, 0.3, 0.5) }
        let brightness = sounds.map { Self.centroid(Self.harmonics($0, of: pitch.frequency().underlying, 0.3, 0.5)) }
        #expect(levels[1] > levels[0] + 4 && levels[2] > levels[1] + 4, "\(levels)")
        #expect(brightness[1] > brightness[0] && brightness[2] > brightness[1] * 1.15, "\(brightness)")
    }

    @Test(arguments: [(48, 0.0267, 660.0), (48, 0.8435, 1501.0), (55, 0.2119, 719.0), (55, 0.8746, 1799.0), (60, 0.885, 1959.0)])
    func `A note is as bright as the recorded trumpet's`(semitones: Int, strength: Double, recorded: Double) throws {
        let pitch = Pitch(semitones: Integer(semitones))
        let hertz = pitch.frequency().underlying
        let brightness = try Self.centroid(Self.harmonics(Self.note(pitch, strength: strength), of: hertz, 0.3, 0.5)) * hertz
        #expect((brightness / recorded - 1).magnitude < 0.15, "\(brightness) Hz against \(recorded)")
    }

    @Test
    func `The seven ways to press the valves reach every semitone of the range, each on its own partial`() {
        let all = Self.semitones.map { Instrument.Trumpet.Fingering(for: Pitch(semitones: Integer($0))) }
        #expect(Set(all).count == all.count)
        #expect(all.allSatisfy { $0.lowered <= Cardinal(6) })
        #expect(Instrument.Trumpet.Fingering(for: Pitch(.c, octave: 5)).lowered == .zero)
        #expect(Instrument.Trumpet.Fingering(for: Pitch(.f.sharp, octave: 3)).lowered == Cardinal(6))
    }

    @Test
    func `A pitch out of reach is played in the nearest octave that is`() {
        #expect(Instrument.Trumpet.reached(Pitch(.g, octave: 2)) == Pitch(.g, octave: 3))
        #expect(Instrument.Trumpet.reached(Pitch(.d, octave: 6)) == Pitch(.d, octave: 5))
        #expect(Instrument.Trumpet.reached(Pitch(.g, octave: 4)) == Pitch(.g, octave: 4))
    }

    @Test
    func `No breath makes no sound, and a breath that stops leaves none ringing`() throws {
        let sound = try Self.note(Pitch(.g, octave: 4), strength: 0.5, held: 0.3, lasting: 0.6)
        #expect(Self.level(sound, 0.5, 0.6) < Self.level(sound, 0.2, 0.3) - 40)
        #expect(try Self.note(Pitch(.g, octave: 4), strength: 0.5, held: -1, lasting: 0.05).allSatisfy { $0 == 0 })
    }
}

extension `Instrument Tests`.Trumpet {
    @Test(arguments: [0, -440, .infinity, .nan] as [Double])
    func `A tube for a frequency that no note has is refused`(hertz: Double) {
        #expect(throws: Instrument.Error.tube) {
            try Self.trumpet.tube(sounding: Frequency.hertz(hertz), every: Time.Duration.seconds(1 / Self.rate))
        }
    }

    @Test(arguments: [0, -1e-5, 1e-300, .infinity, .nan] as [Double])
    func `A tube stepped at an interval that no sound has is refused`(seconds: Double) {
        #expect(throws: Instrument.Error.tube) {
            try Self.trumpet.tube(sounding: 440, every: Time.Duration.seconds(seconds))
        }
    }
}

extension `Instrument Tests`.Trumpet {
    @Test func `A pitch above the range is played on the highest partial with every valve up`() {
        let high = Instrument.Trumpet.Fingering(for: Pitch(.d, octave: 6))
        #expect(high == Instrument.Trumpet.Fingering(for: Pitch(.c, octave: 6)))
        #expect(high.partial == 8 && high.lowered == .zero)
    }

    @Test(arguments: [5_000, 8_000] as [Double])
    func `A frequency the tube has no resonance near is given a tube as short as the horn allows`(hertz: Double) throws {
        let tube = try Self.trumpet.tube(sounding: Frequency.hertz(hertz), every: Time.Duration.seconds(1 / Self.rate))
        #expect(tube.resonance(near: Frequency.hertz(hertz)) == nil)
        #expect(tube.length > 0.8 && tube.length < 1)
    }
}

extension `Instrument Tests`.Trumpet {
    static func ear(at time: Double, after last: Double?) -> Instrument.Trumpet.Sounding {
        let tube = Acoustics.Tube([1e-4, 1e-4], stepped: 1_000, losing: 200)
        var sounding = trumpet.sounding(on: tube, at: 440, strength: 0.5)
        sounding.time = time
        sounding.risen = last
        return sounding
    }

    @Test func `A player hears no wave in the first six thousandths of a second`() {
        var early = Self.ear(at: 0.006, after: nil)
        early.hear(rising: -1, to: 1, wanted: 440)
        #expect(early.risen == nil)
        var heard = Self.ear(at: 0.006.nextUp, after: nil)
        heard.hear(rising: -1, to: 0, wanted: 440)
        #expect(heard.risen == 0.006.nextUp)
    }

    @Test func `A player corrects the pitch only after fifteen thousandths of a second`() {
        var early = Self.ear(at: 0.015, after: 0.013)
        let buzz = early.buzz
        early.hear(rising: -1, to: 0, wanted: 440)
        #expect(early.buzz == buzz && early.risen == 0.015)
        var later = Self.ear(at: 0.015.nextUp, after: 0.013)
        later.hear(rising: -1, to: 0, wanted: 440)
        #expect(later.buzz < buzz)
    }

    @Test(arguments: [(0.999, false), (1.001, true)])
    func `A player takes a wave a third of an octave off for another note`(share: Double, corrected: Bool) {
        for limit in [pow(2, -1.0 / 3) * share, pow(2, 1.0 / 3) / share] {
            var sounding = Self.ear(at: 1, after: 0)
            let buzz = sounding.buzz
            sounding.hear(rising: -1, to: 0, wanted: limit)
            #expect((sounding.buzz != buzz) == corrected, "\(limit)")
        }
    }

    @Test(arguments: [48, 60, 67])
    func `A tube is cut until its resonance is the one the note needs`(semitones: Int) throws {
        let frequency = Pitch(semitones: Integer(semitones)).frequency()
        let flat = try Instrument.Trumpet.Fingering.played(frequency).flat
        let wanted = frequency.underlying * pow(2, -flat / 1_200)
        let tube = try Self.trumpet.tube(sounding: frequency, every: Time.Duration.seconds(1 / Self.rate))
        let resonance = try #require(tube.resonance(near: Frequency.hertz(wanted)))
        #expect(abs(1_200 * log2(resonance.underlying / wanted)) < 0.1)
    }
}
