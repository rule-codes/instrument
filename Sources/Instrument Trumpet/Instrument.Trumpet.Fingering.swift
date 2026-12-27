internal import Numeric

extension Instrument.Trumpet {
    @frozen public struct Fingering: Hashable, Sendable {
        public let partial: Cardinal
        public let lowered: Cardinal
    }
}

extension Instrument.Trumpet.Fingering {
    static let open: [(partial: UInt, pitch: Pitch)] = [
        (2, Pitch(.c, octave: 4)),
        (3, Pitch(.g, octave: 4)),
        (4, Pitch(.c, octave: 5)),
        (5, Pitch(.e, octave: 5)),
        (6, Pitch(.g, octave: 5)),
        (8, Pitch(.c, octave: 6)),
    ]

    public init(for pitch: Pitch) {
        let highest = Self.open[Self.open.endIndex - 1]
        let open = Self.open.first { $0.pitch >= pitch } ?? highest
        let lowered = Swift.min(Swift.max(open.pitch.semitones - pitch.semitones, 0), 6).clamped(UInt.self)
        self.init(partial: Cardinal(open.partial), lowered: Cardinal(lowered))
    }

    init(for frequency: Frequency.Value<Double>) {
        let standard = Pitch.Tuning.standard
        let raised = 12 * Double.math.log2(frequency.underlying / standard.frequency.underlying)
        self.init(for: standard.reference.transposed(by: Integer(Int(raised.rounded()))))
    }
}
