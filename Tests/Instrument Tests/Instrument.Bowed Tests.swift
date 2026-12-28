import Foundation
import Signal
import Testing

@testable import Instrument

extension `Instrument Tests` {
    @Suite struct Bowed {}
}

extension `Instrument Tests`.Bowed {
    static let interval = 1 / 96_000.0

    static func fixed(_ value: Double, _ digits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }

    struct Bowing {
        var rubbing: [Double] = []
        var heard: [Double] = []
        var seconds = 0.0
    }

    static func bow(
        _ instrument: some Instrument.Bowed,
        course: Int,
        beta: Double = 0.1,
        speed: Double = 0.2,
        force: Double,
        lasting: Double = 0.6
    ) -> Bowing {
        var generator = `Instrument Tests`.Seeded(state: 7)
        var sounding = instrument.sounding(heard: 1, every: Time.Duration.seconds(interval), tuned: .standard, in: .room, using: &generator)
        let length = instrument.length.underlying
        var bowing = Bowing()
        let steps = Int(lasting / interval)
        bowing.rubbing.reserveCapacity(steps)
        bowing.heard.reserveCapacity(steps)
        let clock = ContinuousClock()
        let start = clock.now
        for step in (0..<steps) {
            let time = Double(step) * interval
            let rising = min(time / 0.05, 1)
            sounding.strings[course].bow = .init(
                place: Space.Physical.metres(length * (1 - beta)),
                speed: Velocity.amount(speed * rising),
                force: Force.newtons(force * min(time / 0.01, 1)),
                rosin: instrument.rosin
            )
            sounding.advance()
            bowing.rubbing.append(sounding.strings[course].rubbing.underlying)
            bowing.heard.append(sounding.heard[0])
        }
        let took = clock.now - start
        bowing.seconds = Double(took.components.seconds) + Double(took.components.attoseconds) * 1e-18
        return bowing
    }

    static func most(
        _ impedance: Double,
        speed: Double = 0.2,
        beta: Double = 0.1,
        rosin: Acoustics.String.Rosin = .init()
    ) -> Double {
        2 * impedance * speed / ((rosin.still - rosin.sliding).underlying * beta)
    }

    static func helmholtz(_ bowing: Bowing, frequency: Double, periods: Int = 30) -> (regular: Double, share: Double) {
        let period = 1 / frequency / interval
        let tail = Array(bowing.rubbing.suffix(Int(Double(periods) * period)))
        var starts: [Int] = []
        var slipping = 0
        for index in tail.indices.dropFirst() {
            if tail[index].magnitude > 1e-6 { slipping += 1 }
            if tail[index].magnitude > 1e-6 && tail[index - 1].magnitude <= 1e-6 { starts.append(index) }
        }
        let gaps = zip(starts, starts.dropFirst()).map { Double($1 - $0) }
        let steady = Self.steady(gaps, period: period)
        return (
            Double(gaps.filter { steady?.contains($0) ?? false }.count) / Double(periods),
            Double(slipping) / Double(tail.count)
        )
    }

    static func steady(_ gaps: [Double], period: Double) -> ClosedRange<Double>? {
        guard !gaps.isEmpty else { return nil }
        let median = gaps.sorted()[gaps.count / 2]
        guard (median / period - 1).magnitude < 0.03 else { return nil }
        let slack = Swift.max(3, 0.01 * median)
        return (median - slack)...(median + slack)
    }

    @Test func `The open strings sound their pitches: the violin's G, D, A and E, the cello's C, G, D and A`() {
        let interval = Time.Duration.seconds(Self.interval)
        let violin = Instrument.Violin()
        let cello = Instrument.Cello()
        for (course, pitch) in [196.0, 293.665, 440.0, 659.255].enumerated() {
            let frequency = violin.string(Cardinal(UInt(course)), every: interval).frequency.underlying
            #expect(abs(1_200 * log2(frequency / pitch)) < 1, "violin \(course): \(frequency) Hz")
        }
        for (course, pitch) in [65.406, 97.999, 146.832, 220.0].enumerated() {
            let frequency = cello.string(Cardinal(UInt(course)), every: interval).frequency.underlying
            #expect(abs(1_200 * log2(frequency / pitch)) < 1, "cello \(course): \(frequency) Hz")
        }
    }

