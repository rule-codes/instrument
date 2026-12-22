internal import Numeric
internal import Standard_Library_Extensions

extension Instrument {
    public protocol Bowed: Hashable, Sendable {
        static var open: [Pitch] { get }
        var length: Space::Space.Length<Space.Physical, Double> { get }
        var rosin: Acoustics.String.Rosin { get }
        func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>, tuned tuning: Pitch.Tuning) -> Acoustics.String
        func impedance(of course: Cardinal, tuned tuning: Pitch.Tuning) -> Double
        func pressure(of course: Cardinal) -> Double
        func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        func fingertip(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        func flat(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        func body(heard ears: Cardinal, in air: Acoustics.Air, using generator: inout some RandomNumberGenerator) -> [Acoustics.Resonator.Mode]
        func sounding(
            heard ears: Cardinal,
            every interval: Time.Duration.Value<Double>,
            tuned tuning: Pitch.Tuning,
            in air: Acoustics.Air,
            using generator: inout some RandomNumberGenerator
        ) -> Acoustics.String.Bridge
    }
}
