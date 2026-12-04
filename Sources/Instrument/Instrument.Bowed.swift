internal import Numeric
internal import Random

extension Instrument {
    /// An instrument of the violin family: four strings over a fingerboard, bowed, pulling at one bridge on a body of
    /// resonances. A player stops its strings with fingertips and draws a bow across them.
    public protocol Bowed: Hashable, Sendable {
        /// The open strings' pitches, low to high.
        static var open: [Pitch] { get }
        /// The sounding length of the strings, nut to bridge.
        var length: Space::Space.Length<Space.Physical, Double> { get }
        /// How the bow's rosin grips.
        var rosin: Acoustics.String.Rosin { get }
        /// One of the four strings, counted from the lowest.
        func string(_ course: Cardinal, every interval: Time.Duration.Value<Double>) -> Acoustics.String
        /// The wave impedance √(T μ) of a string, in kg/s: how hard it pushes back on a bow that moves it.
        func impedance(of course: Cardinal) -> Double
        /// The share of Schelleng's most force, 2 Z₀ v / ((μ_s − μ_d) β), that a player presses a bow into `course`
        /// with: the middle of the range in which that string, on this instrument, settles into Helmholtz motion.
        func pressure(of course: Cardinal) -> Double
        /// Where a fingertip goes to raise `string` by `semitones`.
        func place(raising semitones: Double, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        /// A fingertip pressing with its end.
        func fingertip(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        /// The flat of a relaxed finger lying on the string.
        func flat(
            at place: Space::Space.Length<Space.Physical, Double>,
            centre: Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>
        ) -> Acoustics.String.Finger
        /// How high a fingertip's centre sits when it holds the string down at `place`.
        func pressed(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        /// How high a fingertip's centre sits when the string under it has just come to lie on the board.
        func laid(at place: Space::Space.Length<Space.Physical, Double>, on string: Cardinal) -> Space::Space.Length<Space.Physical, Double>
        /// The gap between the resting string and the fingerboard, by distance from the nut.
        func clearance(at place: Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
        /// The body's resonances, each with what it gives to `ears` directions around the instrument.
        func body(heard ears: Cardinal, using generator: inout some RandomNumberGenerator) -> [Acoustics.Resonator.Mode]
        /// The whole instrument, ready to be played and stepped.
        func sounding(
            heard ears: Cardinal,
            every interval: Time.Duration.Value<Double>,
            using generator: inout some RandomNumberGenerator
        ) -> Acoustics.String.Bridge
    }
}