    @Test func `The bodies have their signature resonances, a dense row above, and are heard in every direction asked`() {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let violin = Instrument.Violin().body(heard: 3, using: &generator)
        #expect(violin.prefix(4).map(\.frequency) == [275, 405, 460, 530])
        #expect(violin.count > 150)
        let cello = Instrument.Cello().body(heard: 3, using: &generator)
        #expect(cello.prefix(4).map(\.frequency) == [100, 145, 170, 200])
        for modes in [violin, cello] {
            #expect(modes.allSatisfy { $0.driven.count == 2 && $0.heard.count == 3 })
            let low = modes[0].heard.map(\.moving)
            #expect(low.allSatisfy { $0 == low[0] })
            #expect(Set(modes[modes.endIndex - 1].heard.map(\.turning)).count == 3)
        }
    }

    static func speaks(_ bowing: Bowing, frequency: Double, run: Int = 5) -> Double? {
        let period = 1 / frequency / interval
        var starts: [Int] = []
        for index in bowing.rubbing.indices.dropFirst()
        where bowing.rubbing[index].magnitude > 1e-6 && bowing.rubbing[index - 1].magnitude <= 1e-6 {
            starts.append(index)
        }
        guard starts.count > run else { return nil }
        let gaps = zip(starts, starts.dropFirst()).map { Double($1 - $0) }
        let steady = Self.steady(Array(gaps.suffix(30)), period: period)
        let first = starts.indices.dropLast(run).first { first in
            (first..<(first + run)).allSatisfy { steady?.contains(gaps[$0]) ?? false }
        }
        return first.map { Double(starts[$0]) * interval }
    }

    static let windows: [String: [ClosedRange<Double>]] = [
        "violin": [0.25...0.45, 0.20...0.65, 0.20...0.70, 0.20...0.50],
        "cello": [0.45...0.50, 0.25...0.60, 0.35...0.65, 0.40...0.65],
    ]

    @Test(.enabled(if: `Instrument Tests`.optimized), arguments: ["violin", "cello"], 0..<4)
    func `Bowed open strings settle into Helmholtz motion across their range on the whole instrument`(
        which: String,
        course: Int
    ) {
        func check(_ instrument: some Instrument.Bowed, lasting: Double) {
            let impedance = instrument.impedance(of: Cardinal(UInt(course)), tuned: .standard)
            let frequency = type(of: instrument).open[course].frequency(in: .standard).underlying
            let window = Self.windows[which]![course]
            let middle = instrument.pressure(of: Cardinal(UInt(course)))
            #expect(abs(middle - (window.lowerBound + window.upperBound) / 2) < 1e-12)
            var bowings: [(pressure: Double, speed: Double, beta: Double)] = []
            for pressure in [window.lowerBound, middle, window.upperBound] {
                bowings.append((pressure, 0.2, 0.1))
                bowings.append((pressure, 0.5, 1.0 / 12))
            }
            for bowed in bowings {
                let most = Self.most(impedance, speed: bowed.speed, beta: bowed.beta)
                let bowing = Self.bow(
                    instrument,
                    course: course,
                    beta: bowed.beta,
                    speed: bowed.speed,
                    force: bowed.pressure * most,
                    lasting: lasting
                )
                let found = Self.helmholtz(bowing, frequency: frequency)
                let speaks = Self.speaks(bowing, frequency: frequency).map { "\(Self.fixed($0, 3)) s" } ?? "never"
                let name = "\(which) \(course) at \(bowed)"
                print(
                    "SETTLE \(name): regular \(found.regular), slips \(found.share), speaks \(speaks),"
                        + " \(bowing.seconds / lasting) s of computing per s"
                )
                #expect(found.regular >= 0.9, "\(name): regular \(found.regular)")
                #expect(abs(found.share - bowed.beta) < 0.1, "\(name): slips \(found.share) of a period")
                #expect(bowing.heard.allSatisfy { $0.isFinite })
            }
        }
        if which == "violin" {
            check(Instrument.Violin(), lasting: 1.5)
        } else {
            check(Instrument.Cello(), lasting: 2)
        }
    }

