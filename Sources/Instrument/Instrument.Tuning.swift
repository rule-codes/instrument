public import Dependency

extension Instrument {
    /// The tuning every instrument and player shares, through swift-dependency: A in octave 4 at 440 Hz unless
    /// bound.
    public enum Tuning {}
}

extension Instrument.Tuning: Dependency.Key {
    public static var liveValue: Pitch.Tuning { .standard }
}

extension Instrument {
    /// The shared tuning where this is read.
    static var tuning: Pitch.Tuning { Dependency.Scope.current[Instrument.Tuning.self] }
}
