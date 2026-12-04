public import Dependency

extension Instrument {
    /// The air every instrument plays in, shared through swift-dependency: a room's at 20 °C unless bound.
    public enum Air {}
}

extension Instrument.Air: Dependency.Key {
    public static var liveValue: Acoustics.Air { .room }
}

extension Instrument {
    /// The shared air where this is read.
    static var air: Acoustics.Air { Dependency.Scope.current[Instrument.Air.self] }
}