    static func bowed(
        _ instrument: some Instrument.Bowed,
        string: Int,
        semitones: Int,
        near wanted: Double,
        from: Double,
        to: Double
    ) -> Double? {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let whole = instrument.sounding(heard: 1, every: Time.Duration.seconds(interval), tuned: .standard, in: .room, using: &generator)
        var one = Acoustics.String.Bridge(strings: [whole.strings[string]], body: whole.body)
        let length = instrument.length.underlying
        let place = instrument.place(raising: Double(semitones), on: Cardinal(UInt(string)))
        let pressed = instrument.pressed(at: place).underlying
        if semitones > 0 { one.strings[0].fingers = [instrument.fingertip(at: place, centre: .init(up: 0.008))] }
        let sounding = semitones > 0 ? length - place.underlying : length
        let beta = (0.1 + 1.0 / 12) / 2
        let speed = 0.35
        let bowAt = length - beta * sounding
        let pressure = instrument.pressure(of: Cardinal(UInt(string)))
        let force = pressure * most(instrument.impedance(of: Cardinal(UInt(string)), tuned: .standard), speed: speed, beta: beta)
        let point = Int((bowAt / one.strings[0].spacing.underlying).rounded())
        var trace: [Double] = []
        for step in (0..<Int(to / interval)) {
            let now = Double(step) * interval
            if semitones > 0 {
                let down = min(now / 0.03, 1)
                one.strings[0].fingers[0].centre.up = `Instrument Tests`.metres(0.008 + (pressed - 0.008) * down)
                one.strings[0].fingers[0].speed.up = Velocity.amount(down < 1 ? (pressed - 0.008) / 0.03 : 0)
            }
            if now >= 0.05 {
                one.strings[0].bow = .init(
                    place: Space.Physical.metres(bowAt),
                    speed: Velocity.amount(speed * min(max(now - 0.065, 0) / 0.04, 1)),
                    force: Force.newtons(force * min((now - 0.05) / 0.015, 1)),
                    rosin: instrument.rosin
                )
            }
            one.advance()
            if now >= from { trace.append(one.strings[0].shape[point].across.underlying) }
        }
        return `Instrument Tests`.cents(of: trace, near: wanted)
    }

    @Test(.enabled(if: `Instrument Tests`.optimized), arguments: ["violin", "cello"], 0..<4)
    func `Every string open and stopped up to an octave, bowed, sounds within ten cents`(which: String, string: Int) {
        for semitones in (0...12) {
            let wanted: Double
            let heard: Double?
            if which == "violin" {
                let violin = Instrument.Violin()
                wanted = Instrument.Violin.open[string].frequency(in: .standard).underlying * pow(2, Double(semitones) / 12)
                heard = Self.bowed(violin, string: string, semitones: semitones, near: wanted, from: 0.6, to: 1.2)
            } else {
                let cello = Instrument.Cello()
                wanted = Instrument.Cello.open[string].frequency(in: .standard).underlying * pow(2, Double(semitones) / 12)
                heard = Self.bowed(cello, string: string, semitones: semitones, near: wanted, from: 1.2, to: 1.8)
            }
            guard let heard else {
                Issue.record("\(which) \(string) +\(semitones): no pitch")
                continue
            }
            let cents = heard
            print("TUNED \(which) \(string) +\(semitones): \(Self.fixed(cents, 1)) cents")
            #expect(abs(cents) < (semitones == 0 ? 7 : 10), "\(which) \(string) +\(semitones): \(cents) cents")
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["TUNE"] != nil), arguments: ["violin", "cello"], 0..<4)
    func `Tune survey`(which: String, string: Int) {
        var line = "TUNE \(which) \(string):"
        for semitones in (0...12) {
            let wanted: Double
            let heard: Double?
            if which == "violin" {
                let violin = Instrument.Violin()
                wanted = Instrument.Violin.open[string].frequency(in: .standard).underlying * pow(2, Double(semitones) / 12)
                heard = Self.bowed(violin, string: string, semitones: semitones, near: wanted, from: 0.6, to: 1.2)
            } else {
                let cello = Instrument.Cello()
                wanted = Instrument.Cello.open[string].frequency(in: .standard).underlying * pow(2, Double(semitones) / 12)
                heard = Self.bowed(cello, string: string, semitones: semitones, near: wanted, from: 1.2, to: 1.8)
            }
            line += heard.map { " " + Self.fixed($0, 1) } ?? " nil"
        }
        print(line)
    }
}

