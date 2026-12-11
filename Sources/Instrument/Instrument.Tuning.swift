public import Dependency

extension Instrument {
    public enum Tuning {}
}

extension Instrument.Tuning: Dependency.Key {
    public static var liveValue: Pitch.Tuning { .standard }
}

extension Instrument {
    static var tuning: Pitch.Tuning { Dependency.Scope.current[Instrument.Tuning.self] }
}
