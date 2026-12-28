internal import Numeric

extension Instrument.Trumpet {
    @frozen public struct Fingering: Hashable, Sendable {
        public let partial: Cardinal
        public let lowered: Cardinal
    }
}

extension Instrument.Trumpet.Fingering {
    static let highest = (partial: 8 as UInt, pitch: Pitch(.c, octave: 6), flat: (open: 31.2, lowered: 1.08))

    static let open: [(partial: UInt, pitch: Pitch, flat: (open: Double, lowered: Double))] = [
        (2, Pitch(.c, octave: 4), (66.3, -1.13)),
        (3, Pitch(.g, octave: 4), (44.1, -2.1)),
        (4, Pitch(.c, octave: 5), (62.4, -0.35)),
        (5, Pitch(.e, octave: 5), (38.5, 0.33)),
        (6, Pitch(.g, octave: 5), (25.0, 0.35)),
    ]

    public init(for pitch: Pitch) { self = Self.played(pitch).fingering }

    static func played(_ pitch: Pitch) -> (fingering: Self, flat: Double) {
        let open = Self.open.first { $0.pitch >= pitch } ?? Self.highest
        let lowered = Swift.min(Swift.max(open.pitch.semitones - pitch.semitones, 0), 6).clamped(UInt.self)
        return (
            Self(partial: Cardinal(open.partial), lowered: Cardinal(lowered)),
            open.flat.open + open.flat.lowered * Double(lowered)
        )
    }

    static func played(_ frequency: Frequency.Value<Double>) throws(Instrument.Error) -> (fingering: Self, flat: Double) {
        let standard = Pitch.Tuning.standard
        let raised = 12 * Double.math.log2(frequency.underlying / standard.frequency.underlying)
        guard let semitones = Int(exactly: raised.rounded()) else { throw .tube }
        return played(standard.reference.transposed(by: Integer(semitones)))
    }
}
