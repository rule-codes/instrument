public import Dependency

extension Instrument {
    /// The air every instrument plays in, shared through swift-dependency: a room's at 20 °C unless bound.
    public enum Air: Dependency.Key {
        public static var liveValue: Acoustics.Air { .room }
    }

    /// The tuning every instrument and player shares, through swift-dependency: A in octave 4 at 440 Hz unless
    /// bound.
    public enum Tuning: Dependency.Key {
        public static var liveValue: Pitch.Tuning { .standard }
    }
}

extension Instrument {
    /// The shared air where this is read.
    static var air: Acoustics.Air { Dependency.Scope.current[Instrument.Air.self] }
    /// The shared tuning where this is read.
    static var tuning: Pitch.Tuning { Dependency.Scope.current[Instrument.Tuning.self] }
}
