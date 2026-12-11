public import Dependency

extension Instrument {
    public enum Air {}
}

extension Instrument.Air: Dependency.Key {
    public static var liveValue: Acoustics.Air { .room }
}

extension Instrument {
    static var air: Acoustics.Air { Dependency.Scope.current[Instrument.Air.self] }
}
