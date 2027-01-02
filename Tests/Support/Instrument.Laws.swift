public import Instrument
internal import Numeric
public import Pitch

extension Instrument {
    public enum Laws {}
}

extension Instrument.Laws {
    public static func tunes<Bowed: Instrument.Bowed>(
        _ instrument: Bowed,
        every interval: Time.Duration.Value<Double>,
        tuned tuning: Pitch.Tuning = .standard
    ) -> Bool {
        Bowed.open.enumerated().allSatisfy { course, pitch in
            let string = instrument.string(Cardinal(UInt(course)), every: interval, tuned: tuning)
            let ratio = string.frequency.underlying / pitch.frequency(in: tuning).underlying
            return abs(1_200 * Double.math.log2(ratio)) < 1
        }
    }

    public static func stops<Bowed: Instrument.Bowed>(_ instrument: Bowed) -> Bool {
        Bowed.open.indices.allSatisfy { course in
            let places = (1...24).map { semitone in
                instrument.place(raising: Double(semitone), on: Cardinal(UInt(course))).underlying
            }
            return zip(places, places.dropFirst()).allSatisfy { $0 < $1 }
                && places.allSatisfy { $0 > 0 && $0 < instrument.length.underlying }
        }
    }

    public static func adds<Part: Instrument.Part>(_ part: Part, to assembly: Instrument.Assembly) -> Bool {
        var result = assembly
        part.assemble(into: &result)
        let own = part.assembly
        return result.bowl == (own.bowl ?? assembly.bowl)
            && result.soundboard == (own.soundboard ?? assembly.soundboard)
            && result.bars == assembly.bars + own.bars
            && result.rose == (own.rose ?? assembly.rose)
            && result.bridge == (own.bridge ?? assembly.bridge)
            && result.courses == (own.courses ?? assembly.courses)
    }
}
