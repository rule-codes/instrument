import Product_Macro

extension Instrument.Trumpet {
    @Memberwise
    @frozen public struct Embouchure: Hashable, Sendable {
        public var buzz: Frequency.Value<Double>
        public var bite: Double = 0
        public var opening: Space::Space.Length<Space.Physical, Double>
    }
}