extension `Instrument Tests`.Bowed {
    @Test(
        .enabled(if: ProcessInfo.processInfo.environment["SETTLE"] != nil),
        arguments: ["violin", "cello"],
        0..<8
    )
    func `Settle survey`(which: String, index: Int) {
        let soft = index % 2 == 0
        let bowed = (course: index / 2, speed: soft ? 0.1 : 0.5, beta: soft ? 0.125 : 1.0 / 12)
        func survey(_ instrument: some Instrument.Bowed) {
            let course = bowed.course
            let frequency = type(of: instrument).open[course].frequency(in: .standard).underlying
            let most = Self.most(instrument.impedance(of: Cardinal(UInt(course)), tuned: .standard), speed: bowed.speed, beta: bowed.beta)
            var line = "SURVEY \(which) \(course) v \(bowed.speed):"
            for pressure in stride(from: 0.15, through: 0.8, by: 0.05) {
                let bowing = Self.bow(
                    instrument,
                    course: course,
                    beta: bowed.beta,
                    speed: bowed.speed,
                    force: pressure * most,
                    lasting: 2
                )
                let found = Self.helmholtz(bowing, frequency: frequency)
                line += " \(Self.fixed(pressure, 2)):\(Self.fixed(found.regular, 2))/\(Self.fixed(found.share, 2))"
            }
            print(line)
        }
        if which == "violin" { survey(Instrument.Violin()) } else { survey(Instrument.Cello()) }
    }
}

extension `Instrument Tests`.Bowed {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["GAPS"] != nil)) func `Gaps`() {
        let violin = Instrument.Violin()
        let frequency = 440.0
        let most = Self.most(violin.impedance(of: 2), speed: 0.1, beta: 0.125)
        let bowing = Self.bow(violin, course: 2, beta: 0.125, speed: 0.1, force: 0.45 * most, lasting: 1.5)
        var starts: [Int] = []
        for index in bowing.rubbing.indices.dropFirst()
        where bowing.rubbing[index].magnitude > 1e-6 && bowing.rubbing[index - 1].magnitude <= 1e-6 {
            starts.append(index)
        }
        let gaps = zip(starts, starts.dropFirst()).map { $1 - $0 }
        print("GAPS period \(1 / frequency / Self.interval): \(gaps.suffix(40))")
        print("RUB \(bowing.rubbing.suffix(240).map { Self.fixed($0, 2) }.joined(separator: " "))")
    }
}

extension `Instrument Tests`.Bowed {
    static func held(_ instrument: some Instrument.Bowed, strings: Cardinal) {
        let every = Time.Duration.seconds(interval)
        let open = type(of: instrument).open
        #expect(Cardinal(UInt(open.count)) == strings)
        for (course, pitch) in open.enumerated() {
            let index = Cardinal(UInt(course))
            let string = instrument.string(index, every: every, tuned: .standard)
            #expect(abs(1_200 * log2(string.frequency.underlying / pitch.frequency().underlying)) < 1)
            #expect(instrument.impedance(of: index, tuned: .standard) > 0)
            #expect(instrument.pressure(of: index) > 0 && instrument.pressure(of: index) < 1)
        }
        let low = instrument.place(raising: 2, on: 0)
        let high = instrument.place(raising: 12, on: 0)
        #expect(low.underlying > 0 && high > low)
        #expect(abs(high.underlying - instrument.length.underlying / 2) < 0.005)
        #expect(instrument.clearance(at: high) > instrument.clearance(at: low))
        #expect(instrument.pressed(at: high).underlying < instrument.pressed(at: low).underlying)
        let tip = instrument.fingertip(at: low, centre: .zero)
        #expect(instrument.flat(at: low, centre: .zero).width > tip.width)
        #expect(instrument.laid(at: low, on: 0).underlying < tip.radius.underlying)
        var generator = `Instrument Tests`.Seeded(state: 7)
        let sounding = instrument.sounding(heard: 2, every: every, tuned: .standard, in: .room, using: &generator)
        #expect(Cardinal(UInt(sounding.strings.count)) == strings)
        #expect(sounding.body.ears == 2)
    }

    @Test func `A violin's four strings are tuned, fingered on its board and sound through its body`() {
        #expect(Instrument.Violin.strings == 4)
        Self.held(Instrument.Violin(), strings: Instrument.Violin.strings)
    }

    @Test func `A cello's four strings are tuned, fingered on its board and sound through its body`() {
        #expect(Instrument.Cello.strings == 4)
        Self.held(Instrument.Cello(), strings: Instrument.Cello.strings)
    }
}

extension `Instrument Tests`.Bowed {
    @Test func `The strength of a body's modes is one bump at its hill, which falls off above`() {
        let fiddle = Instrument.Violin().fiddle
        #expect(abs(fiddle.strength(at: 20) - 0.5) < 1e-6)
        #expect(abs(fiddle.strength(at: 2_500) - 1.25) < 1e-12)
        #expect(abs(fiddle.strength(at: 10_000) - 0.0625) < 1e-4)
    }

    @Test func `The wound strings twist as they were measured, and the steel E as a solid wire`() throws {
        let every = Time.Duration.seconds(Self.interval)
        let violin = Instrument.Violin()
        for course in 0..<3 as Range<UInt> {
            let string = violin.string(Cardinal(course), every: every)
            let twist = try #require(string.twist)
            #expect(twist.speed == 1_060)
            #expect(abs(twist.impedance / violin.impedance(of: Cardinal(course)) - 3.27) < 1e-9)
        }
        let steel = violin.string(3, every: every)
        let twist = try #require(steel.twist)
        #expect(abs(twist.speed.underlying - 3_090) < 10)
        #expect(twist.inertia.underlying == steel.density.underlying / 2)
    }

    @Test func `The wound strings lose as nylon does and the E as steel does`() {
        let every = Time.Duration.seconds(Self.interval)
        let violin = Instrument.Violin()
        for (course, losses) in [(0, Acoustics.String.Losses.nylon(diameter: 0.0008)), (3, .steel(diameter: 0.00026))] {
            let string = violin.string(Cardinal(UInt(course)), every: every)
            let same = Acoustics.String(
                length: string.length,
                tension: string.tension,
                density: string.density,
                stiffness: string.stiffness,
                losses: losses,
                every: every
            )
            #expect(string.decay(at: 100) == same.decay(at: 100))
        }
    }

    @Test func `The same seed pulls each mode of a body up or down the same way`() {
        var generator = `Instrument Tests`.Seeded(state: 7)
        let modes = Instrument.Violin().body(heard: 1, using: &generator).prefix(6)
        let down = modes.map { $0.driven.map { $0 < 0 } }
        #expect(down == [[false, true], [false, false], [true, false], [true, false], [true, false], [true, false]])
    }
}
